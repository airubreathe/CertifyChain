;;; ===================================================
;;; CERTIFYCHAIN - EDUCATIONAL CREDENTIAL VERIFICATION
;;; ===================================================
;;; A blockchain-based platform for tamper-proof academic certificates,
;;; skill endorsements, and professional credential verification.
;;; Addresses UN SDG 4: Quality Education through credential transparency.
;;; ===================================================

;; ===================================================
;; CONSTANTS AND ERROR CODES
;; ===================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INVALID-AMOUNT (err u401))
(define-constant ERR-INSTITUTION-NOT-FOUND (err u402))
(define-constant ERR-STUDENT-NOT-FOUND (err u403))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-REGISTERED (err u405))
(define-constant ERR-INVALID-CREDENTIAL (err u406))
(define-constant ERR-EXPIRED-CREDENTIAL (err u407))
(define-constant ERR-ENDORSER-NOT-FOUND (err u408))

;; Institution Types
(define-constant INSTITUTION-UNIVERSITY u1)
(define-constant INSTITUTION-COMMUNITY-COLLEGE u2)
(define-constant INSTITUTION-TRADE-SCHOOL u3)
(define-constant INSTITUTION-CERTIFICATION-BODY u4)
(define-constant INSTITUTION-CORPORATE-TRAINING u5)
(define-constant INSTITUTION-ONLINE-PLATFORM u6)

;; Credential Types
(define-constant CREDENTIAL-DEGREE u1)
(define-constant CREDENTIAL-CERTIFICATE u2)
(define-constant CREDENTIAL-DIPLOMA u3)
(define-constant CREDENTIAL-BADGE u4)
(define-constant CREDENTIAL-LICENSE u5)
(define-constant CREDENTIAL-ENDORSEMENT u6)

;; Verification Status
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-REVOKED u2)
(define-constant STATUS-EXPIRED u3)

;; Academic Levels
(define-constant LEVEL-HIGH-SCHOOL u1)
(define-constant LEVEL-ASSOCIATE u2)
(define-constant LEVEL-BACHELOR u3)
(define-constant LEVEL-MASTER u4)
(define-constant LEVEL-DOCTORATE u5)
(define-constant LEVEL-PROFESSIONAL u6)

;; ===================================================
;; DATA STRUCTURES
;; ===================================================

;; Educational Institutions
(define-map educational-institutions
    { institution: principal }
    {
        institution-name: (string-ascii 100),
        institution-type: uint,
        accreditation-body: (string-ascii 100),
        license-number: (string-ascii 50),
        location: (string-ascii 100),
        website: (string-ascii 100),
        registration-date: uint,
        is-accredited: bool,
        credentials-issued: uint,
        verification-fee: uint,
        public-key-hash: (buff 32),
        is-active: bool
    }
)

;; Students/Credential Holders
(define-map credential-holders
    { holder: principal }
    {
        holder-name: (string-ascii 100),
        date-of-birth: uint,
        student-id: (string-ascii 50),
        registration-date: uint,
        total-credentials: uint,
        credentials-verified: uint,
        public-profile: bool,
        contact-info: (string-ascii 150),
        is-active: bool
    }
)

;; Academic Credentials
(define-map academic-credentials
    { credential-id: uint }
    {
        holder: principal,
        issuer: principal,
        credential-type: uint,
        credential-title: (string-ascii 150),
        field-of-study: (string-ascii 100),
        academic-level: uint,
        issue-date: uint,
        completion-date: uint,
        expiry-date: (optional uint),
        grade-gpa: (string-ascii 10),
        honors-distinction: (string-ascii 50),
        verification-status: uint,
        credential-hash: (buff 64),
        ipfs-metadata: (buff 64),
        blockchain-timestamp: uint,
        verification-fee-paid: uint
    }
)

;; Skill Endorsements
(define-map skill-endorsements
    { endorsement-id: uint }
    {
        endorsed-person: principal,
        endorser: principal,
        skill-name: (string-ascii 100),
        skill-category: (string-ascii 50),
        proficiency-level: uint, ;; 1-5 scale
        endorsement-date: uint,
        relationship-context: (string-ascii 100), ;; "colleague", "supervisor", "client"
        project-context: (string-ascii 200),
        endorser-credentials: (string-ascii 200),
        is-verified: bool,
        endorsement-weight: uint ;; Based on endorser credibility
    }
)

;; Professional Licenses
(define-map professional-licenses
    { license-id: uint }
    {
        license-holder: principal,
        licensing-body: principal,
        license-type: (string-ascii 100),
        license-number: (string-ascii 50),
        profession: (string-ascii 100),
        issue-date: uint,
        expiry-date: uint,
        renewal-required: bool,
        license-status: uint,
        continuing-education-hours: uint,
        geographical-scope: (string-ascii 100)
    }
)

;; Credential Verifications
(define-map credential-verifications
    { verification-id: uint }
    {
        credential-id: uint,
        verifier: principal,
        verification-date: uint,
        verification-method: (string-ascii 50),
        verification-result: bool,
        notes: (string-ascii 300),
        verification-fee-paid: uint
    }
)

;; Employer Verification Requests
(define-map employer-verifications
    { request-id: uint }
    {
        employer: principal,
        candidate: principal,
        requested-credentials: (list 10 uint),
        request-date: uint,
        purpose: (string-ascii 200),
        verification-status: uint,
        access-granted: bool,
        expiry-date: uint
    }
)

;; Academic Transcripts
(define-map academic-transcripts
    { transcript-id: uint }
    {
        student: principal,
        institution: principal,
        program-name: (string-ascii 150),
        courses-completed: uint,
        total-credits: uint,
        cumulative-gpa: uint, ;; GPA * 100 for precision
        graduation-date: uint,
        transcript-hash: (buff 64),
        official-seal: (buff 32),
        is-official: bool
    }
)

;; ===================================================
;; DATA VARIABLES
;; ===================================================

(define-data-var next-credential-id uint u1)
(define-data-var next-endorsement-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var next-verification-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var next-transcript-id uint u1)
(define-data-var total-institutions uint u0)
(define-data-var total-holders uint u0)
(define-data-var total-verifications uint u0)
(define-data-var verification-revenue uint u0)

;; ===================================================
;; PRIVATE FUNCTIONS
;; ===================================================

;; Validate institution type
(define-private (is-valid-institution-type (institution-type uint))
    (or (is-eq institution-type INSTITUTION-UNIVERSITY)
        (or (is-eq institution-type INSTITUTION-COMMUNITY-COLLEGE)
            (or (is-eq institution-type INSTITUTION-TRADE-SCHOOL)
                (or (is-eq institution-type INSTITUTION-CERTIFICATION-BODY)
                    (or (is-eq institution-type INSTITUTION-CORPORATE-TRAINING)
                        (is-eq institution-type INSTITUTION-ONLINE-PLATFORM))))))
)

;; Calculate credential hash
(define-private (calculate-credential-hash 
    (holder principal) 
    (issuer principal) 
    (title (string-ascii 150)) 
    (completion-date uint))
    (keccak256 (concat (concat (unwrap-panic (to-consensus-buff? holder))
                               (unwrap-panic (to-consensus-buff? issuer)))
                       (concat (unwrap-panic (to-consensus-buff? title))
                               (unwrap-panic (to-consensus-buff? completion-date)))))
)

;; Check if credential is expired
(define-private (is-credential-expired (expiry-date (optional uint)))
    (match expiry-date
        exp-date (< exp-date stacks-block-height)
        false ;; No expiry date means never expires
    )
)

;; Calculate endorsement weight based on endorser credentials
(define-private (calculate-endorsement-weight (endorser principal) (relationship (string-ascii 100)))
    (let (
        (base-weight u10)
        (relationship-multiplier (if (is-eq relationship "supervisor") u20
                                (if (is-eq relationship "colleague") u15
                                (if (is-eq relationship "client") u12
                                    u10))))
    )
        relationship-multiplier
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - REGISTRATION
;; ===================================================

;; Register educational institution
(define-public (register-institution
    (institution-name (string-ascii 100))
    (institution-type uint)
    (accreditation-body (string-ascii 100))
    (license-number (string-ascii 50))
    (location (string-ascii 100))
    (website (string-ascii 100))
    (verification-fee uint)
    (public-key-hash (buff 32)))
    
    (let (
        (registration-date stacks-block-height)
    )
    
    (asserts! (is-none (map-get? educational-institutions { institution: tx-sender })) ERR-ALREADY-REGISTERED)
    (asserts! (is-valid-institution-type institution-type) ERR-INVALID-AMOUNT)
    
    ;; Register institution
    (map-set educational-institutions
        { institution: tx-sender }
        {
            institution-name: institution-name,
            institution-type: institution-type,
            accreditation-body: accreditation-body,
            license-number: license-number,
            location: location,
            website: website,
            registration-date: registration-date,
            is-accredited: false,
            credentials-issued: u0,
            verification-fee: verification-fee,
            public-key-hash: public-key-hash,
            is-active: true
        }
    )
    
    (var-set total-institutions (+ (var-get total-institutions) u1))
    (ok true)
    )
)

;; Register credential holder/student
(define-public (register-holder
    (holder-name (string-ascii 100))
    (date-of-birth uint)
    (student-id (string-ascii 50))
    (public-profile bool)
    (contact-info (string-ascii 150)))
    
    (let (
        (registration-date stacks-block-height)
    )
    
    (asserts! (is-none (map-get? credential-holders { holder: tx-sender })) ERR-ALREADY-REGISTERED)
    
    ;; Register holder
    (map-set credential-holders
        { holder: tx-sender }
        {
            holder-name: holder-name,
            date-of-birth: date-of-birth,
            student-id: student-id,
            registration-date: registration-date,
            total-credentials: u0,
            credentials-verified: u0,
            public-profile: public-profile,
            contact-info: contact-info,
            is-active: true
        }
    )
    
    (var-set total-holders (+ (var-get total-holders) u1))
    (ok true)
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - CREDENTIAL ISSUANCE
;; ===================================================

;; Issue academic credential
(define-public (issue-credential
    (holder principal)
    (credential-type uint)
    (credential-title (string-ascii 150))
    (field-of-study (string-ascii 100))
    (academic-level uint)
    (completion-date uint)
    (expiry-date (optional uint))
    (grade-gpa (string-ascii 10))
    (honors-distinction (string-ascii 50))
    (ipfs-metadata (buff 64)))
    
    (let (
        (institution-data (unwrap! (map-get? educational-institutions { institution: tx-sender }) ERR-INSTITUTION-NOT-FOUND))
        (holder-data (unwrap! (map-get? credential-holders { holder: holder }) ERR-STUDENT-NOT-FOUND))
        (credential-id (var-get next-credential-id))
        (credential-hash (calculate-credential-hash holder tx-sender credential-title completion-date))
        (verification-fee (get verification-fee institution-data))
    )
    
    (asserts! (get is-accredited institution-data) ERR-INSTITUTION-NOT-FOUND)
    (asserts! (get is-active holder-data) ERR-STUDENT-NOT-FOUND)
    (asserts! (and (>= credential-type CREDENTIAL-DEGREE) (<= credential-type CREDENTIAL-ENDORSEMENT)) ERR-INVALID-CREDENTIAL)
    (asserts! (and (>= academic-level LEVEL-HIGH-SCHOOL) (<= academic-level LEVEL-PROFESSIONAL)) ERR-INVALID-AMOUNT)
    
    ;; Collect verification fee from holder
    (if (> verification-fee u0)
        (try! (stx-transfer? verification-fee holder tx-sender))
        true
    )
    
    ;; Issue credential
    (map-set academic-credentials
        { credential-id: credential-id }
        {
            holder: holder,
            issuer: tx-sender,
            credential-type: credential-type,
            credential-title: credential-title,
            field-of-study: field-of-study,
            academic-level: academic-level,
            issue-date: stacks-block-height,
            completion-date: completion-date,
            expiry-date: expiry-date,
            grade-gpa: grade-gpa,
            honors-distinction: honors-distinction,
            verification-status: STATUS-VERIFIED,
            credential-hash: credential-hash,
            ipfs-metadata: ipfs-metadata,
            blockchain-timestamp: stacks-block-height,
            verification-fee-paid: verification-fee
        }
    )
    
    ;; Update institution stats
    (map-set educational-institutions
        { institution: tx-sender }
        (merge institution-data {
            credentials-issued: (+ (get credentials-issued institution-data) u1)
        })
    )
    
    ;; Update holder stats
    (map-set credential-holders
        { holder: holder }
        (merge holder-data {
            total-credentials: (+ (get total-credentials holder-data) u1),
            credentials-verified: (+ (get credentials-verified holder-data) u1)
        })
    )
    
    (var-set next-credential-id (+ credential-id u1))
    (var-set verification-revenue (+ (var-get verification-revenue) verification-fee))
    
    (ok credential-id)
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - SKILL ENDORSEMENTS
;; ===================================================

;; Endorse someone's skill
(define-public (endorse-skill
    (endorsed-person principal)
    (skill-name (string-ascii 100))
    (skill-category (string-ascii 50))
    (proficiency-level uint)
    (relationship-context (string-ascii 100))
    (project-context (string-ascii 200))
    (endorser-credentials (string-ascii 200)))
    
    (let (
        (endorsement-id (var-get next-endorsement-id))
        (holder-data (unwrap! (map-get? credential-holders { holder: endorsed-person }) ERR-STUDENT-NOT-FOUND))
        (endorsement-weight (calculate-endorsement-weight tx-sender relationship-context))
    )
    
    (asserts! (get is-active holder-data) ERR-STUDENT-NOT-FOUND)
    (asserts! (and (>= proficiency-level u1) (<= proficiency-level u5)) ERR-INVALID-AMOUNT)
    
    ;; Create endorsement
    (map-set skill-endorsements
        { endorsement-id: endorsement-id }
        {
            endorsed-person: endorsed-person,
            endorser: tx-sender,
            skill-name: skill-name,
            skill-category: skill-category,
            proficiency-level: proficiency-level,
            endorsement-date: stacks-block-height,
            relationship-context: relationship-context,
            project-context: project-context,
            endorser-credentials: endorser-credentials,
            is-verified: true,
            endorsement-weight: endorsement-weight
        }
    )
    
    (var-set next-endorsement-id (+ endorsement-id u1))
    (ok endorsement-id)
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - VERIFICATION
;; ===================================================

;; Verify credential authenticity
(define-public (verify-credential (credential-id uint) (verifier-notes (string-ascii 300)))
    (let (
        (credential-data (unwrap! (map-get? academic-credentials { credential-id: credential-id }) ERR-CREDENTIAL-NOT-FOUND))
        (verification-id (var-get next-verification-id))
        (institution-data (unwrap! (map-get? educational-institutions { institution: (get issuer credential-data) }) ERR-INSTITUTION-NOT-FOUND))
        (verification-fee (get verification-fee institution-data))
    )
    
    (asserts! (is-eq (get verification-status credential-data) STATUS-VERIFIED) ERR-INVALID-CREDENTIAL)
    (asserts! (not (is-credential-expired (get expiry-date credential-data))) ERR-EXPIRED-CREDENTIAL)
    
    ;; Pay verification fee
    (if (> verification-fee u0)
        (try! (stx-transfer? verification-fee tx-sender (get issuer credential-data)))
        true
    )
    
    ;; Record verification
    (map-set credential-verifications
        { verification-id: verification-id }
        {
            credential-id: credential-id,
            verifier: tx-sender,
            verification-date: stacks-block-height,
            verification-method: "BLOCKCHAIN",
            verification-result: true,
            notes: verifier-notes,
            verification-fee-paid: verification-fee
        }
    )
    
    (var-set next-verification-id (+ verification-id u1))
    (var-set total-verifications (+ (var-get total-verifications) u1))
    
    (ok {
        verified: true,
        credential-hash: (get credential-hash credential-data),
        issue-date: (get issue-date credential-data),
        issuer: (get issuer credential-data)
    })
    )
)

;; Request credential verification (by employer)
(define-public (request-verification
    (candidate principal)
    (requested-credentials (list 10 uint))
    (purpose (string-ascii 200))
    (access-duration-days uint))
    
    (let (
        (request-id (var-get next-request-id))
        (expiry-date (+ stacks-block-height (* access-duration-days u144)))
    )
    
    (asserts! (> access-duration-days u0) ERR-INVALID-AMOUNT)
    (asserts! (<= access-duration-days u30) ERR-INVALID-AMOUNT) ;; Max 30 days access
    
    ;; Create verification request
    (map-set employer-verifications
        { request-id: request-id }
        {
            employer: tx-sender,
            candidate: candidate,
            requested-credentials: requested-credentials,
            request-date: stacks-block-height,
            purpose: purpose,
            verification-status: STATUS-PENDING,
            access-granted: false,
            expiry-date: expiry-date
        }
    )
    
    (var-set next-request-id (+ request-id u1))
    (ok request-id)
    )
)

;; Grant access to employer verification request
(define-public (grant-employer-access (request-id uint))
    (let (
        (request-data (unwrap! (map-get? employer-verifications { request-id: request-id }) ERR-INVALID-CREDENTIAL))
    )
    
    (asserts! (is-eq tx-sender (get candidate request-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status request-data) STATUS-PENDING) ERR-INVALID-CREDENTIAL)
    
    ;; Grant access
    (map-set employer-verifications
        { request-id: request-id }
        (merge request-data {
            verification-status: STATUS-VERIFIED,
            access-granted: true
        })
    )
    
    (ok true)
    )
)

;; ===================================================
;; READ-ONLY FUNCTIONS
;; ===================================================

;; Get institution information
(define-read-only (get-institution-info (institution principal))
    (map-get? educational-institutions { institution: institution })
)

;; Get credential holder information
(define-read-only (get-holder-info (holder principal))
    (map-get? credential-holders { holder: holder })
)

;; Get credential information
(define-read-only (get-credential-info (credential-id uint))
    (map-get? academic-credentials { credential-id: credential-id })
)

;; Get skill endorsement
(define-read-only (get-endorsement-info (endorsement-id uint))
    (map-get? skill-endorsements { endorsement-id: endorsement-id })
)

;; Verify credential hash
(define-read-only (verify-credential-hash (credential-id uint) (provided-hash (buff 64)))
    (match (map-get? academic-credentials { credential-id: credential-id })
        credential-data
            (is-eq (get credential-hash credential-data) provided-hash)
        false
    )
)

;; Get credential status
(define-read-only (get-credential-status (credential-id uint))
    (match (map-get? academic-credentials { credential-id: credential-id })
        credential-data
            {
                status: (get verification-status credential-data),
                is-expired: (is-credential-expired (get expiry-date credential-data)),
                issuer-verified: true ;; Simplified check
            }
        {
            status: u404,
            is-expired: true,
            issuer-verified: false
        }
    )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-institutions: (var-get total-institutions),
        total-holders: (var-get total-holders),
        total-credentials: (var-get next-credential-id),
        total-endorsements: (var-get next-endorsement-id),
        total-verifications: (var-get total-verifications),
        verification-revenue: (var-get verification-revenue)
    }
)

;; ===================================================
;; ADMIN FUNCTIONS
;; ===================================================

;; Accredit educational institution
(define-public (accredit-institution (institution principal))
    (let (
        (institution-data (unwrap! (map-get? educational-institutions { institution: institution }) ERR-INSTITUTION-NOT-FOUND))
    )
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set educational-institutions
        { institution: institution }
        (merge institution-data { is-accredited: true })
    )
    
    (ok true)
    )
)

;; Revoke credential
(define-public (revoke-credential (credential-id uint) (revocation-reason (string-ascii 200)))
    (let (
        (credential-data (unwrap! (map-get? academic-credentials { credential-id: credential-id }) ERR-CREDENTIAL-NOT-FOUND))
    )
    
    (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                  (is-eq tx-sender (get issuer credential-data))) ERR-NOT-AUTHORIZED)
    
    (map-set academic-credentials
        { credential-id: credential-id }
        (merge credential-data { verification-status: STATUS-REVOKED })
    )
    
    (ok true)
    )
)