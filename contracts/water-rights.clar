;; Irrigato Water Rights Management Contract
;; Manages irrigation water rights, allocations, and transfers for equitable water sharing

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-RIGHTS-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-ALLOCATION (err u102))
(define-constant ERR-INVALID-TRANSFER (err u103))
(define-constant ERR-ALLOCATION-EXPIRED (err u104))
(define-constant ERR-RIGHTS-ALREADY-EXIST (err u105))
(define-constant ERR-INVALID-PRIORITY (err u106))
(define-constant ERR-SEASON-NOT-ACTIVE (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-TRANSFER-TO-SELF (err u109))

;; Data Variables
(define-data-var rights-counter uint u0)
(define-data-var current-season uint u1) ;; 1=Spring, 2=Summer, 3=Fall, 4=Winter
(define-data-var total-water-available uint u1000000) ;; Total water in gallons
(define-data-var water-price-per-gallon uint u1) ;; Price in microSTX
(define-data-var emergency-mode bool false)

;; Priority Levels
(define-constant PRIORITY-CRITICAL u1)
(define-constant PRIORITY-HIGH u2)
(define-constant PRIORITY-MEDIUM u3)
(define-constant PRIORITY-LOW u4)

;; Usage Types
(define-constant TYPE-AGRICULTURAL u1)
(define-constant TYPE-RESIDENTIAL u2)
(define-constant TYPE-INDUSTRIAL u3)
(define-constant TYPE-CONSERVATION u4)
(define-constant TYPE-EMERGENCY u5)

;; Data Maps
(define-map water-rights
  principal
  {
    rights-id: uint,
    land-area: uint,           ;; in acres
    annual-allocation: uint,    ;; in gallons per year
    current-allocation: uint,   ;; current season allocation
    property-id: (string-ascii 50),
    usage-type: uint,
    priority-level: uint,
    registration-block: uint,
    active: bool,
    total-used-current-season: uint
  }
)

(define-map seasonal-allocations
  { user: principal, season: uint }
  {
    allocated-amount: uint,
    used-amount: uint,
    allocation-date: uint,
    expires-at: uint,
    efficiency-bonus: uint
  }
)

(define-map water-transfers
  uint
  {
    from-user: principal,
    to-user: principal,
    amount: uint,
    transfer-date: uint,
    duration-blocks: uint,
    transfer-type: (string-ascii 20), ;; "permanent" or "temporary"
    active: bool
  }
)

(define-map user-balances
  principal
  uint
)

(define-map priority-multipliers
  uint
  uint ;; multiplier in percentage (100 = 1.0x, 150 = 1.5x)
)

;; Public Functions

;; Register new water rights
(define-public (register-rights 
  (land-area uint)
  (annual-allocation uint)
  (property-id (string-ascii 50))
  (usage-type uint)
  (priority-level uint))
  (let
    (
      (rights-id (+ (var-get rights-counter) u1))
      (current-allocation (calculate-seasonal-allocation annual-allocation (var-get current-season)))
    )
    (asserts! (is-none (map-get? water-rights tx-sender)) ERR-RIGHTS-ALREADY-EXIST)
    (asserts! (> land-area u0) ERR-INVALID-AMOUNT)
    (asserts! (> annual-allocation u0) ERR-INVALID-AMOUNT)
    (asserts! (<= usage-type TYPE-EMERGENCY) ERR-INVALID-PRIORITY)
    (asserts! (<= priority-level PRIORITY-LOW) ERR-INVALID-PRIORITY)
    
    (map-set water-rights tx-sender
      {
        rights-id: rights-id,
        land-area: land-area,
        annual-allocation: annual-allocation,
        current-allocation: current-allocation,
        property-id: property-id,
        usage-type: usage-type,
        priority-level: priority-level,
        registration-block: burn-block-height,
        active: true,
        total-used-current-season: u0
      }
    )
    
    ;; Set initial seasonal allocation
    (map-set seasonal-allocations
      { user: tx-sender, season: (var-get current-season) }
      {
        allocated-amount: current-allocation,
        used-amount: u0,
        allocation-date: burn-block-height,
        expires-at: (+ burn-block-height u4320), ;; ~30 days
        efficiency-bonus: u0
      }
    )
    
    (var-set rights-counter rights-id)
    (ok rights-id)
  )
)

;; Allocate seasonal water distribution
(define-public (allocate-seasonal-water (season uint))
  (let
    (
      (rights-info (unwrap! (map-get? water-rights tx-sender) ERR-RIGHTS-NOT-FOUND))
      (new-allocation (calculate-seasonal-allocation (get annual-allocation rights-info) season))
    )
    (asserts! (get active rights-info) ERR-RIGHTS-NOT-FOUND)
    (asserts! (<= season u4) ERR-INVALID-AMOUNT)
    
    ;; Update current allocation
    (map-set water-rights tx-sender
      (merge rights-info {
        current-allocation: new-allocation,
        total-used-current-season: u0
      })
    )
    
    ;; Create new seasonal allocation record
    (map-set seasonal-allocations
      { user: tx-sender, season: season }
      {
        allocated-amount: new-allocation,
        used-amount: u0,
        allocation-date: burn-block-height,
        expires-at: (+ burn-block-height u4320), ;; ~30 days
        efficiency-bonus: u0
      }
    )
    
    (ok new-allocation)
  )
)

;; Transfer water rights between users
(define-public (transfer-rights
  (recipient principal)
  (amount uint)
  (duration-blocks uint)
  (transfer-type (string-ascii 20)))
  (let
    (
      (sender-rights (unwrap! (map-get? water-rights tx-sender) ERR-RIGHTS-NOT-FOUND))
      (transfer-id (+ (var-get rights-counter) u1))
    )
    (asserts! (not (is-eq tx-sender recipient)) ERR-TRANSFER-TO-SELF)
    (asserts! (get active sender-rights) ERR-RIGHTS-NOT-FOUND)
    (asserts! (>= (get current-allocation sender-rights) amount) ERR-INSUFFICIENT-ALLOCATION)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Reduce sender's allocation
    (map-set water-rights tx-sender
      (merge sender-rights {
        current-allocation: (- (get current-allocation sender-rights) amount)
      })
    )
    
    ;; Increase recipient's allocation (create rights if they don't exist)
    (match (map-get? water-rights recipient)
      recipient-rights 
      (map-set water-rights recipient
        (merge recipient-rights {
          current-allocation: (+ (get current-allocation recipient-rights) amount)
        })
      )
      ;; Create basic rights for recipient if they don't exist
      (map-set water-rights recipient
        {
          rights-id: (+ transfer-id u1000), ;; Offset for transferred rights
          land-area: u0,
          annual-allocation: amount,
          current-allocation: amount,
          property-id: "TRANSFERRED",
          usage-type: TYPE-AGRICULTURAL,
          priority-level: PRIORITY-MEDIUM,
          registration-block: burn-block-height,
          active: true,
          total-used-current-season: u0
        }
      )
    )
    
    ;; Record the transfer
    (map-set water-transfers transfer-id
      {
        from-user: tx-sender,
        to-user: recipient,
        amount: amount,
        transfer-date: burn-block-height,
        duration-blocks: duration-blocks,
        transfer-type: transfer-type,
        active: true
      }
    )
    
    (ok transfer-id)
  )
)

;; Update water allocation based on availability
(define-public (update-allocation (new-total-available uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (> new-total-available u0) ERR-INVALID-AMOUNT)
    
    (var-set total-water-available new-total-available)
    (ok true)
  )
)

;; Set priority level for user's water rights
(define-public (set-priority (new-priority uint))
  (let
    (
      (rights-info (unwrap! (map-get? water-rights tx-sender) ERR-RIGHTS-NOT-FOUND))
    )
    (asserts! (<= new-priority PRIORITY-LOW) ERR-INVALID-PRIORITY)
    (asserts! (get active rights-info) ERR-RIGHTS-NOT-FOUND)
    
    (map-set water-rights tx-sender
      (merge rights-info { priority-level: new-priority })
    )
    
    (ok true)
  )
)

;; Emergency allocation during drought
(define-public (emergency-allocation (emergency-amount uint))
  (let
    (
      (rights-info (unwrap! (map-get? water-rights tx-sender) ERR-RIGHTS-NOT-FOUND))
    )
    (asserts! (var-get emergency-mode) ERR-SEASON-NOT-ACTIVE)
    (asserts! (is-eq (get priority-level rights-info) PRIORITY-CRITICAL) ERR-NOT-AUTHORIZED)
    (asserts! (> emergency-amount u0) ERR-INVALID-AMOUNT)
    
    ;; Add emergency allocation
    (map-set water-rights tx-sender
      (merge rights-info {
        current-allocation: (+ (get current-allocation rights-info) emergency-amount)
      })
    )
    
    (ok emergency-amount)
  )
)

;; Toggle emergency mode (admin only)
(define-public (set-emergency-mode (emergency bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (var-set emergency-mode emergency)
    (ok emergency)
  )
)

;; Read-only Functions

;; Get user's water rights information
(define-read-only (get-rights-info (user principal))
  (map-get? water-rights user)
)

;; Get seasonal allocation information
(define-read-only (get-seasonal-allocation (user principal) (season uint))
  (map-get? seasonal-allocations { user: user, season: season })
)

;; Get transfer information
(define-read-only (get-transfer-info (transfer-id uint))
  (map-get? water-transfers transfer-id)
)

;; Get current water availability
(define-read-only (get-water-availability)
  (var-get total-water-available)
)

;; Get current season
(define-read-only (get-current-season)
  (var-get current-season)
)

;; Check if user has sufficient allocation
(define-read-only (check-allocation-sufficient (user principal) (required-amount uint))
  (match (map-get? water-rights user)
    rights-info (>= (get current-allocation rights-info) required-amount)
    false
  )
)

;; Get priority multiplier
(define-read-only (get-priority-multiplier (priority-level uint))
  (default-to u100 (map-get? priority-multipliers priority-level))
)

;; Check if emergency mode is active
(define-read-only (is-emergency-mode)
  (var-get emergency-mode)
)

;; Get water rights counter
(define-read-only (get-rights-counter)
  (var-get rights-counter)
)

;; Private Functions

;; Calculate seasonal allocation based on annual amount
(define-private (calculate-seasonal-allocation (annual-amount uint) (season uint))
  (let
    (
      (base-seasonal-amount (/ annual-amount u4)) ;; Divide by 4 seasons
    )
    (if (is-eq season u2) ;; Summer gets more allocation
      (/ (* base-seasonal-amount u150) u100) ;; 1.5x for summer
      (if (is-eq season u4) ;; Winter gets less
        (/ (* base-seasonal-amount u50) u100) ;; 0.5x for winter
        base-seasonal-amount ;; Normal for spring/fall
      )
    )
  )
)

;; Initialize priority multipliers (called once at deployment)
(begin
  (map-set priority-multipliers PRIORITY-CRITICAL u200) ;; 2.0x multiplier
  (map-set priority-multipliers PRIORITY-HIGH u150)     ;; 1.5x multiplier  
  (map-set priority-multipliers PRIORITY-MEDIUM u100)   ;; 1.0x multiplier
  (map-set priority-multipliers PRIORITY-LOW u75)       ;; 0.75x multiplier
)

