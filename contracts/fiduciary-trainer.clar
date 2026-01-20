(define-constant err-invalid-amount (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-member-not-found (err u102))

(define-data-var member-counter uint u0)

(define-map committee-members
  { member-id: uint }
  {
    trainer: principal,
    member-name: (string-ascii 50),
    fiduciary-certified: bool,
    training-hours: uint,
    last-assessment: uint
  }
)

(define-map deal-evaluations
  { member-id: uint, deal-id: uint }
  {
    deal-name: (string-ascii 50),
    evaluation-score: uint,
    risk-rating: uint,
    recommendation: (string-ascii 80)
  }
)

(define-map risk-assessments
  { member-id: uint, assessment-id: uint }
  {
    assessment-type: (string-ascii 40),
    market-risk: uint,
    credit-risk: uint,
    operational-risk: uint,
    total-risk-score: uint
  }
)

(define-map decision-frameworks
  { member-id: uint, framework-id: uint }
  {
    framework-name: (string-ascii 50),
    criteria-count: uint,
    decision-process: (string-ascii 80),
    last-used: uint
  }
)

(define-public (register-member
  (member-name (string-ascii 50)))
  (let ((member-id (var-get member-counter)))
    (map-set committee-members
      { member-id: member-id }
      {
        trainer: tx-sender,
        member-name: member-name,
        fiduciary-certified: false,
        training-hours: u0,
        last-assessment: burn-block-height
      }
    )
    (var-set member-counter (+ member-id u1))
    (ok member-id)
  )
)

(define-public (complete-fiduciary-training
  (member-id uint)
  (hours uint))
  (let ((member (map-get? committee-members { member-id: member-id })))
    (asserts! (is-some member) err-member-not-found)
    (asserts! (is-eq tx-sender (get trainer (unwrap-panic member))) err-unauthorized)
    (asserts! (> hours u0) err-invalid-amount)
    (map-set committee-members
      { member-id: member-id }
      (merge (unwrap-panic member) { fiduciary-certified: true, training-hours: hours })
    )
    (ok true)
  )
)

(define-public (evaluate-deal
  (member-id uint)
  (deal-id uint)
  (deal-name (string-ascii 50))
  (score uint)
  (risk uint)
  (recommendation (string-ascii 80)))
  (let ((member (map-get? committee-members { member-id: member-id })))
    (asserts! (is-some member) err-member-not-found)
    (asserts! (is-eq tx-sender (get trainer (unwrap-panic member))) err-unauthorized)
    (asserts! (and (>= score u0) (<= score u100)) err-invalid-amount)
    (map-set deal-evaluations
      { member-id: member-id, deal-id: deal-id }
      {
        deal-name: deal-name,
        evaluation-score: score,
        risk-rating: risk,
        recommendation: recommendation
      }
    )
    (ok true)
  )
)

(define-public (assess-risk
  (member-id uint)
  (assessment-id uint)
  (assessment-type (string-ascii 40))
  (market-risk uint)
  (credit-risk uint)
  (operational-risk uint))
  (let ((member (map-get? committee-members { member-id: member-id })))
    (asserts! (is-some member) err-member-not-found)
    (asserts! (is-eq tx-sender (get trainer (unwrap-panic member))) err-unauthorized)
    (let ((total-risk (+ market-risk (+ credit-risk operational-risk))))
      (map-set risk-assessments
        { member-id: member-id, assessment-id: assessment-id }
        {
          assessment-type: assessment-type,
          market-risk: market-risk,
          credit-risk: credit-risk,
          operational-risk: operational-risk,
          total-risk-score: total-risk
        }
      )
    )
    (ok true)
  )
)

(define-public (establish-framework
  (member-id uint)
  (framework-id uint)
  (framework-name (string-ascii 50))
  (criteria-count uint)
  (process (string-ascii 80)))
  (let ((member (map-get? committee-members { member-id: member-id })))
    (asserts! (is-some member) err-member-not-found)
    (asserts! (is-eq tx-sender (get trainer (unwrap-panic member))) err-unauthorized)
    (map-set decision-frameworks
      { member-id: member-id, framework-id: framework-id }
      {
        framework-name: framework-name,
        criteria-count: criteria-count,
        decision-process: process,
        last-used: burn-block-height
      }
    )
    (ok true)
  )
)

(define-read-only (get-member (member-id uint))
  (map-get? committee-members { member-id: member-id })
)

(define-read-only (get-deal-evaluation (member-id uint) (deal-id uint))
  (map-get? deal-evaluations { member-id: member-id, deal-id: deal-id })
)

(define-read-only (get-risk-assessment (member-id uint) (assessment-id uint))
  (map-get? risk-assessments { member-id: member-id, assessment-id: assessment-id })
)
