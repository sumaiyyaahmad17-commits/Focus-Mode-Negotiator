;; soft-contracts.clar
;; Creates reversible focus contracts with escape hatches for 25-50 minute sessions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-contract-exists (err u101))
(define-constant err-no-active-contract (err u102))
(define-constant err-invalid-duration (err u103))
(define-constant err-contract-not-complete (err u104))
(define-constant err-already-completed (err u105))
(define-constant err-invalid-state (err u106))
(define-constant err-cannot-break (err u107))

;; Minimum and maximum contract durations in minutes
(define-constant min-duration u25)
(define-constant max-duration u50)

;; Penalty and reward amounts in microSTX
(define-constant base-penalty u1000000)
(define-constant completion-reward u500000)

;; Data Variables
(define-data-var total-contracts-created uint u0)
(define-data-var total-contracts-completed uint u0)
(define-data-var total-contracts-broken uint u0)

;; Data Maps
(define-map contracts
  principal
  {
    duration: uint,
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    penalty-amount: uint,
    reward-amount: uint,
    break-count: uint
  }
)

(define-map user-stats
  principal
  {
    total-created: uint,
    total-completed: uint,
    total-broken: uint,
    success-rate: uint,
    streak: uint,
    longest-streak: uint
  }
)

(define-map escape-hatch-usage
  principal
  {
    total-breaks: uint,
    last-break-block: uint,
    consecutive-breaks: uint
  }
)

;; Private Functions
(define-private (calculate-end-block (duration uint) (start-block uint))
  ;; Approximate blocks for duration (1 block ~ 10 minutes)
  (+ start-block (* duration u1))
)

(define-private (calculate-penalty (break-count uint))
  ;; Progressive penalty: increases with each break
  (* base-penalty (+ u1 break-count))
)

(define-private (calculate-success-rate (completed uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* completed u100) total)
  )
)

(define-private (update-user-stats (user principal) (completed bool))
  (let
    (
      (current-stats (default-to 
        { total-created: u0, total-completed: u0, total-broken: u0, 
          success-rate: u0, streak: u0, longest-streak: u0 }
        (map-get? user-stats user)
      ))
      (new-created (+ (get total-created current-stats) u1))
      (new-completed (if completed 
        (+ (get total-completed current-stats) u1)
        (get total-completed current-stats)
      ))
      (new-broken (if completed
        (get total-broken current-stats)
        (+ (get total-broken current-stats) u1)
      ))
      (new-streak (if completed
        (+ (get streak current-stats) u1)
        u0
      ))
      (new-longest (if (> new-streak (get longest-streak current-stats))
        new-streak
        (get longest-streak current-stats)
      ))
      (new-rate (calculate-success-rate new-completed new-created))
    )
    (map-set user-stats user {
      total-created: new-created,
      total-completed: new-completed,
      total-broken: new-broken,
      success-rate: new-rate,
      streak: new-streak,
      longest-streak: new-longest
    })
  )
)

;; Public Functions

;; Create a new focus contract
(define-public (create-contract (duration uint))
  (let
    (
      (user tx-sender)
      (existing-contract (map-get? contracts user))
    )
    ;; Validate no active contract exists
    (asserts! (is-none existing-contract) err-contract-exists)
    
    ;; Validate duration is within bounds
    (asserts! (and (>= duration min-duration) (<= duration max-duration)) err-invalid-duration)
    
    ;; Get escape hatch usage
    (let
      (
        (escape-data (default-to 
          { total-breaks: u0, last-break-block: u0, consecutive-breaks: u0 }
          (map-get? escape-hatch-usage user)
        ))
        (break-count (get total-breaks escape-data))
        (penalty (calculate-penalty break-count))
      )
      ;; Create contract
      (map-set contracts user {
        duration: duration,
        start-block: stacks-block-height,
        end-block: (calculate-end-block duration stacks-block-height),
        status: "active",
        penalty-amount: penalty,
        reward-amount: completion-reward,
        break-count: break-count
      })
      
      ;; Update global stats
      (var-set total-contracts-created (+ (var-get total-contracts-created) u1))
      
      (ok true)
    )
  )
)

;; Break contract early (escape hatch)
(define-public (break-contract)
  (let
    (
      (user tx-sender)
      (contract (unwrap! (map-get? contracts user) err-no-active-contract))
    )
    ;; Validate contract is active
    (asserts! (is-eq (get status contract) "active") err-invalid-state)
    
    ;; Update contract status
    (map-set contracts user (merge contract { status: "broken" }))
    
    ;; Update escape hatch usage
    (let
      (
        (escape-data (default-to 
          { total-breaks: u0, last-break-block: u0, consecutive-breaks: u0 }
          (map-get? escape-hatch-usage user)
        ))
        (new-consecutive (if (< (- stacks-block-height (get last-break-block escape-data)) u100)
          (+ (get consecutive-breaks escape-data) u1)
          u1
        ))
      )
      (map-set escape-hatch-usage user {
        total-breaks: (+ (get total-breaks escape-data) u1),
        last-break-block: stacks-block-height,
        consecutive-breaks: new-consecutive
      })
    )
    
    ;; Update stats
    (update-user-stats user false)
    (var-set total-contracts-broken (+ (var-get total-contracts-broken) u1))
    
    (ok true)
  )
)

;; Complete contract successfully
(define-public (complete-contract)
  (let
    (
      (user tx-sender)
      (contract (unwrap! (map-get? contracts user) err-no-active-contract))
    )
    ;; Validate contract is active
    (asserts! (is-eq (get status contract) "active") err-invalid-state)
    
    ;; Validate end block reached
    (asserts! (>= stacks-block-height (get end-block contract)) err-contract-not-complete)
    
    ;; Update contract status
    (map-set contracts user (merge contract { status: "completed" }))
    
    ;; Update stats
    (update-user-stats user true)
    (var-set total-contracts-completed (+ (var-get total-contracts-completed) u1))
    
    (ok true)
  )
)

;; Archive completed/broken contract
(define-public (archive-contract)
  (let
    (
      (user tx-sender)
      (contract (unwrap! (map-get? contracts user) err-no-active-contract))
    )
    ;; Validate contract is not active
    (asserts! (not (is-eq (get status contract) "active")) err-invalid-state)
    
    ;; Remove contract
    (map-delete contracts user)
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-contract (user principal))
  (ok (map-get? contracts user))
)

(define-read-only (get-contract-status (user principal))
  (ok (get status (unwrap! (map-get? contracts user) err-no-active-contract)))
)

(define-read-only (is-contract-active (user principal))
  (match (map-get? contracts user)
    contract (ok (is-eq (get status contract) "active"))
    (ok false)
  )
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

(define-read-only (get-escape-usage (user principal))
  (ok (map-get? escape-hatch-usage user))
)

(define-read-only (get-global-stats)
  (ok {
    total-created: (var-get total-contracts-created),
    total-completed: (var-get total-contracts-completed),
    total-broken: (var-get total-contracts-broken)
  })
)

(define-read-only (get-penalty-amount (user principal))
  (ok (get penalty-amount (unwrap! (map-get? contracts user) err-no-active-contract)))
)

(define-read-only (get-time-remaining (user principal))
  (let
    (
      (contract (unwrap! (map-get? contracts user) err-no-active-contract))
      (end-block (get end-block contract))
    )
    (if (>= stacks-block-height end-block)
      (ok u0)
      (ok (- end-block stacks-block-height))
    )
  )
)
