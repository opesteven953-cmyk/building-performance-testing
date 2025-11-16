(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1001))
(define-constant ERR_INVALID_ID (err u1002))
(define-constant ERR_TEST_FAILED (err u1003))

(define-map system-verification-tests
  { test-id: uint }
  {
    building-id: (string-ascii 64),
    system-type: (string-ascii 64),
    test-status: (string-ascii 32),
    pass-rate: uint
  }
)

(define-map performance-measurements
  { measurement-id: uint }
  {
    test-id: uint,
    metric-name: (string-ascii 128),
    measured-value: uint,
    acceptable-range-min: uint,
    acceptable-range-max: uint
  }
)

(define-map optimization-recommendations
  { recommendation-id: uint }
  {
    test-id: uint,
    improvement-area: (string-ascii 128),
    estimated-savings: uint,
    priority-level: uint
  }
)

(define-map certifications
  { certification-id: uint }
  {
    building-id: (string-ascii 64),
    certification-type: (string-ascii 64),
    issue-date: uint,
    expiry-date: uint
  }
)

(define-data-var next-test-id uint u0)
(define-data-var next-measurement-id uint u0)
(define-data-var next-recommendation-id uint u0)
(define-data-var next-certification-id uint u0)
(define-data-var total-tests-passed uint u0)
(define-data-var total-buildings-certified uint u0)

(define-public (create-verification-test (building-id (string-ascii 64)) (system-type (string-ascii 64)) (pass-rate uint))
  (begin
    (asserts! (and (>= pass-rate u0) (<= pass-rate u100)) (err u1004))
    (let ((test-id (var-get next-test-id)))
      (map-set system-verification-tests
        { test-id: test-id }
        {
          building-id: building-id,
          system-type: system-type,
          test-status: "pending",
          pass-rate: pass-rate
        }
      )
      (var-set next-test-id (+ test-id u1))
      (if (>= pass-rate u80) (var-set total-tests-passed (+ (var-get total-tests-passed) u1)) u0)
      (ok test-id)
    )
  )
)

(define-public (record-performance-measurement (test-id uint) (metric-name (string-ascii 128)) (measured-val uint) (min-range uint) (max-range uint))
  (begin
    (asserts! (is-some (map-get? system-verification-tests { test-id: test-id })) ERR_INVALID_ID)
    (let ((measurement-id (var-get next-measurement-id)))
      (map-set performance-measurements
        { measurement-id: measurement-id }
        {
          test-id: test-id,
          metric-name: metric-name,
          measured-value: measured-val,
          acceptable-range-min: min-range,
          acceptable-range-max: max-range
        }
      )
      (var-set next-measurement-id (+ measurement-id u1))
      (ok measurement-id)
    )
  )
)

(define-public (suggest-optimization (test-id uint) (improvement-area (string-ascii 128)) (savings uint) (priority uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((rec-id (var-get next-recommendation-id)))
      (map-set optimization-recommendations
        { recommendation-id: rec-id }
        {
          test-id: test-id,
          improvement-area: improvement-area,
          estimated-savings: savings,
          priority-level: priority
        }
      )
      (var-set next-recommendation-id (+ rec-id u1))
      (ok rec-id)
    )
  )
)

(define-public (issue-certification (building-id (string-ascii 64)) (cert-type (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (let ((cert-id (var-get next-certification-id)))
      (map-set certifications
        { certification-id: cert-id }
        {
          building-id: building-id,
          certification-type: cert-type,
          issue-date: u0,
          expiry-date: u0
        }
      )
      (var-set next-certification-id (+ cert-id u1))
      (var-set total-buildings-certified (+ (var-get total-buildings-certified) u1))
      (ok cert-id)
    )
  )
)

(define-read-only (get-verification-test (test-id uint))
  (map-get? system-verification-tests { test-id: test-id })
)

(define-read-only (get-performance-measurement (measurement-id uint))
  (map-get? performance-measurements { measurement-id: measurement-id })
)

(define-read-only (get-optimization-recommendation (recommendation-id uint))
  (map-get? optimization-recommendations { recommendation-id: recommendation-id })
)

(define-read-only (get-certification (certification-id uint))
  (map-get? certifications { certification-id: certification-id })
)

(define-read-only (get-commissioning-status)
  {
    total-tests: (var-get next-test-id),
    total-measurements: (var-get next-measurement-id),
    total-recommendations: (var-get next-recommendation-id),
    total-certifications: (var-get next-certification-id),
    tests-passed: (var-get total-tests-passed),
    buildings-certified: (var-get total-buildings-certified)
  }
)

