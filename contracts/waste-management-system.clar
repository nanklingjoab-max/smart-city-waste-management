;; Smart City Waste Management System
;; A decentralized platform rewarding citizens for responsible waste disposal

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-verifier (err u103))
(define-constant err-invalid-weight (err u104))
(define-constant err-invalid-category (err u105))
(define-constant err-submission-not-found (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-cooldown-active (err u109))
(define-constant err-contract-paused (err u110))
(define-constant err-invalid-verifier (err u111))

;; Waste category constants
(define-constant category-recyclable u1)
(define-constant category-organic u2)
(define-constant category-electronic u3)
(define-constant category-hazardous u4)

;; Reward rates per kilogram (in micro-tokens)
(define-constant reward-recyclable u50000000)
(define-constant reward-organic u30000000)
(define-constant reward-electronic u100000000)
(define-constant reward-hazardous u150000000)

;; Configuration
(define-constant minimum-weight u1)
(define-constant maximum-weight u1000)
(define-constant cooldown-period u144) ;; blocks (~24 hours)
(define-constant verifier-reward u5000000)

;; Data Variables
(define-data-var submission-counter uint u0)
(define-data-var total-waste-collected uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var contract-paused bool false)
(define-data-var minimum-submission-weight uint u1)

;; Data Maps
(define-map citizens
  principal
  {
    registered-at: uint,
    total-submissions: uint,
    total-waste-weight: uint,
    tokens-earned: uint,
    tokens-claimed: uint,
    last-submission-block: uint,
    reputation-score: uint
  }
)

(define-map waste-submissions
  uint
  {
    citizen: principal,
    category: uint,
    weight: uint,
    submitted-at: uint,
    verified: bool,
    verifier: (optional principal),
    verified-at: (optional uint),
    reward-amount: uint
  }
)

(define-map verifiers principal bool)

(define-map citizen-balances principal uint)

(define-map monthly-stats
  { year: uint, month: uint }
  {
    total-weight: uint,
    total-submissions: uint,
    unique-citizens: uint
  }
)

(define-map citizen-monthly-contributions
  { citizen: principal, year: uint, month: uint }
  uint
)

;; Private Functions
(define-private (is-valid-category (category uint))
  (or
    (is-eq category category-recyclable)
    (or
      (is-eq category category-organic)
      (or
        (is-eq category category-electronic)
        (is-eq category category-hazardous)
      )
    )
  )
)

(define-private (calculate-reward-for-category (category uint) (weight uint))
  (let
    (
      (rate (if (is-eq category category-recyclable)
        reward-recyclable
        (if (is-eq category category-organic)
          reward-organic
          (if (is-eq category category-electronic)
            reward-electronic
            reward-hazardous
          )
        )
      ))
    )
    (* rate weight)
  )
)

(define-private (get-current-month (current-block uint))
  (/ current-block u4320) ;; Approximate month based on blocks
)

(define-private (get-current-year (current-block uint))
  (/ current-block u51840) ;; Approximate year based on blocks
)

(define-private (update-monthly-stats (weight uint) (current-block uint))
  (let
    (
      (current-year (get-current-year current-block))
      (current-month (get-current-month current-block))
      (current-stats (default-to
        { total-weight: u0, total-submissions: u0, unique-citizens: u0 }
        (map-get? monthly-stats { year: current-year, month: current-month })
      ))
    )
    (map-set monthly-stats
      { year: current-year, month: current-month }
      {
        total-weight: (+ (get total-weight current-stats) weight),
        total-submissions: (+ (get total-submissions current-stats) u1),
        unique-citizens: (get unique-citizens current-stats)
      }
    )
  )
)

;; Public Functions

;; Register as a citizen
(define-public (register-citizen)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-none (map-get? citizens caller)) err-already-registered)
    (map-set citizens caller
      {
        registered-at: stacks-block-height,
        total-submissions: u0,
        total-waste-weight: u0,
        tokens-earned: u0,
        tokens-claimed: u0,
        last-submission-block: u0,
        reputation-score: u100
      }
    )
    (map-set citizen-balances caller u0)
    (ok true)
  )
)

;; Submit waste disposal record
(define-public (submit-waste (category uint) (weight uint))
  (let
    (
      (caller tx-sender)
      (citizen-data (unwrap! (map-get? citizens caller) err-not-registered))
      (submission-id (+ (var-get submission-counter) u1))
      (reward (calculate-reward-for-category category weight))
      (last-block (get last-submission-block citizen-data))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-valid-category category) err-invalid-category)
    (asserts! (>= weight (var-get minimum-submission-weight)) err-invalid-weight)
    (asserts! (<= weight maximum-weight) err-invalid-weight)
    (asserts! (>= (- stacks-block-height last-block) cooldown-period) err-cooldown-active)
    
    ;; Create submission record
    (map-set waste-submissions submission-id
      {
        citizen: caller,
        category: category,
        weight: weight,
        submitted-at: stacks-block-height,
        verified: false,
        verifier: none,
        verified-at: none,
        reward-amount: reward
      }
    )
    
    ;; Update citizen data
    (map-set citizens caller
      (merge citizen-data
        {
          total-submissions: (+ (get total-submissions citizen-data) u1),
          last-submission-block: stacks-block-height
        }
      )
    )
    
    ;; Update counter
    (var-set submission-counter submission-id)
    
    (ok submission-id)
  )
)

;; Verify a waste submission (verifier only)
(define-public (verify-submission (submission-id uint))
  (let
    (
      (caller tx-sender)
      (submission (unwrap! (map-get? waste-submissions submission-id) err-submission-not-found))
      (citizen (get citizen submission))
      (citizen-data (unwrap! (map-get? citizens citizen) err-not-registered))
      (reward (get reward-amount submission))
      (weight (get weight submission))
      (current-balance (default-to u0 (map-get? citizen-balances citizen)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (default-to false (map-get? verifiers caller)) err-not-verifier)
    (asserts! (not (get verified submission)) err-already-verified)
    
    ;; Update submission as verified
    (map-set waste-submissions submission-id
      (merge submission
        {
          verified: true,
          verifier: (some caller),
          verified-at: (some stacks-block-height)
        }
      )
    )
    
    ;; Update citizen stats
    (map-set citizens citizen
      (merge citizen-data
        {
          total-waste-weight: (+ (get total-waste-weight citizen-data) weight),
          tokens-earned: (+ (get tokens-earned citizen-data) reward),
          reputation-score: (+ (get reputation-score citizen-data) u10)
        }
      )
    )
    
    ;; Update citizen balance
    (map-set citizen-balances citizen (+ current-balance reward))
    
    ;; Update global stats
    (var-set total-waste-collected (+ (var-get total-waste-collected) weight))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) reward))
    (update-monthly-stats weight stacks-block-height)
    
    ;; Reward verifier
    (let
      (
        (verifier-balance (default-to u0 (map-get? citizen-balances caller)))
      )
      (map-set citizen-balances caller (+ verifier-balance verifier-reward))
    )
    
    (ok true)
  )
)

;; Claim accumulated rewards
(define-public (claim-rewards (amount uint))
  (let
    (
      (caller tx-sender)
      (balance (default-to u0 (map-get? citizen-balances caller)))
      (citizen-data (unwrap! (map-get? citizens caller) err-not-registered))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (>= balance amount) err-insufficient-balance)
    
    ;; Update balance
    (map-set citizen-balances caller (- balance amount))
    
    ;; Update claimed amount
    (map-set citizens caller
      (merge citizen-data
        {
          tokens-claimed: (+ (get tokens-claimed citizen-data) amount)
        }
      )
    )
    
    (ok amount)
  )
)

;; Admin: Add verifier
(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (default-to false (map-get? verifiers verifier))) err-invalid-verifier)
    (map-set verifiers verifier true)
    (ok true)
  )
)

;; Admin: Remove verifier
(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (default-to false (map-get? verifiers verifier)) err-not-verifier)
    (map-delete verifiers verifier)
    (ok true)
  )
)

;; Admin: Update minimum weight
(define-public (set-minimum-weight (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set minimum-submission-weight new-minimum)
    (ok true)
  )
)

;; Admin: Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin: Resume contract
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-only Functions

;; Get citizen information
(define-read-only (get-citizen-info (citizen principal))
  (map-get? citizens citizen)
)

;; Get citizen balance
(define-read-only (get-citizen-balance (citizen principal))
  (ok (default-to u0 (map-get? citizen-balances citizen)))
)

;; Get submission details
(define-read-only (get-submission-details (submission-id uint))
  (map-get? waste-submissions submission-id)
)

;; Check if address is verifier
(define-read-only (is-verifier (address principal))
  (default-to false (map-get? verifiers address))
)

;; Get total waste collected
(define-read-only (get-total-waste-collected)
  (ok (var-get total-waste-collected))
)

;; Get total tokens distributed
(define-read-only (get-total-tokens-distributed)
  (ok (var-get total-tokens-distributed))
)

;; Get total submissions
(define-read-only (get-total-submissions)
  (ok (var-get submission-counter))
)

;; Calculate potential reward
(define-read-only (calculate-reward (category uint) (weight uint))
  (if (is-valid-category category)
    (ok (calculate-reward-for-category category weight))
    err-invalid-category
  )
)

;; Get monthly statistics
(define-read-only (get-monthly-stats (year uint) (month uint))
  (map-get? monthly-stats { year: year, month: month })
)

;; Get contract status
(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

;; Get minimum submission weight
(define-read-only (get-minimum-weight)
  (ok (var-get minimum-submission-weight))
)

;; Check if citizen is registered
(define-read-only (is-citizen-registered (citizen principal))
  (is-some (map-get? citizens citizen))
)

;; Get citizen submission count
(define-read-only (get-citizen-submission-count (citizen principal))
  (match (map-get? citizens citizen)
    citizen-data (ok (get total-submissions citizen-data))
    err-not-registered
  )
)

;; title: waste-management-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

