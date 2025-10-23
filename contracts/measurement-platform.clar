;; Measurement Platform for Energy Efficiency Verification
;; Manages baseline establishment, monitoring protocols, savings calculation, and reporting

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-data (err u103))

(define-data-var project-nonce uint u0)

(define-map verification-projects
  { project-id: uint }
  {
    client: principal,
    verifier: principal,
    facility-id: (string-ascii 50),
    baseline-established: bool,
    monitoring-active: bool,
    created-at: uint
  }
)

(define-map baselines
  { project-id: uint }
  {
    baseline-consumption: uint,
    measurement-period: uint,
    data-hash: (string-ascii 64),
    established-by: principal,
    established-at: uint
  }
)

(define-map monitoring-readings
  { project-id: uint, reading-period: uint }
  {
    consumption: uint,
    reading-hash: (string-ascii 64),
    recorded-by: principal,
    recorded-at: uint
  }
)

(define-map savings-reports
  { project-id: uint, report-period: uint }
  {
    total-savings: uint,
    percentage-savings: uint,
    verified: bool,
    report-hash: (string-ascii 64),
    submitted-at: uint
  }
)

(define-map verifiers
  { verifier: principal }
  { certified: bool, projects-verified: uint, accuracy-rating: uint }
)

(define-public (register-verifier)
  (ok (map-set verifiers
    { verifier: tx-sender }
    { certified: false, projects-verified: u0, accuracy-rating: u0 }
  ))
)

(define-public (certify-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (verifier-data (unwrap! (map-get? verifiers { verifier: verifier }) err-not-found))
      )
      (ok (map-set verifiers
        { verifier: verifier }
        (merge verifier-data { certified: true })
      ))
    )
  )
)

(define-public (create-project (facility-id (string-ascii 50)) (verifier principal))
  (let
    (
      (project-id (var-get project-nonce))
      (verifier-data (unwrap! (map-get? verifiers { verifier: verifier }) err-not-found))
    )
    (asserts! (get certified verifier-data) err-unauthorized)
    (map-set verification-projects
      { project-id: project-id }
      {
        client: tx-sender,
        verifier: verifier,
        facility-id: facility-id,
        baseline-established: false,
        monitoring-active: false,
        created-at: stacks-block-height
      }
    )
    (var-set project-nonce (+ project-id u1))
    (ok project-id)
  )
)

(define-public (establish-baseline
  (project-id uint)
  (baseline-consumption uint)
  (measurement-period uint)
  (data-hash (string-ascii 64)))
  (let
    (
      (project (unwrap! (map-get? verification-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get verifier project)) err-unauthorized)
    (asserts! (> baseline-consumption u0) err-invalid-data)
    (asserts! (> measurement-period u0) err-invalid-data)
    (map-set baselines
      { project-id: project-id }
      {
        baseline-consumption: baseline-consumption,
        measurement-period: measurement-period,
        data-hash: data-hash,
        established-by: tx-sender,
        established-at: stacks-block-height
      }
    )
    (ok (map-set verification-projects
      { project-id: project-id }
      (merge project { baseline-established: true })
    ))
  )
)

(define-public (start-monitoring (project-id uint))
  (let
    (
      (project (unwrap! (map-get? verification-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get client project)) (is-eq tx-sender (get verifier project))) err-unauthorized)
    (asserts! (get baseline-established project) err-invalid-data)
    (ok (map-set verification-projects
      { project-id: project-id }
      (merge project { monitoring-active: true })
    ))
  )
)

(define-public (record-reading
  (project-id uint)
  (reading-period uint)
  (consumption uint)
  (reading-hash (string-ascii 64)))
  (let
    (
      (project (unwrap! (map-get? verification-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get verifier project)) err-unauthorized)
    (asserts! (get monitoring-active project) err-invalid-data)
    (asserts! (> consumption u0) err-invalid-data)
    (ok (map-set monitoring-readings
      { project-id: project-id, reading-period: reading-period }
      {
        consumption: consumption,
        reading-hash: reading-hash,
        recorded-by: tx-sender,
        recorded-at: stacks-block-height
      }
    ))
  )
)

(define-public (submit-savings-report
  (project-id uint)
  (report-period uint)
  (total-savings uint)
  (percentage-savings uint)
  (report-hash (string-ascii 64)))
  (let
    (
      (project (unwrap! (map-get? verification-projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get verifier project)) err-unauthorized)
    (asserts! (get monitoring-active project) err-invalid-data)
    (asserts! (<= percentage-savings u100) err-invalid-data)
    (ok (map-set savings-reports
      { project-id: project-id, report-period: report-period }
      {
        total-savings: total-savings,
        percentage-savings: percentage-savings,
        verified: false,
        report-hash: report-hash,
        submitted-at: stacks-block-height
      }
    ))
  )
)

(define-public (verify-savings-report (project-id uint) (report-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (report (unwrap! (map-get? savings-reports { project-id: project-id, report-period: report-period }) err-not-found))
      )
      (ok (map-set savings-reports
        { project-id: project-id, report-period: report-period }
        (merge report { verified: true })
      ))
    )
  )
)

(define-read-only (get-project (project-id uint))
  (ok (map-get? verification-projects { project-id: project-id }))
)

(define-read-only (get-baseline (project-id uint))
  (ok (map-get? baselines { project-id: project-id }))
)

(define-read-only (get-reading (project-id uint) (reading-period uint))
  (ok (map-get? monitoring-readings { project-id: project-id, reading-period: reading-period }))
)

(define-read-only (get-savings-report (project-id uint) (report-period uint))
  (ok (map-get? savings-reports { project-id: project-id, report-period: report-period }))
)

(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? verifiers { verifier: verifier }))
)
