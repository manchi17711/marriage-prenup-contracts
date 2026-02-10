;; Marriage & Prenuptial Agreement Smart Contract
;; A comprehensive system for managing marriage agreements, asset divisions, and prenuptial terms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-agreement-not-found (err u101))
(define-constant err-agreement-already-exists (err u102))
(define-constant err-invalid-partner (err u103))
(define-constant err-agreement-not-active (err u104))
(define-constant err-already-approved (err u105))
(define-constant err-asset-not-found (err u106))
(define-constant err-invalid-percentage (err u107))
(define-constant err-dissolution-not-initiated (err u108))
(define-constant err-cooling-period-active (err u109))
(define-constant err-invalid-duration (err u110))
(define-constant err-dispute-active (err u111))
(define-constant err-invalid-value (err u112))
(define-constant err-agreement-already-approved (err u113))
(define-constant err-both-partners-must-approve (err u114))

;; Status constants
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-dissolution-initiated u3)
(define-constant status-dissolved u4)
(define-constant status-disputed u5)

;; Time constants (in blocks, assuming 10 min blocks)
(define-constant cooling-period-blocks u4320) ;; Approximately 30 days
(define-constant dispute-resolution-period u8640) ;; Approximately 60 days

;; Data Variables
(define-data-var agreement-nonce uint u0)
(define-data-var asset-nonce uint u0)

;; Data Maps

;; Marriage Agreement Structure
(define-map marriage-agreements
  uint
  {
    partner-a: principal,
    partner-b: principal,
    registration-timestamp: uint,
    status: uint,
    partner-a-approved: bool,
    partner-b-approved: bool,
    dissolution-initiated-by: (optional principal),
    dissolution-timestamp: (optional uint),
    sunset-clause-enabled: bool,
    sunset-duration-blocks: uint,
    initial-split-percentage-a: uint,
    initial-split-percentage-b: uint,
    sunset-split-percentage-a: uint,
    sunset-split-percentage-b: uint,
    minimum-duration-blocks: uint,
    dispute-flagged: bool,
    dispute-timestamp: (optional uint),
    arbitrator: (optional principal)
  }
)

;; Asset Registry
(define-map assets
  uint
  {
    agreement-id: uint,
    asset-name: (string-ascii 50),
    asset-type: (string-ascii 20),
    current-value: uint,
    owner-a-percentage: uint,
    owner-b-percentage: uint,
    registration-timestamp: uint,
    last-updated: uint,
    registered-by: principal
  }
)

;; Mapping of principal to their agreement ID
(define-map principal-to-agreement principal uint)

;; Asset count per agreement
(define-map agreement-asset-count uint uint)

;; Public Functions

;; Register a new marriage agreement
(define-public (register-marriage-agreement
  (partner-b principal)
  (sunset-enabled bool)
  (sunset-duration uint)
  (initial-split-a uint)
  (initial-split-b uint)
  (sunset-split-a uint)
  (sunset-split-b uint)
  (min-duration uint))
  (let
    (
      (partner-a tx-sender)
      (new-agreement-id (+ (var-get agreement-nonce) u1))
    )
    ;; Validations
    (asserts! (not (is-eq partner-a partner-b)) err-invalid-partner)
    (asserts! (is-none (map-get? principal-to-agreement partner-a)) err-agreement-already-exists)
    (asserts! (is-none (map-get? principal-to-agreement partner-b)) err-agreement-already-exists)
    (asserts! (is-eq (+ initial-split-a initial-split-b) u100) err-invalid-percentage)
    (asserts! (is-eq (+ sunset-split-a sunset-split-b) u100) err-invalid-percentage)
    (asserts! (> min-duration u0) err-invalid-duration)
    
    ;; Create agreement
    (map-set marriage-agreements new-agreement-id {
      partner-a: partner-a,
      partner-b: partner-b,
      registration-timestamp: stacks-block-height,
      status: status-pending,
      partner-a-approved: true,
      partner-b-approved: false,
      dissolution-initiated-by: none,
      dissolution-timestamp: none,
      sunset-clause-enabled: sunset-enabled,
      sunset-duration-blocks: sunset-duration,
      initial-split-percentage-a: initial-split-a,
      initial-split-percentage-b: initial-split-b,
      sunset-split-percentage-a: sunset-split-a,
      sunset-split-percentage-b: sunset-split-b,
      minimum-duration-blocks: min-duration,
      dispute-flagged: false,
      dispute-timestamp: none,
      arbitrator: none
    })
    
    ;; Map principals to agreement
    (map-set principal-to-agreement partner-a new-agreement-id)
    (map-set principal-to-agreement partner-b new-agreement-id)
    
    ;; Initialize asset count
    (map-set agreement-asset-count new-agreement-id u0)
    
    ;; Update nonce
    (var-set agreement-nonce new-agreement-id)
    
    (print {
      event: "agreement-registered",
      agreement-id: new-agreement-id,
      partner-a: partner-a,
      partner-b: partner-b,
      timestamp: stacks-block-height
    })
    
    (ok new-agreement-id)
  )
)

;; Partner B approves the agreement
(define-public (approve-agreement (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (is-eq caller (get partner-b agreement)) err-not-authorized)
    (asserts! (is-eq (get status agreement) status-pending) err-agreement-already-approved)
    (asserts! (not (get partner-b-approved agreement)) err-already-approved)
    
    ;; Update agreement status to active
    (map-set marriage-agreements agreement-id
      (merge agreement {
        partner-b-approved: true,
        status: status-active
      })
    )
    
    (print {
      event: "agreement-approved",
      agreement-id: agreement-id,
      approver: caller,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Register an asset to the agreement
(define-public (register-asset
  (agreement-id uint)
  (asset-name (string-ascii 50))
  (asset-type (string-ascii 20))
  (value uint)
  (owner-a-pct uint)
  (owner-b-pct uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
      (new-asset-id (+ (var-get asset-nonce) u1))
      (current-count (default-to u0 (map-get? agreement-asset-count agreement-id)))
    )
    ;; Validations
    (asserts! (or (is-eq caller (get partner-a agreement)) (is-eq caller (get partner-b agreement))) err-not-authorized)
    (asserts! (is-eq (get status agreement) status-active) err-agreement-not-active)
    (asserts! (is-eq (+ owner-a-pct owner-b-pct) u100) err-invalid-percentage)
    (asserts! (> value u0) err-invalid-value)
    
    ;; Create asset
    (map-set assets new-asset-id {
      agreement-id: agreement-id,
      asset-name: asset-name,
      asset-type: asset-type,
      current-value: value,
      owner-a-percentage: owner-a-pct,
      owner-b-percentage: owner-b-pct,
      registration-timestamp: stacks-block-height,
      last-updated: stacks-block-height,
      registered-by: caller
    })
    
    ;; Update asset count
    (map-set agreement-asset-count agreement-id (+ current-count u1))
    
    ;; Update nonce
    (var-set asset-nonce new-asset-id)
    
    (print {
      event: "asset-registered",
      asset-id: new-asset-id,
      agreement-id: agreement-id,
      asset-name: asset-name,
      value: value,
      timestamp: stacks-block-height
    })
    
    (ok new-asset-id)
  )
)

;; Update asset value
(define-public (update-asset-value (asset-id uint) (new-value uint))
  (let
    (
      (asset (unwrap! (map-get? assets asset-id) err-asset-not-found))
      (agreement (unwrap! (map-get? marriage-agreements (get agreement-id asset)) err-agreement-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (or (is-eq caller (get partner-a agreement)) (is-eq caller (get partner-b agreement))) err-not-authorized)
    (asserts! (> new-value u0) err-invalid-value)
    
    ;; Update asset
    (map-set assets asset-id
      (merge asset {
        current-value: new-value,
        last-updated: stacks-block-height
      })
    )
    
    (print {
      event: "asset-updated",
      asset-id: asset-id,
      new-value: new-value,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Initiate dissolution of the marriage agreement
(define-public (initiate-dissolution (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (or (is-eq caller (get partner-a agreement)) (is-eq caller (get partner-b agreement))) err-not-authorized)
    (asserts! (is-eq (get status agreement) status-active) err-agreement-not-active)
    (asserts! (not (get dispute-flagged agreement)) err-dispute-active)
    
    ;; Update agreement status
    (map-set marriage-agreements agreement-id
      (merge agreement {
        status: status-dissolution-initiated,
        dissolution-initiated-by: (some caller),
        dissolution-timestamp: (some stacks-block-height)
      })
    )
    
    (print {
      event: "dissolution-initiated",
      agreement-id: agreement-id,
      initiated-by: caller,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Finalize dissolution after cooling period
(define-public (finalize-dissolution (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
      (dissolution-time (unwrap! (get dissolution-timestamp agreement) err-dissolution-not-initiated))
    )
    ;; Validations
    (asserts! (or (is-eq caller (get partner-a agreement)) (is-eq caller (get partner-b agreement))) err-not-authorized)
    (asserts! (is-eq (get status agreement) status-dissolution-initiated) err-agreement-not-active)
    (asserts! (>= (- stacks-block-height dissolution-time) cooling-period-blocks) err-cooling-period-active)
    
    ;; Update agreement status to dissolved
    (map-set marriage-agreements agreement-id
      (merge agreement {
        status: status-dissolved
      })
    )
    
    (print {
      event: "dissolution-finalized",
      agreement-id: agreement-id,
      finalized-by: caller,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Flag a dispute
(define-public (flag-dispute (agreement-id uint) (arbitrator-address principal))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
    )
    ;; Validations
    (asserts! (or (is-eq caller (get partner-a agreement)) (is-eq caller (get partner-b agreement))) err-not-authorized)
    (asserts! (or (is-eq (get status agreement) status-active) (is-eq (get status agreement) status-dissolution-initiated)) err-agreement-not-active)
    
    ;; Update agreement with dispute flag
    (map-set marriage-agreements agreement-id
      (merge agreement {
        status: status-disputed,
        dispute-flagged: true,
        dispute-timestamp: (some stacks-block-height),
        arbitrator: (some arbitrator-address)
      })
    )
    
    (print {
      event: "dispute-flagged",
      agreement-id: agreement-id,
      flagged-by: caller,
      arbitrator: arbitrator-address,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Resolve dispute (only arbitrator can call)
(define-public (resolve-dispute (agreement-id uint) (resolution-notes (string-ascii 200)))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (caller tx-sender)
      (assigned-arbitrator (unwrap! (get arbitrator agreement) err-not-authorized))
    )
    ;; Validations
    (asserts! (is-eq caller assigned-arbitrator) err-not-authorized)
    (asserts! (is-eq (get status agreement) status-disputed) err-dispute-active)
    
    ;; Update agreement - resolve dispute and move to dissolution
    (map-set marriage-agreements agreement-id
      (merge agreement {
        status: status-dissolution-initiated,
        dispute-flagged: false,
        dissolution-timestamp: (some stacks-block-height)
      })
    )
    
    (print {
      event: "dispute-resolved",
      agreement-id: agreement-id,
      arbitrator: caller,
      resolution: resolution-notes,
      timestamp: stacks-block-height
    })
    
    (ok true)
  )
)

;; Read-only Functions

;; Get agreement details
(define-read-only (get-agreement (agreement-id uint))
  (ok (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
)

;; Get asset details
(define-read-only (get-asset (asset-id uint))
  (ok (unwrap! (map-get? assets asset-id) err-asset-not-found))
)

;; Get agreement ID for a principal
(define-read-only (get-agreement-id-for-principal (principal-address principal))
  (ok (map-get? principal-to-agreement principal-address))
)

;; Get asset count for agreement
(define-read-only (get-asset-count (agreement-id uint))
  (ok (default-to u0 (map-get? agreement-asset-count agreement-id)))
)

;; Get current status
(define-read-only (get-agreement-status (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
    )
    (ok (get status agreement))
  )
)

;; Calculate asset split based on current terms and sunset clause
(define-read-only (calculate-split (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (time-elapsed (- stacks-block-height (get registration-timestamp agreement)))
      (sunset-reached (>= time-elapsed (get sunset-duration-blocks agreement)))
    )
    (if (and (get sunset-clause-enabled agreement) sunset-reached)
      (ok {
        partner-a-percentage: (get sunset-split-percentage-a agreement),
        partner-b-percentage: (get sunset-split-percentage-b agreement),
        sunset-applied: true
      })
      (ok {
        partner-a-percentage: (get initial-split-percentage-a agreement),
        partner-b-percentage: (get initial-split-percentage-b agreement),
        sunset-applied: false
      })
    )
  )
)

;; Check if sunset clause is eligible
(define-read-only (check-sunset-eligibility (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (time-elapsed (- stacks-block-height (get registration-timestamp agreement)))
    )
    (ok {
      sunset-enabled: (get sunset-clause-enabled agreement),
      time-elapsed: time-elapsed,
      sunset-duration-required: (get sunset-duration-blocks agreement),
      eligible: (>= time-elapsed (get sunset-duration-blocks agreement))
    })
  )
)

;; Get dissolution terms
(define-read-only (get-dissolution-terms (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
    )
    (ok {
      status: (get status agreement),
      dissolution-initiated-by: (get dissolution-initiated-by agreement),
      dissolution-timestamp: (get dissolution-timestamp agreement),
      cooling-period-remaining: 
        (if (is-some (get dissolution-timestamp agreement))
          (let ((dissolution-time (unwrap-panic (get dissolution-timestamp agreement))))
            (if (>= (- stacks-block-height dissolution-time) cooling-period-blocks)
              u0
              (- cooling-period-blocks (- stacks-block-height dissolution-time))
            )
          )
          u0
        )
    })
  )
)

;; Check if minimum duration requirement is met
(define-read-only (check-minimum-duration-met (agreement-id uint))
  (let
    (
      (agreement (unwrap! (map-get? marriage-agreements agreement-id) err-agreement-not-found))
      (time-elapsed (- stacks-block-height (get registration-timestamp agreement)))
    )
    (ok (>= time-elapsed (get minimum-duration-blocks agreement)))
  )
)

;; title: marriage-prenup-agreement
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

