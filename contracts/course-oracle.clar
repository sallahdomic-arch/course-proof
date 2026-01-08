;; CourseProof - Blockchain Course Completion Oracle
;; Auto-verify and store course completion certificates on-chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-institution-not-approved (err u105))
(define-constant err-certificate-revoked (err u106))
(define-constant err-certificate-expired (err u107))
(define-constant err-invalid-course (err u108))
(define-constant err-cannot-revoke (err u109))

;; Verification levels
(define-constant verification-basic u1)
(define-constant verification-verified u2)
(define-constant verification-premium u3)

;; Data Variables
(define-data-var institution-counter uint u0)
(define-data-var course-counter uint u0)
(define-data-var certificate-counter uint u0)
(define-data-var total-certificates-issued uint u0)
(define-data-var total-institutions uint u0)

;; Data Maps

;; Institution registry
(define-map institutions
  { institution-id: uint }
  {
    name: (string-ascii 100),
    admin: principal,
    approved: bool,
    registration-date: uint,
    total-certificates: uint,
    active: bool
  }
)

;; Institution lookup by admin principal
(define-map institution-by-admin
  { admin: principal }
  { institution-id: uint }
)

;; Course catalog
(define-map courses
  { course-id: uint }
  {
    course-name: (string-ascii 100),
    institution-id: uint,
    credit-hours: uint,
    category: (string-ascii 50),
    active: bool,
    created-at: uint
  }
)

;; Certificates
(define-map certificates
  { certificate-id: uint }
  {
    student: principal,
    course-id: uint,
    institution-id: uint,
    issue-date: uint,
    verification-level: uint,
    expiration-date: (optional uint),
    revoked: bool,
    revocation-reason: (optional (string-ascii 200)),
    grade: (optional (string-ascii 10))
  }
)

;; Student certificate lookup
(define-map student-certificates
  { student: principal, index: uint }
  { certificate-id: uint }
)

;; Student certificate count
(define-map student-certificate-count
  { student: principal }
  { count: uint }
)

;; Course completion tracking
(define-map course-completions
  { course-id: uint, student: principal }
  { completed: bool, certificate-id: uint }
)

;; Institution course count
(define-map institution-course-count
  { institution-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (get-institution-by-admin (admin principal))
  (map-get? institution-by-admin { admin: admin })
)

(define-private (is-institution-admin (institution-id uint) (admin principal))
  (match (map-get? institutions { institution-id: institution-id })
    institution (is-eq (get admin institution) admin)
    false
  )
)

(define-private (is-institution-approved (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution (and (get approved institution) (get active institution))
    false
  )
)

(define-private (increment-student-certificate-count (student principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? student-certificate-count { student: student }))))
    )
    (map-set student-certificate-count
      { student: student }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

;; Public Functions - Institution Management

(define-public (register-institution (name (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get institution-counter) u1))
      (existing (get-institution-by-admin tx-sender))
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    
    (map-set institutions
      { institution-id: new-id }
      {
        name: name,
        admin: tx-sender,
        approved: false,
        registration-date: stacks-block-height,
        total-certificates: u0,
        active: true
      }
    )
    (map-set institution-by-admin
      { admin: tx-sender }
      { institution-id: new-id }
    )
    (var-set institution-counter new-id)
    (var-set total-institutions (+ (var-get total-institutions) u1))
    (ok new-id)
  )
)

(define-public (approve-institution (institution-id uint))
  (let
    (
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { approved: true })
    )
    (ok true)
  )
)

(define-public (deactivate-institution (institution-id uint))
  (let
    (
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { active: false })
    )
    (ok true)
  )
)

;; Public Functions - Course Management

(define-public (add-course 
    (course-name (string-ascii 100))
    (credit-hours uint)
    (category (string-ascii 50))
  )
  (let
    (
      (institution-data (unwrap! (get-institution-by-admin tx-sender) err-unauthorized))
      (institution-id (get institution-id institution-data))
      (new-course-id (+ (var-get course-counter) u1))
      (current-course-count (default-to u0 (get count (map-get? institution-course-count { institution-id: institution-id }))))
    )
    (asserts! (is-institution-approved institution-id) err-institution-not-approved)
    (asserts! (> (len course-name) u0) err-invalid-input)
    (asserts! (> credit-hours u0) err-invalid-input)
    
    (map-set courses
      { course-id: new-course-id }
      {
        course-name: course-name,
        institution-id: institution-id,
        credit-hours: credit-hours,
        category: category,
        active: true,
        created-at: stacks-block-height
      }
    )
    (map-set institution-course-count
      { institution-id: institution-id }
      { count: (+ current-course-count u1) }
    )
    (var-set course-counter new-course-id)
    (ok new-course-id)
  )
)

(define-public (deactivate-course (course-id uint))
  (let
    (
      (course (unwrap! (map-get? courses { course-id: course-id }) err-not-found))
      (institution-data (unwrap! (get-institution-by-admin tx-sender) err-unauthorized))
      (institution-id (get institution-id institution-data))
    )
    (asserts! (is-eq (get institution-id course) institution-id) err-unauthorized)
    (map-set courses
      { course-id: course-id }
      (merge course { active: false })
    )
    (ok true)
  )
)

;; Public Functions - Certificate Management

(define-public (issue-certificate
    (student principal)
    (course-id uint)
    (verification-level uint)
    (expiration-date (optional uint))
    (grade (optional (string-ascii 10)))
  )
  (let
    (
      (institution-data (unwrap! (get-institution-by-admin tx-sender) err-unauthorized))
      (institution-id (get institution-id institution-data))
      (course (unwrap! (map-get? courses { course-id: course-id }) err-invalid-course))
      (institution (unwrap! (map-get? institutions { institution-id: institution-id }) err-not-found))
      (new-cert-id (+ (var-get certificate-counter) u1))
      (student-index (increment-student-certificate-count student))
    )
    (asserts! (is-institution-approved institution-id) err-institution-not-approved)
    (asserts! (get active course) err-invalid-course)
    (asserts! (is-eq (get institution-id course) institution-id) err-unauthorized)
    (asserts! (or (is-eq verification-level verification-basic)
                  (is-eq verification-level verification-verified)
                  (is-eq verification-level verification-premium)) err-invalid-input)
    
    (map-set certificates
      { certificate-id: new-cert-id }
      {
        student: student,
        course-id: course-id,
        institution-id: institution-id,
        issue-date: stacks-block-height,
        verification-level: verification-level,
        expiration-date: expiration-date,
        revoked: false,
        revocation-reason: none,
        grade: grade
      }
    )
    
    (map-set student-certificates
      { student: student, index: student-index }
      { certificate-id: new-cert-id }
    )
    
    (map-set course-completions
      { course-id: course-id, student: student }
      { completed: true, certificate-id: new-cert-id }
    )
    
    (map-set institutions
      { institution-id: institution-id }
      (merge institution { total-certificates: (+ (get total-certificates institution) u1) })
    )
    
    (var-set certificate-counter new-cert-id)
    (var-set total-certificates-issued (+ (var-get total-certificates-issued) u1))
    (ok new-cert-id)
  )
)

(define-public (revoke-certificate
    (certificate-id uint)
    (reason (string-ascii 200))
  )
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
      (institution-data (unwrap! (get-institution-by-admin tx-sender) err-unauthorized))
      (institution-id (get institution-id institution-data))
    )
    (asserts! (is-eq (get institution-id certificate) institution-id) err-cannot-revoke)
    (asserts! (not (get revoked certificate)) err-certificate-revoked)
    
    (map-set certificates
      { certificate-id: certificate-id }
      (merge certificate { 
        revoked: true,
        revocation-reason: (some reason)
      })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

(define-read-only (verify-certificate (certificate-id uint))
  (match (map-get? certificates { certificate-id: certificate-id })
    certificate
      (if (get revoked certificate)
        (ok { valid: false, reason: "Certificate has been revoked" })
        (match (get expiration-date certificate)
          expiry
            (if (> stacks-block-height expiry)
              (ok { valid: false, reason: "Certificate has expired" })
              (ok { valid: true, reason: "Certificate is valid" })
            )
          (ok { valid: true, reason: "Certificate is valid" })
        )
      )
    err-not-found
  )
)

(define-read-only (get-student-certificate-by-index (student principal) (index uint))
  (match (map-get? student-certificates { student: student, index: index })
    cert-ref (map-get? certificates { certificate-id: (get certificate-id cert-ref) })
    none
  )
)

(define-read-only (get-student-certificate-count (student principal))
  (default-to u0 (get count (map-get? student-certificate-count { student: student })))
)

(define-read-only (has-completed-course (course-id uint) (student principal))
  (default-to false (get completed (map-get? course-completions { course-id: course-id, student: student })))
)

(define-read-only (get-course-completion (course-id uint) (student principal))
  (map-get? course-completions { course-id: course-id, student: student })
)

(define-read-only (get-institution-course-count (institution-id uint))
  (default-to u0 (get count (map-get? institution-course-count { institution-id: institution-id })))
)

(define-read-only (get-total-certificates)
  (var-get total-certificates-issued)
)

(define-read-only (get-total-institutions)
  (var-get total-institutions)
)

(define-read-only (get-contract-owner)
  contract-owner
)

(define-read-only (get-institution-id-by-admin (admin principal))
  (map-get? institution-by-admin { admin: admin })
)

(define-read-only (is-institution-active (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution (and (get approved institution) (get active institution))
    false
  )
)

(define-read-only (get-certificate-details (certificate-id uint))
  (match (map-get? certificates { certificate-id: certificate-id })
    certificate
      (let
        (
          (course (unwrap! (map-get? courses { course-id: (get course-id certificate) }) none))
          (institution (unwrap! (map-get? institutions { institution-id: (get institution-id certificate) }) none))
        )
        (some {
          certificate: certificate,
          course-name: (get course-name course),
          institution-name: (get name institution),
          credit-hours: (get credit-hours course)
        })
      )
    none
  )
)

;; title: course-oracle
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

