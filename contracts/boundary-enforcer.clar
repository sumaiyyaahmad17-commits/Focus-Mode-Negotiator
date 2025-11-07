;; boundary-enforcer.clar
;; Temporarily routes pings and sets auto-replies during focus sessions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u200))
(define-constant err-boundary-exists (err u201))
(define-constant err-no-boundary (err u202))
(define-constant err-invalid-duration (err u203))
(define-constant err-boundary-active (err u204))
(define-constant err-invalid-message (err u205))
(define-constant err-cannot-deactivate (err u206))

;; Maximum message length for auto-replies
(define-constant max-message-length u280)

;; Minimum boundary duration in minutes
(define-constant min-boundary-duration u5)

;; Data Variables
(define-data-var total-boundaries-created uint u0)
(define-data-var total-boundaries-completed uint u0)
(define-data-var active-boundary-count uint u0)

;; Data Maps
(define-map boundaries
  principal
  {
    duration: uint,
    start-block: uint,
    end-block: uint,
    is-active: bool,
    auto-reply-enabled: bool,
    ping-routing-enabled: bool
  }
)

(define-map auto-reply-messages
  principal
  (string-utf8 280)
)

(define-map notification-settings
  principal
  {
    emergency-contacts: (list 5 principal),
    allow-emergency-override: bool,
    block-all: bool
  }
)

(define-map boundary-history
  principal
  {
    total-activations: uint,
    total-time-protected: uint,
    last-activation-block: uint,
    average-duration: uint
  }
)

(define-map ping-logs
  { user: principal, block: uint }
  {
    ping-count: uint,
    blocked-count: uint,
    allowed-count: uint
  }
)

;; Private Functions

(define-private (calculate-end-block (duration uint) (start-block uint))
  ;; Approximate blocks for duration (1 block ~ 10 minutes)
  (+ start-block (* duration u1))
)

(define-private (is-emergency-contact (user principal) (contact principal))
  (match (map-get? notification-settings user)
    settings (is-some (index-of? (get emergency-contacts settings) contact))
    false
  )
)

(define-private (update-boundary-history (user principal) (duration uint))
  (let
    (
      (current-history (default-to
        { total-activations: u0, total-time-protected: u0, 
          last-activation-block: u0, average-duration: u0 }
        (map-get? boundary-history user)
      ))
      (new-activations (+ (get total-activations current-history) u1))
      (new-time-protected (+ (get total-time-protected current-history) duration))
      (new-average (/ new-time-protected new-activations))
    )
    (map-set boundary-history user {
      total-activations: new-activations,
      total-time-protected: new-time-protected,
      last-activation-block: stacks-block-height,
      average-duration: new-average
    })
  )
)

(define-private (log-ping (user principal) (blocked bool))
  (let
    (
      (log-key { user: user, block: stacks-block-height })
      (current-log (default-to
        { ping-count: u0, blocked-count: u0, allowed-count: u0 }
        (map-get? ping-logs log-key)
      ))
    )
    (map-set ping-logs log-key {
      ping-count: (+ (get ping-count current-log) u1),
      blocked-count: (if blocked 
        (+ (get blocked-count current-log) u1)
        (get blocked-count current-log)
      ),
      allowed-count: (if blocked
        (get allowed-count current-log)
        (+ (get allowed-count current-log) u1)
      )
    })
  )
)

;; Public Functions

;; Activate boundaries for a focus session
(define-public (activate-boundaries (duration uint) (auto-reply (string-utf8 280)))
  (let
    (
      (user tx-sender)
      (existing-boundary (map-get? boundaries user))
    )
    ;; Validate no active boundary exists
    (asserts! (is-none existing-boundary) err-boundary-exists)
    
    ;; Validate duration
    (asserts! (>= duration min-boundary-duration) err-invalid-duration)
    
    ;; Create boundary
    (map-set boundaries user {
      duration: duration,
      start-block: stacks-block-height,
      end-block: (calculate-end-block duration stacks-block-height),
      is-active: true,
      auto-reply-enabled: true,
      ping-routing-enabled: true
    })
    
    ;; Set auto-reply message
    (map-set auto-reply-messages user auto-reply)
    
    ;; Update history
    (update-boundary-history user duration)
    
    ;; Update global stats
    (var-set total-boundaries-created (+ (var-get total-boundaries-created) u1))
    (var-set active-boundary-count (+ (var-get active-boundary-count) u1))
    
    (ok true)
  )
)

;; Deactivate boundaries manually
(define-public (deactivate-boundaries)
  (let
    (
      (user tx-sender)
      (boundary (unwrap! (map-get? boundaries user) err-no-boundary))
    )
    ;; Validate boundary is active
    (asserts! (get is-active boundary) err-cannot-deactivate)
    
    ;; Deactivate boundary
    (map-set boundaries user (merge boundary { 
      is-active: false,
      auto-reply-enabled: false,
      ping-routing-enabled: false
    }))
    
    ;; Update global stats
    (var-set total-boundaries-completed (+ (var-get total-boundaries-completed) u1))
    (var-set active-boundary-count (- (var-get active-boundary-count) u1))
    
    (ok true)
  )
)

;; Update auto-reply message
(define-public (set-auto-reply (message (string-utf8 280)))
  (let
    (
      (user tx-sender)
      (boundary (map-get? boundaries user))
    )
    ;; Set or update auto-reply message
    (map-set auto-reply-messages user message)
    
    (ok true)
  )
)

;; Toggle auto-reply on/off
(define-public (toggle-auto-reply)
  (let
    (
      (user tx-sender)
      (boundary (unwrap! (map-get? boundaries user) err-no-boundary))
    )
    ;; Validate boundary is active
    (asserts! (get is-active boundary) err-boundary-active)
    
    ;; Toggle auto-reply
    (map-set boundaries user (merge boundary {
      auto-reply-enabled: (not (get auto-reply-enabled boundary))
    }))
    
    (ok true)
  )
)

;; Toggle ping routing on/off
(define-public (toggle-ping-routing)
  (let
    (
      (user tx-sender)
      (boundary (unwrap! (map-get? boundaries user) err-no-boundary))
    )
    ;; Validate boundary is active
    (asserts! (get is-active boundary) err-boundary-active)
    
    ;; Toggle ping routing
    (map-set boundaries user (merge boundary {
      ping-routing-enabled: (not (get ping-routing-enabled boundary))
    }))
    
    (ok true)
  )
)

;; Configure notification settings
(define-public (configure-notifications 
  (emergency-contacts (list 5 principal))
  (allow-override bool)
  (block-all bool)
)
  (let
    (
      (user tx-sender)
    )
    (map-set notification-settings user {
      emergency-contacts: emergency-contacts,
      allow-emergency-override: allow-override,
      block-all: block-all
    })
    
    (ok true)
  )
)

;; Remove boundary (cleanup after completion)
(define-public (remove-boundary)
  (let
    (
      (user tx-sender)
      (boundary (unwrap! (map-get? boundaries user) err-no-boundary))
    )
    ;; Validate boundary is not active
    (asserts! (not (get is-active boundary)) err-boundary-active)
    
    ;; Remove boundary
    (map-delete boundaries user)
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-boundary (user principal))
  (ok (map-get? boundaries user))
)

(define-read-only (get-boundary-status (user principal))
  (match (map-get? boundaries user)
    boundary (ok (get is-active boundary))
    (ok false)
  )
)

(define-read-only (is-boundary-active (user principal))
  (match (map-get? boundaries user)
    boundary (ok (get is-active boundary))
    (ok false)
  )
)

(define-read-only (get-auto-reply (user principal))
  (ok (map-get? auto-reply-messages user))
)

(define-read-only (get-notification-settings (user principal))
  (ok (map-get? notification-settings user))
)

(define-read-only (get-boundary-history (user principal))
  (ok (map-get? boundary-history user))
)

(define-read-only (get-ping-log (user principal) (target-block uint))
  (ok (map-get? ping-logs { user: user, block: target-block }))
)

(define-read-only (get-global-stats)
  (ok {
    total-created: (var-get total-boundaries-created),
    total-completed: (var-get total-boundaries-completed),
    active-count: (var-get active-boundary-count)
  })
)

(define-read-only (get-time-remaining (user principal))
  (let
    (
      (boundary (unwrap! (map-get? boundaries user) err-no-boundary))
      (end-block (get end-block boundary))
    )
    (if (>= stacks-block-height end-block)
      (ok u0)
      (ok (- end-block stacks-block-height))
    )
  )
)

(define-read-only (should-block-ping (user principal) (sender principal))
  (match (map-get? boundaries user)
    boundary
      (if (get is-active boundary)
        (match (map-get? notification-settings user)
          settings
            (if (get block-all settings)
              (ok true)
              (if (and (get allow-emergency-override settings) 
                       (is-emergency-contact user sender))
                (ok false)
                (ok (get ping-routing-enabled boundary))
              )
            )
          (ok (get ping-routing-enabled boundary))
        )
        (ok false)
      )
    (ok false)
  )
)
