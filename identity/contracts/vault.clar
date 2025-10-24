;; Identity Vault - KYC Verification Contract
;; Decentralized identity verification with privacy-preserving credential management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-verified (err u103))
(define-constant err-expired (err u104))
(define-constant err-not-verifier (err u105))
(define-constant err-invalid-level (err u106))

;; Data Variables
(define-data-var verification-counter uint u0)
(define-data-var min-verifier-stake uint u50000000) ;; 50 STX
(define-data-var verification-validity uint u52560) ;; ~1 year in blocks

;; Data Maps
(define-map identities
    principal
    {
        verification-level: uint,
        verified-at: uint,
        expires-at: uint,
        verifier: principal,
        is-active: bool,
        credential-hash: (buff 32)
    }
)

(define-map verifiers
    principal
    {
        is-approved: bool,
        verification-count: uint,
        stake-amount: uint,
        reputation-score: uint,
        approved-at: uint,
        specialization: (string-ascii 64)
    }
)

(define-map verification-records
    uint
    {
        subject: principal,
        verifier: principal,
        level: uint,
        verified-at: uint,
        document-hash: (buff 32),
        notes: (optional (string-utf8 256))
    }
)

(define-map credential-attributes
    {subject: principal, attribute: (string-ascii 32)}
    {
        value-hash: (buff 32),
        verified: bool,
        verified-at: uint
    }
)

(define-map revocation-list
    principal
    {
        revoked-at: uint,
        reason: (string-utf8 256),
        revoked-by: principal
    }
)

(define-map verifier-clients
    principal
    (list 500 principal)
)

;; Read-Only Functions
(define-read-only (get-identity (user principal))
    (map-get? identities user)
)

(define-read-only (get-verifier (verifier principal))
    (map-get? verifiers verifier)
)

(define-read-only (get-verification-record (record-id uint))
    (map-get? verification-records record-id)
)

(define-read-only (get-credential-attribute (subject principal) (attribute (string-ascii 32)))
    (map-get? credential-attributes {subject: subject, attribute: attribute})
)

(define-read-only (is-revoked (user principal))
    (is-some (map-get? revocation-list user))
)

(define-read-only (get-verifier-clients (verifier principal))
    (default-to (list) (map-get? verifier-clients verifier))
)

(define-read-only (is-verified (user principal))
    (match (get-identity user)
        identity (ok (and 
            (get is-active identity)
            (> (get expires-at identity) stacks-block-height)
            (not (is-revoked user))
        ))
        (ok false)
    )
)

(define-read-only (get-verification-level (user principal))
    (match (get-identity user)
        identity (if (unwrap-panic (is-verified user))
            (ok (get verification-level identity))
            (ok u0)
        )
        (ok u0)
    )
)

;; Private Functions
(define-private (add-to-verifier-clients (verifier principal) (client principal))
    (let ((current-list (default-to (list) (map-get? verifier-clients verifier))))
        (if (is-none (index-of current-list client))
            (map-set verifier-clients verifier 
                (unwrap-panic (as-max-len? (append current-list client) u500))
            )
            true
        )
    )
)

;; Public Functions
(define-public (register-verifier (specialization (string-ascii 64)))
    (begin
        (asserts! (is-none (get-verifier tx-sender)) err-already-verified)
        
        (map-set verifiers tx-sender {
            is-approved: false,
            verification-count: u0,
            stake-amount: u0,
            reputation-score: u100,
            approved-at: u0,
            specialization: specialization
        })
        
        (ok true)
    )
)

(define-public (approve-verifier (verifier principal))
    (let ((verifier-data (unwrap! (get-verifier verifier) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set verifiers verifier
            (merge verifier-data {
                is-approved: true,
                approved-at: stacks-block-height
            })
        )
        
        (ok true)
    )
)

(define-public (stake-as-verifier (amount uint))
    (let ((verifier-data (unwrap! (get-verifier tx-sender) err-not-found)))
        (asserts! (get is-approved verifier-data) err-not-verifier)
        
        (map-set verifiers tx-sender
            (merge verifier-data {
                stake-amount: (+ (get stake-amount verifier-data) amount)
            })
        )
        
        (ok true)
    )
)

(define-public (verify-identity 
    (subject principal) 
    (level uint) 
    (credential-hash (buff 32))
    (document-hash (buff 32))
    (notes (optional (string-utf8 256)))
)
    (let (
        (verifier-data (unwrap! (get-verifier tx-sender) err-not-found))
        (record-id (+ (var-get verification-counter) u1))
        (expiry (+ stacks-block-height (var-get verification-validity)))
    )
        (asserts! (get is-approved verifier-data) err-not-verifier)
        (asserts! (>= (get stake-amount verifier-data) (var-get min-verifier-stake)) err-unauthorized)
        (asserts! (and (>= level u1) (<= level u5)) err-invalid-level)
        
        (map-set identities subject {
            verification-level: level,
            verified-at: stacks-block-height,
            expires-at: expiry,
            verifier: tx-sender,
            is-active: true,
            credential-hash: credential-hash
        })
        
        (map-set verification-records record-id {
            subject: subject,
            verifier: tx-sender,
            level: level,
            verified-at: stacks-block-height,
            document-hash: document-hash,
            notes: notes
        })
        
        (map-set verifiers tx-sender
            (merge verifier-data {
                verification-count: (+ (get verification-count verifier-data) u1),
                reputation-score: (+ (get reputation-score verifier-data) u10)
            })
        )
        
        (add-to-verifier-clients tx-sender subject)
        (var-set verification-counter record-id)
        
        (ok record-id)
    )
)

(define-public (add-credential-attribute 
    (subject principal)
    (attribute (string-ascii 32)) 
    (value-hash (buff 32))
)
    (let ((verifier-data (unwrap! (get-verifier tx-sender) err-not-found)))
        (asserts! (get is-approved verifier-data) err-not-verifier)
        
        (map-set credential-attributes {subject: subject, attribute: attribute} {
            value-hash: value-hash,
            verified: true,
            verified-at: stacks-block-height
        })
        
        (ok true)
    )
)

(define-public (renew-verification (subject principal))
    (let (
        (identity (unwrap! (get-identity subject) err-not-found))
        (verifier-data (unwrap! (get-verifier tx-sender) err-not-found))
    )
        (asserts! (get is-approved verifier-data) err-not-verifier)
        (asserts! (or 
            (is-eq tx-sender (get verifier identity))
            (is-eq tx-sender subject)
        ) err-unauthorized)
        
        (map-set identities subject
            (merge identity {
                verified-at: stacks-block-height,
                expires-at: (+ stacks-block-height (var-get verification-validity))
            })
        )
        
        (ok true)
    )
)

(define-public (revoke-verification (subject principal) (reason (string-utf8 256)))
    (let (
        (identity (unwrap! (get-identity subject) err-not-found))
        (verifier-data (unwrap! (get-verifier tx-sender) err-not-found))
    )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get verifier identity))
        ) err-unauthorized)
        
        (map-set identities subject
            (merge identity {is-active: false})
        )
        
        (map-set revocation-list subject {
            revoked-at: stacks-block-height,
            reason: reason,
            revoked-by: tx-sender
        })
        
        (ok true)
    )
)

(define-public (self-revoke)
    (let ((identity (unwrap! (get-identity tx-sender) err-not-found)))
        (map-set identities tx-sender
            (merge identity {is-active: false})
        )
        
        (map-set revocation-list tx-sender {
            revoked-at: stacks-block-height,
            reason: u"Self-revoked by user",
            revoked-by: tx-sender
        })
        
        (ok true)
    )
)

(define-public (update-verification-validity (new-validity uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set verification-validity new-validity)
        (ok true)
    )
)

(define-public (update-min-verifier-stake (new-stake uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-verifier-stake new-stake)
        (ok true)
    )
)

(define-public (slash-verifier (verifier principal) (amount uint))
    (let ((verifier-data (unwrap! (get-verifier verifier) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (get stake-amount verifier-data)) err-unauthorized)
        
        (map-set verifiers verifier
            (merge verifier-data {
                stake-amount: (- (get stake-amount verifier-data) amount),
                reputation-score: (if (> (get reputation-score verifier-data) u20)
                    (- (get reputation-score verifier-data) u20)
                    u0
                )
            })
        )
        
        (ok true)
    )
)