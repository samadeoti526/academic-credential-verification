;; Academic Credential Verification System
;; Provides verification services for academic credentials stored in the registry

;; Error constants
(define-constant ERR_CREDENTIAL_NOT_FOUND (err u200))
(define-constant ERR_INVALID_VERIFIER (err u201))
(define-constant ERR_VERIFICATION_EXPIRED (err u202))
(define-constant ERR_NOT_AUTHORIZED (err u203))
(define-constant ERR_INVALID_REQUEST (err u204))
(define-constant ERR_VERIFICATION_EXISTS (err u205))
(define-constant ERR_INVALID_STATUS (err u206))
(define-constant ERR_INVALID_HASH (err u207))

;; Verification status constants
(define-constant VERIFICATION_PENDING u1)
(define-constant VERIFICATION_APPROVED u2)
(define-constant VERIFICATION_REJECTED u3)
(define-constant VERIFICATION_EXPIRED u4)

;; Verification type constants
(define-constant VERIFICATION_BASIC u1)
(define-constant VERIFICATION_DETAILED u2)
(define-constant VERIFICATION_AUDIT u3)

;; Contract configuration
(define-data-var contract-owner principal tx-sender)
(define-data-var verification-counter uint u0)
(define-data-var audit-counter uint u0)
(define-data-var verification-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var registry-contract principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.credential-registry)

;; Verification records
(define-map verification-records
  { verification-id: uint }
  {
    requester: principal,
    credential-id: uint,
    verification-type: uint,
    request-timestamp: uint,
    completion-timestamp: (optional uint),
    status: uint,
    result: (optional bool),
    notes: (optional (string-ascii 500)),
    expiry-timestamp: uint
  }
)

;; Verification requests by credential
(define-map credential-verifications
  { credential-id: uint }
  { verification-list: (list 100 uint) }
)

;; Verification requests by requester
(define-map requester-verifications
  { requester: principal }
  { verification-list: (list 200 uint) }
)

;; Authorized verifiers
(define-map authorized-verifiers
  { verifier: principal }
  {
    organization: (string-ascii 100),
    authorization-date: uint,
    active: bool,
    verification-count: uint,
    success-rate: uint
  }
)

;; Verification audit trail
(define-map audit-trail
  { audit-id: uint }
  {
    verification-id: uint,
    auditor: principal,
    audit-timestamp: uint,
    audit-result: bool,
    audit-notes: (string-ascii 500)
  }
)

;; Batch verification requests
(define-map batch-verifications
  { batch-id: uint }
  {
    requester: principal,
    credential-ids: (list 50 uint),
    verification-type: uint,
    status: uint,
    completed-count: uint,
    total-count: uint,
    request-timestamp: uint
  }
)

(define-data-var batch-counter uint u0)

;; Private helper functions
(define-private (is-valid-verification-type (vtype uint))
  (or
    (is-eq vtype VERIFICATION_BASIC)
    (or
      (is-eq vtype VERIFICATION_DETAILED)
      (is-eq vtype VERIFICATION_AUDIT)
    )
  )
)

(define-private (is-valid-verification-status (status uint))
  (or
    (is-eq status VERIFICATION_PENDING)
    (or
      (is-eq status VERIFICATION_APPROVED)
      (or
        (is-eq status VERIFICATION_REJECTED)
        (is-eq status VERIFICATION_EXPIRED)
      )
    )
  )
)

(define-private (get-next-verification-id)
  (let
    ((current-id (var-get verification-counter)))
    (var-set verification-counter (+ current-id u1))
    current-id
  )
)

(define-private (get-next-audit-id)
  (let
    ((current-id (var-get audit-counter)))
    (var-set audit-counter (+ current-id u1))
    current-id
  )
)

(define-private (calculate-verification-expiry (verification-type uint))
  (+ block-height
    (if (is-eq verification-type VERIFICATION_BASIC)
      u1440  ;; 1 day
      (if (is-eq verification-type VERIFICATION_DETAILED)
        u10080  ;; 7 days
        u43200  ;; 30 days for audit
      )
    )
  )
)

(define-private (add-verification-to-credential (credential-id uint) (verification-id uint))
  (let
    (
      (current-list (default-to (list) (get verification-list (map-get? credential-verifications { credential-id: credential-id }))))
    )
    (if (< (len current-list) u100)
      (match (as-max-len? (append current-list verification-id) u100)
        new-list
        (begin
          (map-set credential-verifications
            { credential-id: credential-id }
            { verification-list: new-list }
          )
          true
        )
        false
      )
      false
    )
  )
)

(define-private (add-verification-to-requester (requester principal) (verification-id uint))
  (let
    (
      (current-list (default-to (list) (get verification-list (map-get? requester-verifications { requester: requester }))))
    )
    (if (< (len current-list) u200)
      (match (as-max-len? (append current-list verification-id) u200)
        new-list
        (begin
          (map-set requester-verifications
            { requester: requester }
            { verification-list: new-list }
          )
          true
        )
        false
      )
      false
    )
  )
)

(define-private (verify-credential-exists (credential-id uint))
  ;; In a real implementation, this would call the registry contract
  ;; For this example, we'll assume it exists if credential-id > 0
  (> credential-id u0)
)

(define-private (get-credential-status (credential-id uint))
  ;; In a real implementation, this would call the registry contract
  ;; For this example, we'll return active status
  u1 ;; STATUS_ACTIVE equivalent
)

(define-private (validate-credential-hash (credential-id uint) (provided-hash (buff 32)))
  ;; In a real implementation, this would verify against the registry
  ;; For this example, we'll return true for non-empty hashes
  (> (len provided-hash) u0)
)

;; Admin functions
(define-public (authorize-verifier (verifier principal) (organization (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
    (map-set authorized-verifiers
      { verifier: verifier }
      {
        organization: organization,
        authorization-date: block-height,
        active: true,
        verification-count: u0,
        success-rate: u100
      }
    )
    (ok true)
  )
)

(define-public (revoke-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
    (match (map-get? authorized-verifiers { verifier: verifier })
      verifier-data
      (begin
        (map-set authorized-verifiers
          { verifier: verifier }
          (merge verifier-data { active: false })
        )
        (ok true)
      )
      ERR_INVALID_VERIFIER
    )
  )
)

(define-public (update-verification-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
    (var-set verification-fee new-fee)
    (ok true)
  )
)

;; Public verification functions
(define-public (request-verification (credential-id uint) (verification-type uint))
  (let
    (
      (verification-id (get-next-verification-id))
      (expiry (calculate-verification-expiry verification-type))
    )
    (asserts! (is-valid-verification-type verification-type) ERR_INVALID_REQUEST)
    (asserts! (verify-credential-exists credential-id) ERR_CREDENTIAL_NOT_FOUND)
    
    ;; Create verification record
    (map-set verification-records
      { verification-id: verification-id }
      {
        requester: tx-sender,
        credential-id: credential-id,
        verification-type: verification-type,
        request-timestamp: block-height,
        completion-timestamp: none,
        status: VERIFICATION_PENDING,
        result: none,
        notes: none,
        expiry-timestamp: expiry
      }
    )
    
    ;; Update tracking maps
    (add-verification-to-credential credential-id verification-id)
    (add-verification-to-requester tx-sender verification-id)
    
    (ok verification-id)
  )
)

(define-public (complete-verification
    (verification-id uint)
    (result bool)
    (notes (optional (string-ascii 500)))
  )
  (match (map-get? verification-records { verification-id: verification-id })
    verification-data
    (begin
      (asserts! (is-authorized-verifier tx-sender) ERR_NOT_AUTHORIZED)
      (asserts! (is-eq (get status verification-data) VERIFICATION_PENDING) ERR_INVALID_STATUS)
      (asserts! (< block-height (get expiry-timestamp verification-data)) ERR_VERIFICATION_EXPIRED)
      
      ;; Update verification record
      (map-set verification-records
        { verification-id: verification-id }
        (merge verification-data {
          completion-timestamp: (some block-height),
          status: (if result VERIFICATION_APPROVED VERIFICATION_REJECTED),
          result: (some result),
          notes: notes
        })
      )
      
      ;; Update verifier statistics
      (update-verifier-stats tx-sender result)
      
      (ok result)
    )
    ERR_INVALID_REQUEST
  )
)

(define-public (batch-verify (credential-ids (list 50 uint)) (verification-type uint))
  (let
    (
      (batch-id (var-get batch-counter))
      (total-count (len credential-ids))
    )
    (asserts! (is-valid-verification-type verification-type) ERR_INVALID_REQUEST)
    (asserts! (> total-count u0) ERR_INVALID_REQUEST)
    
    ;; Create batch record
    (map-set batch-verifications
      { batch-id: batch-id }
      {
        requester: tx-sender,
        credential-ids: credential-ids,
        verification-type: verification-type,
        status: VERIFICATION_PENDING,
        completed-count: u0,
        total-count: total-count,
        request-timestamp: block-height
      }
    )
    
    (var-set batch-counter (+ batch-id u1))
    
    ;; Process individual verifications (simplified)
    (ok batch-id)
  )
)

(define-public (audit-verification (verification-id uint) (audit-notes (string-ascii 500)))
  (let
    (
      (audit-id (get-next-audit-id))
    )
    (match (map-get? verification-records { verification-id: verification-id })
      verification-data
      (begin
        (asserts! (is-authorized-verifier tx-sender) ERR_NOT_AUTHORIZED)
        
        ;; Create audit record
        (map-set audit-trail
          { audit-id: audit-id }
          {
            verification-id: verification-id,
            auditor: tx-sender,
            audit-timestamp: block-height,
            audit-result: (default-to false (get result verification-data)),
            audit-notes: audit-notes
          }
        )
        
        (ok audit-id)
      )
      ERR_INVALID_REQUEST
    )
  )
)

;; Read-only functions
(define-read-only (get-verification (verification-id uint))
  (map-get? verification-records { verification-id: verification-id })
)

(define-read-only (get-credential-verifications (credential-id uint))
  (default-to (list) (get verification-list (map-get? credential-verifications { credential-id: credential-id })))
)

(define-read-only (get-requester-verifications (requester principal))
  (default-to (list) (get verification-list (map-get? requester-verifications { requester: requester })))
)

(define-read-only (is-authorized-verifier (verifier principal))
  (match (map-get? authorized-verifiers { verifier: verifier })
    verifier-data
    (get active verifier-data)
    false
  )
)

(define-read-only (get-verifier-info (verifier principal))
  (map-get? authorized-verifiers { verifier: verifier })
)

(define-read-only (get-batch-verification (batch-id uint))
  (map-get? batch-verifications { batch-id: batch-id })
)

(define-read-only (get-audit-record (audit-id uint))
  (map-get? audit-trail { audit-id: audit-id })
)

(define-read-only (get-verification-stats)
  {
    total-verifications: (var-get verification-counter),
    total-audits: (var-get audit-counter),
    total-batches: (var-get batch-counter),
    verification-fee: (var-get verification-fee)
  }
)

(define-read-only (is-verification-valid (verification-id uint))
  (match (map-get? verification-records { verification-id: verification-id })
    verification-data
    (and
      (is-eq (get status verification-data) VERIFICATION_APPROVED)
      (< block-height (get expiry-timestamp verification-data))
    )
    false
  )
)

;; Private helper functions continued
(define-private (update-verifier-stats (verifier principal) (success bool))
  (match (map-get? authorized-verifiers { verifier: verifier })
    verifier-data
    (let
      (
        (current-count (get verification-count verifier-data))
        (current-rate (get success-rate verifier-data))
        (new-count (+ current-count u1))
        (new-rate (if success
                    (/ (+ (* current-rate current-count) u100) new-count)
                    (/ (* current-rate current-count) new-count)
                  ))
      )
      (map-set authorized-verifiers
        { verifier: verifier }
        (merge verifier-data {
          verification-count: new-count,
          success-rate: new-rate
        })
      )
    )
    false
  )
)

