;; Infinite-Curator-Portal

;; Primary System State Trackers 

(define-data-var compendium-sequence uint u0)
(define-data-var heritage-index-sequence uint u0)


;; Protocol Constants and Exception Framework

(define-constant PROTOCOL-OVERSEER tx-sender)
(define-constant EXCEPTION-HERITAGE-MISSING (err u301))
(define-constant EXCEPTION-DUPLICATE-HERITAGE (err u302))
(define-constant EXCEPTION-INVALID-IDENTIFIER (err u303))
(define-constant EXCEPTION-PARAMETER-OVERFLOW (err u304))
(define-constant EXCEPTION-AUTHENTICATION-FAILURE (err u305))
(define-constant EXCEPTION-FORBIDDEN-OPERATION (err u306))
(define-constant EXCEPTION-ELEVATED-ACCESS-REQUIRED (err u307))
(define-constant EXCEPTION-RESTRICTED-OPERATION (err u308))


;; Foundation Data Architecture Definitions


;; Digital heritage central repository
(define-map heritage-vault
    {heritage-key: uint}
    {
        designation: (string-ascii 64),
        originator: (string-ascii 32),
        guardian: principal,
        temporal-span: uint,
        birth-height: uint,
        category-type: (string-ascii 32),
        descriptor-array: (list 8 (string-ascii 24))
    }
)

;; Access authorization matrix
(define-map authorization-matrix
    {heritage-key: uint, authorized-entity: principal}
    {access-granted: bool}
)

;; Curated collection central registry
(define-map compendium-vault
    {compendium-key: uint}
    {
        designation: (string-ascii 64),
        synopsis: (string-ascii 256),
        orchestrator: principal,
        conceptual-framework: (string-ascii 32),
        inception-height: uint,
        modification-height: uint,
        heritage-total: uint,
        collaborative-mode: bool
    }
)

;; Collection collaboration network
(define-map compendium-collaborators
    {compendium-key: uint, collaborator: principal}
    {
        engagement-status: bool,
        entry-height: uint,
        orchestrator-privilege: bool
    }
)

;; Heritage-compendium relationship matrix
(define-map compendium-heritage-links
    {compendium-key: uint, heritage-key: uint}
    {
        contributing-entity: principal,
        integration-height: uint
    }
)

;; Individual portfolio management system
(define-map portfolio-registry
    {portfolio-owner: principal, portfolio-sequence: uint}
    {
        portfolio-title: (string-ascii 64),
        portfolio-summary: (string-ascii 128),
        establishment-height: uint,
        revision-height: uint,
        heritage-quantity: uint,
        visibility-scope: bool
    }
)

;; Portfolio-heritage association mapping
(define-map portfolio-heritage-bonds
    {portfolio-owner: principal, portfolio-sequence: uint, heritage-key: uint}
    {
        inclusion-height: uint,
        arrangement-index: uint
    }
)

;; Portfolio sequence tracking mechanism
(define-map portfolio-sequence-tracker
    {portfolio-owner: principal}
    {upcoming-portfolio-sequence: uint}
)

;; Authorization transaction ledger
(define-map authorization-chronicle
    {heritage-key: uint, authority-grantor: principal, beneficiary: principal}
    {
        authorization-height: uint,
        termination-height: uint,
        current-validity: bool
    }
)

;; Heritage evaluation framework
(define-map heritage-evaluations
    {heritage-key: uint, evaluator: principal}
    {
        assessment-value: uint,
        commentary: (optional (string-ascii 256)),
        modification-height: uint,
        initial-assessment-height: uint
    }
)

;; Evaluation analytics aggregation
(define-map evaluation-analytics
    {heritage-key: uint}
    {
        total-evaluations: uint,
        recent-evaluation-height: uint
    }
)


;; Internal Validation and Support Functions

;; Confirms heritage existence in vault
(define-private (heritage-record-exists (heritage-identifier uint))
    (is-some (map-get? heritage-vault {heritage-key: heritage-identifier}))
)

;; Extracts temporal span from heritage record
(define-private (extract-heritage-duration (heritage-identifier uint))
    (default-to u0 
        (get temporal-span 
            (map-get? heritage-vault {heritage-key: heritage-identifier})
        )
    )
)

;; Validates individual descriptor format
(define-private (validate-descriptor-format (descriptor (string-ascii 24)))
    (and 
        (> (len descriptor) u0)
        (< (len descriptor) u25)
    )
)

;; Validates descriptor collection integrity
(define-private (validate-descriptor-collection (descriptor-set (list 8 (string-ascii 24))))
    (and
        (> (len descriptor-set) u0)
        (<= (len descriptor-set) u8)
        (is-eq (len (filter validate-descriptor-format descriptor-set)) (len descriptor-set))
    )
)

;; Authenticates guardian ownership rights
(define-private (authenticate-guardian-authority (heritage-identifier uint) (claimed-guardian principal))
    (match (map-get? heritage-vault {heritage-key: heritage-identifier})
        heritage-record (is-eq (get guardian heritage-record) claimed-guardian)
        false
    )
)

;; Retrieves next available portfolio sequence
(define-private (retrieve-next-portfolio-sequence (portfolio-owner principal))
    (get upcoming-portfolio-sequence (default-to {upcoming-portfolio-sequence: u0} 
        (map-get? portfolio-sequence-tracker {portfolio-owner: portfolio-owner})))
)


;; Core Public Interface Functions


;; Heritage assessment submission mechanism
(define-public (submit-heritage-evaluation 
        (heritage-identifier uint)
        (assessment-score uint)
        (evaluation-notes (optional (string-ascii 256)))
    )
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING))
         (authorization-record (default-to {access-granted: false} (map-get? authorization-matrix {heritage-key: heritage-identifier, authorized-entity: tx-sender})))
         (previous-evaluation (map-get? heritage-evaluations {heritage-key: heritage-identifier, evaluator: tx-sender})))

        ;; Core validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (or 
                    (is-eq (get guardian heritage-record) tx-sender)
                    (get access-granted authorization-record)
                  ) 
                EXCEPTION-FORBIDDEN-OPERATION)
        (asserts! (and (>= assessment-score u1) (<= assessment-score u5)) EXCEPTION-INVALID-IDENTIFIER)

        ;; Commentary validation when provided
        (if (is-some evaluation-notes)
            (asserts! (and 
                        (> (len (default-to "" evaluation-notes)) u0) 
                        (< (len (default-to "" evaluation-notes)) u257)
                      ) 
                    EXCEPTION-INVALID-IDENTIFIER)
            true
        )

        ;; Evaluation record management
        (if (is-some previous-evaluation)
            ;; Modify existing evaluation
            (map-set heritage-evaluations
                {heritage-key: heritage-identifier, evaluator: tx-sender}
                {
                    assessment-value: assessment-score,
                    commentary: evaluation-notes,
                    modification-height: block-height,
                    initial-assessment-height: (get initial-assessment-height (unwrap! previous-evaluation EXCEPTION-HERITAGE-MISSING))
                }
            )
            ;; Establish new evaluation
            (map-insert heritage-evaluations
                {heritage-key: heritage-identifier, evaluator: tx-sender}
                {
                    assessment-value: assessment-score,
                    commentary: evaluation-notes,
                    modification-height: block-height,
                    initial-assessment-height: block-height
                }
            )
        )

        ;; Analytics record maintenance
        (match (map-get? evaluation-analytics {heritage-key: heritage-identifier})
            current-analytics (map-set evaluation-analytics
                {heritage-key: heritage-identifier}
                (merge current-analytics {
                    total-evaluations: (if (is-some previous-evaluation) 
                                      (get total-evaluations current-analytics) 
                                      (+ (get total-evaluations current-analytics) u1)),
                    recent-evaluation-height: block-height
                })
            )
            (map-insert evaluation-analytics
                {heritage-key: heritage-identifier}
                {
                    total-evaluations: u1,
                    recent-evaluation-height: block-height
                }
            )
        )

        (ok true)
    )
)

;; Heritage registration protocol
(define-public (establish-heritage-record 
        (designation (string-ascii 64))
        (originator (string-ascii 32))
        (temporal-span uint)
        (category-type (string-ascii 32))
        (descriptor-array (list 8 (string-ascii 24)))
    )
    (let
        ((new-heritage-identifier (+ (var-get heritage-index-sequence) u1)))

        ;; Comprehensive input validation
        (asserts! (and (> (len designation) u0) (< (len designation) u65)) EXCEPTION-INVALID-IDENTIFIER)
        (asserts! (and (> (len originator) u0) (< (len originator) u33)) EXCEPTION-INVALID-IDENTIFIER)
        (asserts! (and (> temporal-span u0) (< temporal-span u10000)) EXCEPTION-PARAMETER-OVERFLOW)
        (asserts! (and (> (len category-type) u0) (< (len category-type) u33)) EXCEPTION-INVALID-IDENTIFIER)
        (asserts! (validate-descriptor-collection descriptor-array) EXCEPTION-INVALID-IDENTIFIER)

        ;; Heritage vault registration
        (map-insert heritage-vault
            {heritage-key: new-heritage-identifier}
            {
                designation: designation,
                originator: originator,
                guardian: tx-sender,
                temporal-span: temporal-span,
                birth-height: block-height,
                category-type: category-type,
                descriptor-array: descriptor-array
            }
        )

        ;; Initial authorization establishment
        (map-insert authorization-matrix
            {heritage-key: new-heritage-identifier, authorized-entity: tx-sender}
            {access-granted: true}
        )

        ;; Sequence counter advancement
        (var-set heritage-index-sequence new-heritage-identifier)
        (ok new-heritage-identifier)
    )
)

;; Heritage decommissioning protocol
(define-public (decommission-heritage-record (heritage-identifier uint))
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING)))

        ;; Authority validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (is-eq (get guardian heritage-record) tx-sender) EXCEPTION-AUTHENTICATION-FAILURE)

        ;; Record elimination process
        (map-delete heritage-vault {heritage-key: heritage-identifier})
        (map-delete authorization-matrix {heritage-key: heritage-identifier, authorized-entity: tx-sender})
        (ok true)
    )
)

;; Guardian authority transfer mechanism
(define-public (transfer-guardian-authority (heritage-identifier uint) (successor-guardian principal))
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING)))

        ;; Authorization validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (is-eq (get guardian heritage-record) tx-sender) EXCEPTION-AUTHENTICATION-FAILURE)

        ;; Guardian record modification
        (map-set heritage-vault
            {heritage-key: heritage-identifier}
            (merge heritage-record {guardian: successor-guardian})
        )
        (ok true)
    )
)

;; Heritage metadata modification protocol
(define-public (modify-heritage-metadata 
        (heritage-identifier uint) 
        (updated-designation (string-ascii 64)) 
        (updated-temporal-span uint) 
        (updated-category-type (string-ascii 32)) 
        (updated-descriptor-array (list 8 (string-ascii 24)))
    )
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING)))

        ;; Authority and validation checks
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (is-eq (get guardian heritage-record) tx-sender) EXCEPTION-AUTHENTICATION-FAILURE)
        (asserts! (and (> (len updated-designation) u0) (< (len updated-designation) u65)) EXCEPTION-INVALID-IDENTIFIER)
        (asserts! (and (> updated-temporal-span u0) (< updated-temporal-span u10000)) EXCEPTION-PARAMETER-OVERFLOW)
        (asserts! (and (> (len updated-category-type) u0) (< (len updated-category-type) u33)) EXCEPTION-INVALID-IDENTIFIER)
        (asserts! (validate-descriptor-collection updated-descriptor-array) EXCEPTION-INVALID-IDENTIFIER)

        ;; Metadata update execution
        (map-set heritage-vault
            {heritage-key: heritage-identifier}
            (merge heritage-record {
                designation: updated-designation,
                temporal-span: updated-temporal-span,
                category-type: updated-category-type,
                descriptor-array: updated-descriptor-array
            })
        )
        (ok true)
    )
)

;; Portfolio heritage integration protocol
(define-public (integrate-heritage-into-portfolio 
        (portfolio-sequence uint)
        (heritage-identifier uint)
    )
    (let
        ((portfolio-record (unwrap! (map-get? portfolio-registry {portfolio-owner: tx-sender, portfolio-sequence: portfolio-sequence}) EXCEPTION-HERITAGE-MISSING))
         (heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING))
         (authorization-record (default-to {access-granted: false} (map-get? authorization-matrix {heritage-key: heritage-identifier, authorized-entity: tx-sender}))))

        ;; Comprehensive validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (or 
                    (is-eq (get guardian heritage-record) tx-sender)
                    (get access-granted authorization-record)
                  ) 
                EXCEPTION-FORBIDDEN-OPERATION)

        ;; Duplicate prevention mechanism
        (asserts! (is-none (map-get? portfolio-heritage-bonds {portfolio-owner: tx-sender, portfolio-sequence: portfolio-sequence, heritage-key: heritage-identifier})) 
                 EXCEPTION-DUPLICATE-HERITAGE)

        (ok true)
    )
)

;; Access authorization granting protocol
(define-public (grant-heritage-authorization 
        (heritage-identifier uint)
        (authorization-recipient principal)
    )
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING)))

        ;; Authority validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (is-eq (get guardian heritage-record) tx-sender) EXCEPTION-AUTHENTICATION-FAILURE)
        (asserts! (not (is-eq tx-sender authorization-recipient)) EXCEPTION-INVALID-IDENTIFIER)

        ;; Duplicate authorization prevention
        (asserts! (is-none (map-get? authorization-matrix {heritage-key: heritage-identifier, authorized-entity: authorization-recipient})) 
                 EXCEPTION-DUPLICATE-HERITAGE)

        ;; Authorization record establishment
        (map-insert authorization-matrix
            {heritage-key: heritage-identifier, authorized-entity: authorization-recipient}
            {access-granted: true}
        )

        ;; Transaction history documentation
        (map-insert authorization-chronicle
            {heritage-key: heritage-identifier, authority-grantor: tx-sender, beneficiary: authorization-recipient}
            {
                authorization-height: block-height,
                termination-height: u0,
                current-validity: true
            }
        )

        (ok true)
    )
)

;; Access authorization revocation protocol
(define-public (revoke-heritage-authorization 
        (heritage-identifier uint)
        (authorization-target principal)
    )
    (let
        ((heritage-record (unwrap! (map-get? heritage-vault {heritage-key: heritage-identifier}) EXCEPTION-HERITAGE-MISSING))
         (authorization-history (unwrap! (map-get? authorization-chronicle {heritage-key: heritage-identifier, authority-grantor: tx-sender, beneficiary: authorization-target}) EXCEPTION-HERITAGE-MISSING)))

        ;; Authority validation sequence
        (asserts! (heritage-record-exists heritage-identifier) EXCEPTION-HERITAGE-MISSING)
        (asserts! (is-eq (get guardian heritage-record) tx-sender) EXCEPTION-AUTHENTICATION-FAILURE)
        (asserts! (get current-validity authorization-history) EXCEPTION-FORBIDDEN-OPERATION)

        (ok true)
    )
)

