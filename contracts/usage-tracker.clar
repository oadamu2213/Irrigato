;; Irrigato Usage Tracking Contract
;; Tracks water consumption, monitors compliance, and manages conservation incentives

;; Constants
(define-constant CONTRACT-ADMIN tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-USAGE-NOT-FOUND (err u201))
(define-constant ERR-INVALID-USAGE (err u202))
(define-constant ERR-COMPLIANCE-VIOLATION (err u203))
(define-constant ERR-ALREADY-REPORTED (err u204))
(define-constant ERR-INSUFFICIENT-REWARDS (err u205))
(define-constant ERR-INVALID-PERIOD (err u206))
(define-constant ERR-NO-VIOLATIONS (err u207))
(define-constant ERR-PENALTY-ALREADY-APPLIED (err u208))
(define-constant ERR-INVALID-AMOUNT (err u209))

;; Data Variables
(define-data-var usage-record-counter uint u0)
(define-data-var violation-counter uint u0)
(define-data-var total-conservation-rewards uint u10000) ;; Pool of reward tokens
(define-data-var conservation-rate uint u10) ;; Rewards per gallon saved
(define-data-var penalty-rate uint u5) ;; Penalty per gallon over limit
(define-data-var reporting-period-blocks uint u1440) ;; ~10 days

;; Usage Categories
(define-constant CATEGORY-IRRIGATION u1)
(define-constant CATEGORY-LIVESTOCK u2)
(define-constant CATEGORY-CROP-WASHING u3)
(define-constant CATEGORY-EQUIPMENT-CLEANING u4)
(define-constant CATEGORY-OTHER u5)

;; Violation Severity Levels
(define-constant SEVERITY-MINOR u1)     ;; 1-10% over limit
(define-constant SEVERITY-MODERATE u2)  ;; 11-25% over limit
(define-constant SEVERITY-SERIOUS u3)   ;; 26-50% over limit
(define-constant SEVERITY-SEVERE u4)    ;; >50% over limit

;; Data Maps
(define-map usage-records
  uint
  {
    user: principal,
    amount-used: uint,
    usage-category: uint,
    timestamp: uint,
    period-start: uint,
    period-end: uint,
    verified: bool,
    efficiency-score: uint
  }
)

(define-map user-usage-summary
  { user: principal, period: uint }
  {
    total-used: uint,
    allocated-amount: uint,
    usage-efficiency: uint, ;; percentage
    conservation-bonus: uint,
    penalty-amount: uint,
    period-start: uint,
    period-end: uint
  }
)

(define-map violation-reports
  uint
  {
    reported-user: principal,
    reporter: principal,
    violation-amount: uint,
    severity-level: uint,
    report-timestamp: uint,
    investigated: bool,
    penalty-applied: bool,
    evidence: (string-ascii 200)
  }
)

(define-map user-compliance-record
  principal
  {
    total-violations: uint,
    total-penalties: uint,
    compliance-score: uint, ;; 0-100 percentage
    last-violation: uint,
    warning-count: uint,
    good-standing: bool
  }
)

(define-map conservation-rewards
  principal
  uint ;; Total rewards earned
)

(define-map daily-usage
  { user: principal, day: uint }
  uint ;; Amount used that day
)

;; Public Functions

;; Record water usage
(define-public (record-usage
  (amount-used uint)
  (usage-category uint)
  (period-start uint)
  (period-end uint))
  (let
    (
      (record-id (+ (var-get usage-record-counter) u1))
      (efficiency-score (calculate-efficiency-score tx-sender amount-used))
    )
    (asserts! (> amount-used u0) ERR-INVALID-AMOUNT)
    (asserts! (<= usage-category CATEGORY-OTHER) ERR-INVALID-USAGE)
    (asserts! (< period-start period-end) ERR-INVALID-PERIOD)
    
    ;; Record the usage
    (map-set usage-records record-id
      {
        user: tx-sender,
        amount-used: amount-used,
        usage-category: usage-category,
        timestamp: burn-block-height,
        period-start: period-start,
        period-end: period-end,
        verified: false,
        efficiency-score: efficiency-score
      }
    )
    
    ;; Update user's usage summary
    (update-usage-summary tx-sender amount-used period-start period-end)
    
    ;; Update daily usage tracking
    (update-daily-usage tx-sender amount-used)
    
    ;; Check for compliance violations
    (let ((compliance-check (check-compliance tx-sender amount-used)))
    
      (var-set usage-record-counter record-id)
      (ok record-id)
    )
  )
)

;; Check compliance against allocation
(define-public (check-compliance (user principal) (current-usage uint))
  (let
    (
      (current-period (/ burn-block-height (var-get reporting-period-blocks)))
      (usage-summary (map-get? user-usage-summary { user: user, period: current-period }))
    )
    (match usage-summary
      summary-data
      (let
        (
          (allocated (get allocated-amount summary-data))
          (total-used (get total-used summary-data))
          (over-limit-amount (if (> total-used allocated) (- total-used allocated) u0))
        )
        (if (> over-limit-amount u0)
          (begin
            ;; Create violation if over limit
            (let ((violation-result (create-violation-internal user over-limit-amount)))
              (ok false) ;; Not compliant
            )
          )
          (ok true) ;; Compliant
        )
      )
      (ok true) ;; No summary yet, assume compliant
    )
  )
)

;; Report usage violation
(define-public (report-violation
  (violator principal)
  (violation-amount uint)
  (evidence (string-ascii 200)))
  (let
    (
      (violation-id (+ (var-get violation-counter) u1))
      (severity (calculate-violation-severity violation-amount))
    )
    (asserts! (> violation-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (is-eq tx-sender violator)) ERR-NOT-AUTHORIZED)
    
    (map-set violation-reports violation-id
      {
        reported-user: violator,
        reporter: tx-sender,
        violation-amount: violation-amount,
        severity-level: severity,
        report-timestamp: burn-block-height,
        investigated: false,
        penalty-applied: false,
        evidence: evidence
      }
    )
    
    ;; Update compliance record
    (update-compliance-record violator)
    
    (var-set violation-counter violation-id)
    (ok violation-id)
  )
)

;; Distribute conservation rewards
(define-public (distribute-rewards (user principal))
  (let
    (
      (current-period (/ burn-block-height (var-get reporting-period-blocks)))
      (usage-summary (unwrap! (map-get? user-usage-summary { user: user, period: current-period }) ERR-USAGE-NOT-FOUND))
      (allocated (get allocated-amount usage-summary))
      (used (get total-used usage-summary))
      (saved-amount (if (< used allocated) (- allocated used) u0))
      (reward-amount (* saved-amount (var-get conservation-rate)))
    )
    (asserts! (> saved-amount u0) ERR-INSUFFICIENT-REWARDS)
    (asserts! (<= reward-amount (var-get total-conservation-rewards)) ERR-INSUFFICIENT-REWARDS)
    
    ;; Award conservation tokens
    (map-set conservation-rewards user
      (+ (default-to u0 (map-get? conservation-rewards user)) reward-amount)
    )
    
    ;; Deduct from reward pool
    (var-set total-conservation-rewards (- (var-get total-conservation-rewards) reward-amount))
    
    ;; Update usage summary with bonus
    (map-set user-usage-summary { user: user, period: current-period }
      (merge usage-summary { conservation-bonus: reward-amount })
    )
    
    (ok reward-amount)
  )
)

;; Generate usage report for user
(define-public (generate-report (user principal) (period uint))
  (let
    (
      (usage-summary (map-get? user-usage-summary { user: user, period: period }))
      (compliance-record (map-get? user-compliance-record user))
    )
    (ok {
      usage-data: usage-summary,
      compliance-data: compliance-record,
      report-timestamp: burn-block-height
    })
  )
)

;; Apply penalty for violation
(define-public (apply-penalty (violation-id uint))
  (let
    (
      (violation (unwrap! (map-get? violation-reports violation-id) ERR-USAGE-NOT-FOUND))
      (penalty-amount (* (get violation-amount violation) (var-get penalty-rate)))
    )
    (asserts! (is-eq tx-sender CONTRACT-ADMIN) ERR-NOT-AUTHORIZED)
    (asserts! (not (get penalty-applied violation)) ERR-PENALTY-ALREADY-APPLIED)
    
    ;; Mark penalty as applied
    (map-set violation-reports violation-id
      (merge violation { penalty-applied: true })
    )
    
    ;; Update compliance record with penalty
    (match (map-get? user-compliance-record (get reported-user violation))
      compliance-data
      (map-set user-compliance-record (get reported-user violation)
        (merge compliance-data {
          total-penalties: (+ (get total-penalties compliance-data) penalty-amount),
          compliance-score: (if (> (get compliance-score compliance-data) u10) 
                             (- (get compliance-score compliance-data) u10) u0)
        })
      )
      ;; Create new compliance record if none exists
      (map-set user-compliance-record (get reported-user violation)
        {
          total-violations: u1,
          total-penalties: penalty-amount,
          compliance-score: u90,
          last-violation: burn-block-height,
          warning-count: u0,
          good-standing: false
        }
      )
    )
    
    (ok penalty-amount)
  )
)

;; Read-only Functions

;; Get usage record
(define-read-only (get-usage-record (record-id uint))
  (map-get? usage-records record-id)
)

;; Get user usage summary for period
(define-read-only (get-usage-summary (user principal) (period uint))
  (map-get? user-usage-summary { user: user, period: period })
)

;; Get violation report
(define-read-only (get-violation-report (violation-id uint))
  (map-get? violation-reports violation-id)
)

;; Get user compliance record
(define-read-only (get-compliance-record (user principal))
  (map-get? user-compliance-record user)
)

;; Get conservation rewards for user
(define-read-only (get-conservation-rewards (user principal))
  (default-to u0 (map-get? conservation-rewards user))
)

;; Get daily usage
(define-read-only (get-daily-usage (user principal) (day uint))
  (default-to u0 (map-get? daily-usage { user: user, day: day }))
)

;; Get usage record counter
(define-read-only (get-usage-counter)
  (var-get usage-record-counter)
)

;; Get violation counter
(define-read-only (get-violation-counter)
  (var-get violation-counter)
)

;; Check if user is in good standing
(define-read-only (is-user-compliant (user principal))
  (match (map-get? user-compliance-record user)
    compliance-data (get good-standing compliance-data)
    true ;; Default to compliant if no record
  )
)

;; Get current reporting period
(define-read-only (get-current-period)
  (/ burn-block-height (var-get reporting-period-blocks))
)

;; Private Functions

;; Update user's usage summary
(define-private (update-usage-summary (user principal) (amount uint) (period-start uint) (period-end uint))
  (let
    (
      (current-period (/ burn-block-height (var-get reporting-period-blocks)))
      (existing-summary (map-get? user-usage-summary { user: user, period: current-period }))
    )
    (match existing-summary
      summary-data
      (map-set user-usage-summary { user: user, period: current-period }
        (merge summary-data {
          total-used: (+ (get total-used summary-data) amount),
          usage-efficiency: (calculate-usage-efficiency user)
        })
      )
      ;; Create new summary if none exists
      (map-set user-usage-summary { user: user, period: current-period }
        {
          total-used: amount,
          allocated-amount: u5000, ;; Default allocation, should be fetched from water-rights
          usage-efficiency: (calculate-usage-efficiency user),
          conservation-bonus: u0,
          penalty-amount: u0,
          period-start: period-start,
          period-end: period-end
        }
      )
    )
  )
)

;; Update daily usage tracking
(define-private (update-daily-usage (user principal) (amount uint))
  (let
    (
      (today (/ burn-block-height u144)) ;; Approximate daily blocks
      (current-daily-usage (default-to u0 (map-get? daily-usage { user: user, day: today })))
    )
    (map-set daily-usage { user: user, day: today }
      (+ current-daily-usage amount)
    )
  )
)

;; Create violation record internally
(define-private (create-violation-internal (user principal) (violation-amount uint))
  (let
    (
      (violation-id (+ (var-get violation-counter) u1))
      (severity (calculate-violation-severity violation-amount))
    )
    (map-set violation-reports violation-id
      {
        reported-user: user,
        reporter: CONTRACT-ADMIN, ;; System-generated violation
        violation-amount: violation-amount,
        severity-level: severity,
        report-timestamp: burn-block-height,
        investigated: true,
        penalty-applied: false,
        evidence: "Automated compliance check"
      }
    )
    
    (var-set violation-counter violation-id)
    (ok violation-id)
  )
)

;; Calculate violation severity based on amount
(define-private (calculate-violation-severity (violation-amount uint))
  (if (<= violation-amount u100)
    SEVERITY-MINOR
    (if (<= violation-amount u500)
      SEVERITY-MODERATE
      (if (<= violation-amount u1000)
        SEVERITY-SERIOUS
        SEVERITY-SEVERE
      )
    )
  )
)

;; Calculate efficiency score for user
(define-private (calculate-efficiency-score (user principal) (amount-used uint))
  ;; Simplified efficiency calculation - in practice would consider multiple factors
  (let
    (
      (base-score u100)
      (usage-factor (if (> amount-used u1000) u80 u100))
    )
    (if (< usage-factor base-score) usage-factor base-score)
  )
)

;; Calculate usage efficiency percentage
(define-private (calculate-usage-efficiency (user principal))
  ;; Simplified calculation - could be more sophisticated
  (let
    (
      (base-efficiency u85)
    )
    base-efficiency
  )
)

;; Update user compliance record
(define-private (update-compliance-record (user principal))
  (match (map-get? user-compliance-record user)
    compliance-data
    (map-set user-compliance-record user
      (merge compliance-data {
        total-violations: (+ (get total-violations compliance-data) u1),
        last-violation: burn-block-height,
        compliance-score: (if (> (get compliance-score compliance-data) u5) 
                           (- (get compliance-score compliance-data) u5) u0),
        good-standing: (< (+ (get total-violations compliance-data) u1) u3)
      })
    )
    ;; Create new compliance record
    (map-set user-compliance-record user
      {
        total-violations: u1,
        total-penalties: u0,
        compliance-score: u95,
        last-violation: burn-block-height,
        warning-count: u1,
        good-standing: true
      }
    )
  )
)

