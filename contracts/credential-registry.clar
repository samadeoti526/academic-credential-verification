;; Academic Credential Registry Smart Contract
;; Manages the issuance, storage, and lifecycle of academic credentials on the blockchain

;; Error constants
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_CREDENTIAL_NOT_FOUND (err u101))
(define-constant ERR_INVALID_INSTITUTION (err u102))
(define-constant ERR_CREDENTIAL_EXISTS (err u103))
(define-constant ERR_INVALID_STATUS (err u104))
(define-constant ERR_STUDENT_LIMIT_EXCEEDED (err u105))
(define-constant ERR_INVALID_DEGREE_TYPE (err u106))

;; Status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_SUSPENDED u2)
(define-constant STATUS_REVOKED u3)
(define-constant STATUS_PENDING u4)

;; Degree type constants
(define-constant DEGREE_BACHELOR u1)
(define-constant DEGREE_MASTER u2)
(define-constant DEGREE_DOCTORATE u3)
(define-constant DEGREE_CERTIFICATE u4)
(define-constant DEGREE_DIPLOMA u5)

;; Contract owner
(define-data-var contract-owner principal tx-sender)
(define-data-var credential-counter uint u0)
(define-data-var total-institutions uint u0)

;; Institution data structure
(define-map institutions
  { institution-id: uint }
  {
    name: (string-ascii 100),
    country: (string-ascii 50),
    authorized: bool,
    admin: principal,
    credentials-issued: uint,
    registration-date: uint
  }
)

;; Credential data structure
(define-map credentials
  { credential-id: uint }
  {
    student: principal,
    institution-id: uint,
    degree-type: uint,
    field-of-study: (string-ascii 100),
    graduation-date: uint,
    issue-date: uint,
    status: uint,
    credential-hash: (buff 32),
    gpa: (optional uint),
    honors: (optional (string-ascii 50))
  }
)

;; Map student to their credentials
(define-map student-credentials
  { student: principal }
  { credential-list: (list 50 uint) }
)

;; Map institution to their issued credentials
(define-map institution-credentials
  { institution-id: uint }
  { credential-list: (list 1000 uint) }
)

;; Credential verification requests
(define-map verification-requests
  { request-id: uint }
  {
    requester: principal,
    credential-id: uint,
    request-date: uint,
    status: uint
  }
)

;; Institution authorization requests
(define-map auth-requests
  { request-id: uint }
  {
    institution: principal,
    institution-name: (string-ascii 100),
    country: (string-ascii 50),
    request-date: uint,
    approved: bool
  }
)

(define-data-var auth-request-counter uint u0)
(define-data-var verification-request-counter uint u0)

;; Private helper functions
(define-private (is-valid-degree-type (degree-type uint))
  (or
    (is-eq degree-type DEGREE_BACHELOR)
    (or
      (is-eq degree-type DEGREE_MASTER)
      (or
        (is-eq degree-type DEGREE_DOCTORATE)
        (or
          (is-eq degree-type DEGREE_CERTIFICATE)
          (is-eq degree-type DEGREE_DIPLOMA)
        )
      )
    )
  )
)

(define-private (is-valid-status (status uint))
  (or
    (is-eq status STATUS_ACTIVE)
    (or
      (is-eq status STATUS_SUSPENDED)
      (or
        (is-eq status STATUS_REVOKED)
        (is-eq status STATUS_PENDING)
      )
    )
  )
)

(define-private (get-next-credential-id)
  (let
    ((current-id (var-get credential-counter)))
    (var-set credential-counter (+ current-id u1))
    current-id
  )
)

(define-private (add-credential-to-student (student principal) (credential-id uint))
  (let
    (
      (current-list (default-to (list) (get credential-list (map-get? student-credentials { student: student }))))
    )
    (if (< (len current-list) u50)
      (match (as-max-len? (append current-list credential-id) u50)
        new-list
        (begin
          (map-set student-credentials
            { student: student }
            { credential-list: new-list }
          )
          true
        )
        false
      )
      false
    )
  )
)

(define-private (add-credential-to-institution (institution-id uint) (credential-id uint))
  (let
    (
      (current-list (default-to (list) (get credential-list (map-get? institution-credentials { institution-id: institution-id }))))
    )
    (if (< (len current-list) u1000)
      (match (as-max-len? (append current-list credential-id) u1000)
        new-list
        (begin
          (map-set institution-credentials
            { institution-id: institution-id }
            { credential-list: new-list }
          )
          true
        )
        false
      )
      false
    )
  )
)

;; Admin functions
(define-public (register-institution (name (string-ascii 100)) (country (string-ascii 50)) (admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
    (let
      ((institution-id (var-get total-institutions)))
      (map-set institutions
        { institution-id: institution-id }
        {
          name: name,
          country: country,
          authorized: true,
          admin: admin,
          credentials-issued: u0,
          registration-date: block-height
        }
      )
      (var-set total-institutions (+ (var-get total-institutions) u1))
      (ok institution-id)
    )
  )
)

(define-public (update-institution-status (institution-id uint) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
    (match (map-get? institutions { institution-id: institution-id })
      institution-data
      (begin
        (map-set institutions
          { institution-id: institution-id }
          (merge institution-data { authorized: authorized })
        )
        (ok true)
      )
      ERR_INVALID_INSTITUTION
    )
  )
)

;; Institution functions
(define-public (issue-credential
    (student principal)
    (degree-type uint)
    (field-of-study (string-ascii 100))
    (graduation-date uint)
    (credential-hash (buff 32))
    (gpa (optional uint))
    (honors (optional (string-ascii 50)))
  )
  (let
    (
      (credential-id (get-next-credential-id))
      (institution-id (unwrap! (get-institution-id-by-admin tx-sender) ERR_NOT_AUTHORIZED))
    )
    (asserts! (is-valid-degree-type degree-type) ERR_INVALID_DEGREE_TYPE)
    (asserts! (is-none (map-get? credentials { credential-id: credential-id })) ERR_CREDENTIAL_EXISTS)
    (asserts! (is-institution-authorized institution-id) ERR_NOT_AUTHORIZED)
    
    ;; Create credential record
    (map-set credentials
      { credential-id: credential-id }
      {
        student: student,
        institution-id: institution-id,
        degree-type: degree-type,
        field-of-study: field-of-study,
        graduation-date: graduation-date,
        issue-date: block-height,
        status: STATUS_ACTIVE,
        credential-hash: credential-hash,
        gpa: gpa,
        honors: honors
      }
    )
    
    ;; Update mappings
    (add-credential-to-student student credential-id)
    (add-credential-to-institution institution-id credential-id)
    
    ;; Update institution statistics
    (update-institution-credential-count institution-id)
    
    (ok credential-id)
  )
)

(define-public (update-credential-status (credential-id uint) (new-status uint))
  (begin
    (asserts! (is-valid-status new-status) ERR_INVALID_STATUS)
    (match (map-get? credentials { credential-id: credential-id })
      credential-data
      (let
        ((institution-id (get institution-id credential-data)))
        (asserts! (is-institution-admin institution-id tx-sender) ERR_NOT_AUTHORIZED)
        (map-set credentials
          { credential-id: credential-id }
          (merge credential-data { status: new-status })
        )
        (ok true)
      )
      ERR_CREDENTIAL_NOT_FOUND
    )
  )
)

;; Public read functions
(define-read-only (get-credential (credential-id uint))
  (map-get? credentials { credential-id: credential-id })
)

(define-read-only (get-institution (institution-id uint))
  (map-get? institutions { institution-id: institution-id })
)

(define-read-only (get-student-credentials (student principal))
  (default-to (list) (get credential-list (map-get? student-credentials { student: student })))
)

(define-read-only (get-institution-credentials (institution-id uint))
  (default-to (list) (get credential-list (map-get? institution-credentials { institution-id: institution-id })))
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (map-get? credentials { credential-id: credential-id })
    credential-data
    (is-eq (get status credential-data) STATUS_ACTIVE)
    false
  )
)

(define-read-only (get-contract-stats)
  {
    total-credentials: (var-get credential-counter),
    total-institutions: (var-get total-institutions),
    contract-owner: (var-get contract-owner)
  }
)

;; Private helper functions for authorization
(define-private (get-institution-id-by-admin (admin principal))
  (let
    ((institution-check (filter is-admin-match (enumerate-institutions))))
    (if (> (len institution-check) u0)
      (some (unwrap-panic (element-at institution-check u0)))
      none
    )
  )
)

(define-private (is-admin-match (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution-data
    (is-eq (get admin institution-data) tx-sender)
    false
  )
)

(define-private (enumerate-institutions)
  (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19)
)

(define-private (is-institution-authorized (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution-data
    (get authorized institution-data)
    false
  )
)

(define-private (is-institution-admin (institution-id uint) (user principal))
  (match (map-get? institutions { institution-id: institution-id })
    institution-data
    (is-eq (get admin institution-data) user)
    false
  )
)

(define-private (update-institution-credential-count (institution-id uint))
  (match (map-get? institutions { institution-id: institution-id })
    institution-data
    (map-set institutions
      { institution-id: institution-id }
      (merge institution-data { credentials-issued: (+ (get credentials-issued institution-data) u1) })
    )
    false
  )
)

