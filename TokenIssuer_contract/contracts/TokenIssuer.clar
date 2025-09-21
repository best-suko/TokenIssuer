
;; title: TokenIssuer
;; version: 1.0.0
;; summary: Address reputation system for token project issuer credibility and success scoring
;; description: This contract manages reputation scores for token project issuers based on their track record,
;;              project success metrics, and community feedback. It provides a decentralized way to assess
;;              the credibility of token project creators and helps investors make informed decisions.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_ISSUER_NOT_FOUND (err u404))
(define-constant ERR_INVALID_SCORE (err u400))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_PARAMS (err u422))

;; Score ranges
(define-constant MIN_SCORE u0)
(define-constant MAX_SCORE u100)
(define-constant INITIAL_SCORE u50)

;; data vars
;;
(define-data-var contract-admin principal CONTRACT_OWNER)
(define-data-var total-issuers uint u0)

;; data maps
;;
;; Main issuer reputation data
(define-map issuer-reputation
  principal
  {
    reputation-score: uint,
    total-projects: uint,
    successful-projects: uint,
    failed-projects: uint,
    total-raised: uint,
    registration-block: uint,
    last-updated: uint,
    is-verified: bool
  }
)

;; Project tracking for each issuer
(define-map issuer-projects
  { issuer: principal, project-id: uint }
  {
    project-name: (string-ascii 64),
    target-amount: uint,
    raised-amount: uint,
    status: (string-ascii 20), ;; "active", "successful", "failed", "cancelled"
    created-block: uint,
    end-block: uint
  }
)

;; Community feedback and ratings
(define-map community-ratings
  { issuer: principal, rater: principal }
  {
    rating: uint, ;; 1-5 stars
    comment: (string-ascii 256),
    timestamp: uint
  }
)

;; Verification records
(define-map verification-records
  principal
  {
    verifier: principal,
    verification-type: (string-ascii 32), ;; "kyc", "audit", "community"
    verification-date: uint,
    expiry-date: uint,
    is-active: bool
  }
)

;; public functions
;;

;; Register a new issuer
(define-public (register-issuer)
  (let ((issuer tx-sender))
    (asserts! (is-none (map-get? issuer-reputation issuer)) ERR_ALREADY_EXISTS)
    (map-set issuer-reputation issuer {
      reputation-score: INITIAL_SCORE,
      total-projects: u0,
      successful-projects: u0,
      failed-projects: u0,
      total-raised: u0,
      registration-block: block-height,
      last-updated: block-height,
      is-verified: false
    })
    (var-set total-issuers (+ (var-get total-issuers) u1))
    (ok true)
  )
)

;; Add a new project for an issuer
(define-public (add-project (project-name (string-ascii 64)) (target-amount uint) (duration-blocks uint))
  (let (
    (issuer tx-sender)
    (issuer-data (unwrap! (map-get? issuer-reputation issuer) ERR_ISSUER_NOT_FOUND))
    (project-id (+ (get total-projects issuer-data) u1))
  )
    (asserts! (> target-amount u0) ERR_INVALID_PARAMS)
    (asserts! (> duration-blocks u0) ERR_INVALID_PARAMS)
    (asserts! (> (len project-name) u0) ERR_INVALID_PARAMS)

    ;; Update issuer's total projects
    (map-set issuer-reputation issuer
      (merge issuer-data {
        total-projects: project-id,
        last-updated: block-height
      })
    )

    ;; Add project record
    (map-set issuer-projects { issuer: issuer, project-id: project-id } {
      project-name: project-name,
      target-amount: target-amount,
      raised-amount: u0,
      status: "active",
      created-block: block-height,
      end-block: (+ block-height duration-blocks)
    })

    (ok project-id)
  )
)

;; Update project status and calculate reputation impact
(define-public (update-project-status (project-id uint) (final-raised-amount uint) (status (string-ascii 20)))
  (let (
    (issuer tx-sender)
    (issuer-data (unwrap! (map-get? issuer-reputation issuer) ERR_ISSUER_NOT_FOUND))
    (project-data (unwrap! (map-get? issuer-projects { issuer: issuer, project-id: project-id }) ERR_ISSUER_NOT_FOUND))
  )
    (asserts! (or (is-eq status "successful") (is-eq status "failed") (is-eq status "cancelled")) ERR_INVALID_PARAMS)

    ;; Update project data
    (map-set issuer-projects { issuer: issuer, project-id: project-id }
      (merge project-data {
        raised-amount: final-raised-amount,
        status: status
      })
    )

    ;; Update issuer reputation based on project outcome
    (let (
      (new-reputation-data (if (is-eq status "successful")
        {
          reputation-score: (calculate-new-score (get reputation-score issuer-data) true),
          successful-projects: (+ (get successful-projects issuer-data) u1),
          failed-projects: (get failed-projects issuer-data),
          total-raised: (+ (get total-raised issuer-data) final-raised-amount),
          last-updated: block-height
        }
        {
          reputation-score: (calculate-new-score (get reputation-score issuer-data) false),
          successful-projects: (get successful-projects issuer-data),
          failed-projects: (+ (get failed-projects issuer-data) u1),
          total-raised: (get total-raised issuer-data),
          last-updated: block-height
        }
      ))
    )
      (map-set issuer-reputation issuer
        (merge issuer-data new-reputation-data)
      )
      (ok true)
    )
  )
)

;; Submit community rating for an issuer
(define-public (submit-rating (issuer principal) (rating uint) (comment (string-ascii 256)))
  (let ((rater tx-sender))
    (asserts! (is-some (map-get? issuer-reputation issuer)) ERR_ISSUER_NOT_FOUND)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_SCORE)
    (asserts! (not (is-eq rater issuer)) ERR_NOT_AUTHORIZED)

    (map-set community-ratings { issuer: issuer, rater: rater } {
      rating: rating,
      comment: comment,
      timestamp: block-height
    })
    (ok true)
  )
)

;; Verify an issuer (admin only)
(define-public (verify-issuer (issuer principal) (verification-type (string-ascii 32)) (validity-blocks uint))
  (let ((admin (var-get contract-admin)))
    (asserts! (is-eq tx-sender admin) ERR_NOT_AUTHORIZED)
    (asserts! (is-some (map-get? issuer-reputation issuer)) ERR_ISSUER_NOT_FOUND)

    ;; Update issuer verification status
    (map-set issuer-reputation issuer
      (merge (unwrap-panic (map-get? issuer-reputation issuer)) {
        is-verified: true,
        last-updated: block-height
      })
    )

    ;; Add verification record
    (map-set verification-records issuer {
      verifier: admin,
      verification-type: verification-type,
      verification-date: block-height,
      expiry-date: (+ block-height validity-blocks),
      is-active: true
    })

    (ok true)
  )
)

;; Update contract admin (current admin only)
(define-public (update-admin (new-admin principal))
  (let ((current-admin (var-get contract-admin)))
    (asserts! (is-eq tx-sender current-admin) ERR_NOT_AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; read only functions
;;

;; Get issuer reputation data
(define-read-only (get-issuer-reputation (issuer principal))
  (map-get? issuer-reputation issuer)
)

;; Get project details
(define-read-only (get-project-details (issuer principal) (project-id uint))
  (map-get? issuer-projects { issuer: issuer, project-id: project-id })
)

;; Get community rating
(define-read-only (get-community-rating (issuer principal) (rater principal))
  (map-get? community-ratings { issuer: issuer, rater: rater })
)

;; Get verification record
(define-read-only (get-verification-record (issuer principal))
  (map-get? verification-records issuer)
)

;; Calculate success rate for an issuer
(define-read-only (get-success-rate (issuer principal))
  (match (map-get? issuer-reputation issuer)
    issuer-data
      (let (
        (total (get total-projects issuer-data))
        (successful (get successful-projects issuer-data))
      )
        (if (is-eq total u0)
          (ok u0)
          (ok (/ (* successful u100) total))
        )
      )
    (err ERR_ISSUER_NOT_FOUND)
  )
)

;; Get total number of registered issuers
(define-read-only (get-total-issuers)
  (var-get total-issuers)
)

;; Get current contract admin
(define-read-only (get-contract-admin)
  (var-get contract-admin)
)

;; Check if issuer is verified and verification is still valid
(define-read-only (is-issuer-verified (issuer principal))
  (match (map-get? verification-records issuer)
    verification-data
      (and
        (get is-active verification-data)
        (< block-height (get expiry-date verification-data))
      )
    false
  )
)

;; private functions
;;

;; Calculate new reputation score based on project outcome
(define-private (calculate-new-score (current-score uint) (is-success bool))
  (if is-success
    ;; Successful project: increase score (diminishing returns for high scores)
    (let ((increase (if (> current-score u80) u2 u5)))
      (if (> (+ current-score increase) MAX_SCORE)
        MAX_SCORE
        (+ current-score increase)
      )
    )
    ;; Failed project: decrease score (larger penalty for high scores)
    (let ((decrease (if (> current-score u80) u8 u5)))
      (if (< current-score decrease)
        MIN_SCORE
        (- current-score decrease)
      )
    )
  )
)
