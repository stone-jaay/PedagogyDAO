;; title: PedagogyDAO
;; version: 1.0.0
;; summary: Institutional learning governance contract for academic structure voting
;; description: Pedagogical methodology approval through educator participation and
;;   transparent educational policy decision-making on the Stacks blockchain.

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Contract owner / deployer
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-ALREADY-REGISTERED (err u1002))
(define-constant ERR-NOT-REGISTERED (err u1003))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u1004))
(define-constant ERR-ALREADY-VOTED (err u1005))
(define-constant ERR-VOTING-CLOSED (err u1006))
(define-constant ERR-VOTING-STILL-OPEN (err u1007))
(define-constant ERR-INVALID-TITLE (err u1008))
(define-constant ERR-INVALID-DESCRIPTION (err u1009))
(define-constant ERR-INVALID-DURATION (err u1010))
(define-constant ERR-PROPOSAL-ALREADY-FINALIZED (err u1011))
(define-constant ERR-INVALID-CATEGORY (err u1012))
(define-constant ERR-ALREADY-REVOKED (err u1013))

;; Proposal categories
(define-constant CATEGORY-CURRICULUM u1)
(define-constant CATEGORY-METHODOLOGY u2)
(define-constant CATEGORY-ASSESSMENT u3)
(define-constant CATEGORY-POLICY u4)
(define-constant CATEGORY-GOVERNANCE u5)

;; Proposal statuses
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)

;; Voting duration bounds (in blocks)
(define-constant MIN-VOTING-DURATION u144)   ;; ~1 day
(define-constant MAX-VOTING-DURATION u4320)  ;; ~30 days

;; Quorum: minimum percentage of registered educators who must vote (in basis points, 2000 = 20%)
(define-constant QUORUM-THRESHOLD u2000)

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

;; Auto-incrementing proposal counter
(define-data-var proposal-counter uint u0)

;; Total number of registered educators
(define-data-var total-educators uint u0)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Educator registry: maps principal -> educator profile
(define-map educators
  principal
  {
    name: (string-utf8 100),
    department: (string-utf8 100),
    registered-at: uint,
    is-active: bool
  }
)

;; Proposals: maps proposal-id -> proposal details
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-utf8 200),
    description: (string-utf8 1000),
    category: uint,
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    is-finalized: bool
  }
)

;; Vote tracking: maps {proposal-id, voter} -> vote record
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: uint, cast-at: uint }
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Check if a principal is a registered and active educator
(define-private (is-active-educator (who principal))
  (match (map-get? educators who)
    educator (get is-active educator)
    false
  )
)

;; Validate that a category is within the allowed range
(define-private (is-valid-category (category uint))
  (and (>= category CATEGORY-CURRICULUM) (<= category CATEGORY-GOVERNANCE))
)

;; Calculate whether quorum was met for a proposal
(define-private (quorum-met (total-votes uint))
  (let
    (
      (educator-count (var-get total-educators))
    )
    (if (is-eq educator-count u0)
      false
      (>= (* total-votes u10000) (* educator-count QUORUM-THRESHOLD))
    )
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS
;; ============================================================================

;; --------------------------------------------------------------------------
;; Educator Registration
;; --------------------------------------------------------------------------

;; Register a new educator (only contract owner can register educators)
(define-public (register-educator
    (educator principal)
    (name (string-utf8 100))
    (department (string-utf8 100))
  )
  (begin
    ;; Only contract owner can register educators
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    ;; Must not already be registered
    (asserts! (is-none (map-get? educators educator)) ERR-ALREADY-REGISTERED)
    ;; Insert educator record
    (map-set educators educator {
      name: name,
      department: department,
      registered-at: stacks-block-height,
      is-active: true
    })
    ;; Increment total educators count
    (var-set total-educators (+ (var-get total-educators) u1))
    (print {
      event: "educator-registered",
      educator: educator,
      name: name,
      department: department
    })
    (ok true)
  )
)

;; Revoke an educator's active status (only contract owner)
(define-public (revoke-educator (educator principal))
  (let
    (
      (educator-data (unwrap! (map-get? educators educator) ERR-NOT-REGISTERED))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active educator-data) ERR-ALREADY-REVOKED)
    (map-set educators educator (merge educator-data { is-active: false }))
    (var-set total-educators (- (var-get total-educators) u1))
    (print { event: "educator-revoked", educator: educator })
    (ok true)
  )
)

;; Reinstate a revoked educator (only contract owner)
(define-public (reinstate-educator (educator principal))
  (let
    (
      (educator-data (unwrap! (map-get? educators educator) ERR-NOT-REGISTERED))
    )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-active educator-data)) ERR-ALREADY-REGISTERED)
    (map-set educators educator (merge educator-data { is-active: true }))
    (var-set total-educators (+ (var-get total-educators) u1))
    (print { event: "educator-reinstated", educator: educator })
    (ok true)
  )
)

;; --------------------------------------------------------------------------
;; Proposal Management
;; --------------------------------------------------------------------------

;; Create a new governance proposal (only active educators)
(define-public (create-proposal
    (title (string-utf8 200))
    (description (string-utf8 1000))
    (category uint)
    (duration uint)
  )
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (start stacks-block-height)
      (end (+ stacks-block-height duration))
    )
    ;; Only active educators can create proposals
    (asserts! (is-active-educator tx-sender) ERR-NOT-AUTHORIZED)
    ;; Validate inputs
    (asserts! (> (len title) u0) ERR-INVALID-TITLE)
    (asserts! (> (len description) u0) ERR-INVALID-DESCRIPTION)
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (and (>= duration MIN-VOTING-DURATION) (<= duration MAX-VOTING-DURATION)) ERR-INVALID-DURATION)
    ;; Store the proposal
    (map-set proposals proposal-id {
      proposer: tx-sender,
      title: title,
      description: description,
      category: category,
      votes-for: u0,
      votes-against: u0,
      votes-abstain: u0,
      start-block: start,
      end-block: end,
      status: STATUS-ACTIVE,
      is-finalized: false
    })
    ;; Increment counter
    (var-set proposal-counter proposal-id)
    (print {
      event: "proposal-created",
      proposal-id: proposal-id,
      proposer: tx-sender,
      title: title,
      category: category,
      end-block: end
    })
    (ok proposal-id)
  )
)

;; --------------------------------------------------------------------------
;; Voting
;; --------------------------------------------------------------------------

;; Cast a vote on a proposal (1 = for, 2 = against, 3 = abstain)
(define-public (cast-vote (proposal-id uint) (vote uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
    ;; Only active educators can vote
    (asserts! (is-active-educator tx-sender) ERR-NOT-AUTHORIZED)
    ;; Voting must still be open
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-CLOSED)
    ;; Must not have already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    ;; Proposal must not be finalized
    (asserts! (not (get is-finalized proposal)) ERR-PROPOSAL-ALREADY-FINALIZED)
    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote, cast-at: stacks-block-height }
    )
    ;; Update vote tallies
    (if (is-eq vote u1)
      (map-set proposals proposal-id (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
      (if (is-eq vote u2)
        (map-set proposals proposal-id (merge proposal { votes-against: (+ (get votes-against proposal) u1) }))
        (map-set proposals proposal-id (merge proposal { votes-abstain: (+ (get votes-abstain proposal) u1) }))
      )
    )
    (print {
      event: "vote-cast",
      proposal-id: proposal-id,
      voter: tx-sender,
      vote: vote
    })
    (ok true)
  )
)

;; --------------------------------------------------------------------------
;; Proposal Finalization
;; --------------------------------------------------------------------------

;; Finalize a proposal after voting period ends (anyone can call)
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
      (total-votes (+ (get votes-for proposal) (+ (get votes-against proposal) (get votes-abstain proposal))))
      (has-quorum (quorum-met total-votes))
      (new-status
        (if (and has-quorum (> (get votes-for proposal) (get votes-against proposal)))
          STATUS-APPROVED
          STATUS-REJECTED
        )
      )
    )
    ;; Voting period must have ended
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-STILL-OPEN)
    ;; Must not already be finalized
    (asserts! (not (get is-finalized proposal)) ERR-PROPOSAL-ALREADY-FINALIZED)
    ;; Update proposal status
    (map-set proposals proposal-id
      (merge proposal {
        status: new-status,
        is-finalized: true
      })
    )
    (print {
      event: "proposal-finalized",
      proposal-id: proposal-id,
      status: new-status,
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      votes-abstain: (get votes-abstain proposal),
      quorum-met: has-quorum
    })
    (ok new-status)
  )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS
;; ============================================================================

;; Get a proposal's full details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get an educator's profile
(define-read-only (get-educator (who principal))
  (map-get? educators who)
)

;; Check if a principal is an active educator
(define-read-only (is-educator (who principal))
  (ok (is-active-educator who))
)

;; Get a specific vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get the total number of proposals
(define-read-only (get-proposal-count)
  (ok (var-get proposal-counter))
)

;; Get total registered (active) educators
(define-read-only (get-total-educators)
  (ok (var-get total-educators))
)

;; Get the vote tallies for a proposal
(define-read-only (get-vote-tally (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      votes-abstain: (get votes-abstain proposal),
      total: (+ (get votes-for proposal) (+ (get votes-against proposal) (get votes-abstain proposal)))
    })
    ERR-PROPOSAL-NOT-FOUND
  )
)

;; Check if a voter has already voted on a specific proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get the proposal status as a human-readable response
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      status: (get status proposal),
      is-finalized: (get is-finalized proposal),
      blocks-remaining: (if (> (get end-block proposal) stacks-block-height)
        (- (get end-block proposal) stacks-block-height)
        u0
      )
    })
    ERR-PROPOSAL-NOT-FOUND
  )
)
