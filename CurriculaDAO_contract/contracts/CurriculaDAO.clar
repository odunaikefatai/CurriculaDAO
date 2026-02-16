;; title: CurriculaDAO
;; version: 1.0.0
;; summary: Decentralized coordination contract for academic curriculum approval
;; description: Multi-stakeholder participation system with transparent accreditation determination recording

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-invalid-role (err u107))

;; Stakeholder roles
(define-constant role-educator u1)
(define-constant role-student u2)
(define-constant role-administrator u3)

;; Proposal statuses
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)

;; Data variables
(define-data-var proposal-nonce uint u0)

;; Data maps

;; Stakeholder registry with roles
(define-map stakeholders
    principal
    {
        role: uint,
        registered-at: uint,
        active: bool
    }
)

;; Curriculum proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        curriculum-hash: (buff 32),
        status: uint,
        votes-for: uint,
        votes-against: uint,
        created-at: uint,
        voting-deadline: uint,
        accreditation-body: (optional principal)
    }
)

;; Vote tracking
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, voted-at: uint }
)

;; Accreditation records
(define-map accreditations
    uint
    {
        proposal-id: uint,
        accredited-by: principal,
        accreditation-hash: (buff 32),
        timestamp: uint,
        valid-until: uint
    }
)

(define-data-var accreditation-nonce uint u0)

;; Private functions

(define-private (is-stakeholder (address principal))
    (match (map-get? stakeholders address)
        stakeholder (get active stakeholder)
        false
    )
)

(define-private (is-role (address principal) (required-role uint))
    (match (map-get? stakeholders address)
        stakeholder
            (and (get active stakeholder) (is-eq (get role stakeholder) required-role))
        false
    )
)

(define-private (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-private (is-voting-open (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (and
                (is-eq (get status proposal) status-active)
                (< stacks-block-height (get voting-deadline proposal))
            )
        false
    )
)

;; Public functions

;; Register a new stakeholder (only contract owner can register initially)
(define-public (register-stakeholder (address principal) (role uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (or (is-eq role role-educator)
                      (is-eq role role-student)
                      (is-eq role role-administrator)) err-invalid-role)
        (asserts! (is-none (map-get? stakeholders address)) err-already-exists)
        (ok (map-set stakeholders address {
            role: role,
            registered-at: stacks-block-height,
            active: true
        }))
    )
)

;; Update stakeholder status
(define-public (update-stakeholder-status (address principal) (active bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? stakeholders address)
            stakeholder (ok (map-set stakeholders address (merge stakeholder { active: active })))
            err-not-found
        )
    )
)

;; Submit a curriculum proposal (educators and administrators only)
(define-public (submit-proposal
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (curriculum-hash (buff 32))
    (voting-duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-nonce) u1))
        )
        (asserts! (or (is-role tx-sender role-educator)
                      (is-role tx-sender role-administrator)) err-not-authorized)
        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            curriculum-hash: curriculum-hash,
            status: status-pending,
            votes-for: u0,
            votes-against: u0,
            created-at: stacks-block-height,
            voting-deadline: (+ stacks-block-height voting-duration),
            accreditation-body: none
        })
        (var-set proposal-nonce proposal-id)
        (ok proposal-id)
    )
)

;; Activate proposal voting (only contract owner)
(define-public (activate-proposal (proposal-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (match (map-get? proposals proposal-id)
            proposal
                (begin
                    (asserts! (is-eq (get status proposal) status-pending) err-invalid-status)
                    (ok (map-set proposals proposal-id (merge proposal { status: status-active })))
                )
            err-not-found
        )
    )
)

;; Vote on a proposal (all stakeholders can vote)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-stakeholder tx-sender) err-not-authorized)
        (asserts! (is-voting-open proposal-id) err-voting-closed)
        (asserts! (not (has-voted proposal-id tx-sender)) err-already-voted)

        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, voted-at: stacks-block-height }
        )

        (ok (map-set proposals proposal-id
            (if vote-for
                (merge proposal { votes-for: (+ (get votes-for proposal) u1) })
                (merge proposal { votes-against: (+ (get votes-against proposal) u1) })
            )
        ))
    )
)

;; Finalize proposal (administrators only)
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-role tx-sender role-administrator) err-not-authorized)
        (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
        (asserts! (>= stacks-block-height (get voting-deadline proposal)) err-voting-closed)

        (ok (map-set proposals proposal-id
            (merge proposal {
                status: (if (> (get votes-for proposal) (get votes-against proposal))
                    status-approved
                    status-rejected
                )
            })
        ))
    )
)

;; Record accreditation (administrators only, for approved proposals)
(define-public (record-accreditation
    (proposal-id uint)
    (accreditation-hash (buff 32))
    (valid-duration uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (accreditation-id (+ (var-get accreditation-nonce) u1))
        )
        (asserts! (is-role tx-sender role-administrator) err-not-authorized)
        (asserts! (is-eq (get status proposal) status-approved) err-invalid-status)

        (map-set accreditations accreditation-id {
            proposal-id: proposal-id,
            accredited-by: tx-sender,
            accreditation-hash: accreditation-hash,
            timestamp: stacks-block-height,
            valid-until: (+ stacks-block-height valid-duration)
        })

        (map-set proposals proposal-id
            (merge proposal { accreditation-body: (some tx-sender) })
        )

        (var-set accreditation-nonce accreditation-id)
        (ok accreditation-id)
    )
)

;; Read-only functions

(define-read-only (get-stakeholder (address principal))
    (map-get? stakeholders address)
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-accreditation (accreditation-id uint))
    (map-get? accreditations accreditation-id)
)

(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

(define-read-only (get-accreditation-count)
    (ok (var-get accreditation-nonce))
)

(define-read-only (is-proposal-approved (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok (is-eq (get status proposal) status-approved))
        err-not-found
    )
)

(define-read-only (get-voting-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (ok {
            status: (get status proposal),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            is-open: (is-voting-open proposal-id),
            deadline: (get voting-deadline proposal)
        })
        err-not-found
    )
)
