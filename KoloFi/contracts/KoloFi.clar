;; KoloFi - Decentralized Savings Circle Platform
;; A smart contract for creating and managing rotating savings and credit associations (ROSCAs)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-member (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-circle-full (err u105))
(define-constant err-circle-not-active (err u106))
(define-constant err-already-contributed (err u107))
(define-constant err-not-recipient (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-round-not-complete (err u110))
(define-constant err-circle-complete (err u111))
(define-constant err-invalid-members (err u112))
(define-constant err-already-received (err u113))

;; Data Variables
(define-data-var circle-nonce uint u0)

;; Data Maps
(define-map circles
    uint
    {
        creator: principal,
        name: (string-ascii 50),
        contribution-amount: uint,
        max-members: uint,
        current-members: uint,
        current-round: uint,
        total-rounds: uint,
        is-active: bool,
        is-complete: bool
    }
)

(define-map circle-members
    {circle-id: uint, member: principal}
    {
        join-round: uint,
        position: uint,
        total-contributed: uint,
        has-received: bool,
        is-active: bool
    }
)

(define-map round-contributions
    {circle-id: uint, round: uint, member: principal}
    {
        amount: uint,
        has-contributed: bool
    }
)

(define-map round-recipients
    {circle-id: uint, round: uint}
    {
        recipient: principal,
        total-amount: uint,
        has-claimed: bool
    }
)

(define-map member-circles
    {member: principal, index: uint}
    uint
)

(define-map member-circle-count
    principal
    uint
)

;; Private Functions
(define-private (get-next-circle-id)
    (let ((current-nonce (var-get circle-nonce)))
        (var-set circle-nonce (+ current-nonce u1))
        current-nonce
    )
)

;; Public Functions

;; Create a new savings circle
(define-public (create-circle (name (string-ascii 50)) (contribution-amount uint) (max-members uint))
    (let
        (
            (circle-id (get-next-circle-id))
        )
        (asserts! (> contribution-amount u0) err-insufficient-funds)
        (asserts! (and (>= max-members u3) (<= max-members u20)) err-invalid-members)
        
        (map-set circles circle-id
            {
                creator: tx-sender,
                name: name,
                contribution-amount: contribution-amount,
                max-members: max-members,
                current-members: u0,
                current-round: u0,
                total-rounds: max-members,
                is-active: false,
                is-complete: false
            }
        )
        (ok circle-id)
    )
)

;; Join a savings circle
(define-public (join-circle (circle-id uint))
    (let
        (
            (circle (unwrap! (map-get? circles circle-id) err-not-found))
            (current-members (get current-members circle))
            (member-count (default-to u0 (map-get? member-circle-count tx-sender)))
        )
        (asserts! (is-none (map-get? circle-members {circle-id: circle-id, member: tx-sender})) err-already-exists)
        (asserts! (< current-members (get max-members circle)) err-circle-full)
        (asserts! (not (get is-complete circle)) err-circle-complete)
        
        (map-set circle-members
            {circle-id: circle-id, member: tx-sender}
            {
                join-round: u0,
                position: current-members,
                total-contributed: u0,
                has-received: false,
                is-active: true
            }
        )
        
        (map-set member-circles
            {member: tx-sender, index: member-count}
            circle-id
        )
        
        (map-set member-circle-count tx-sender (+ member-count u1))
        
        (map-set circles circle-id
            (merge circle {current-members: (+ current-members u1)})
        )
        
        ;; Auto-activate circle when full
        (if (is-eq (+ current-members u1) (get max-members circle))
            (map-set circles circle-id
                (merge circle 
                    {
                        current-members: (+ current-members u1),
                        is-active: true,
                        current-round: u1
                    }
                )
            )
            true
        )
        
        (ok true)
    )
)

;; Contribute to current round
(define-public (contribute (circle-id uint))
    (let
        (
            (circle (unwrap! (map-get? circles circle-id) err-not-found))
            (member-info (unwrap! (map-get? circle-members {circle-id: circle-id, member: tx-sender}) err-not-member))
            (current-round (get current-round circle))
            (contribution-amount (get contribution-amount circle))
            (round-contrib (map-get? round-contributions {circle-id: circle-id, round: current-round, member: tx-sender}))
        )
        (asserts! (get is-active circle) err-circle-not-active)
        (asserts! (get is-active member-info) err-not-member)
        (asserts! (is-none round-contrib) err-already-contributed)
        
        ;; Transfer contribution amount to contract
        (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
        
        ;; Record contribution
        (map-set round-contributions
            {circle-id: circle-id, round: current-round, member: tx-sender}
            {
                amount: contribution-amount,
                has-contributed: true
            }
        )
        
        ;; Update member's total contribution
        (map-set circle-members
            {circle-id: circle-id, member: tx-sender}
            (merge member-info {total-contributed: (+ (get total-contributed member-info) contribution-amount)})
        )
        
        (ok true)
    )
)

;; Set recipient for current round (only creator)
(define-public (set-round-recipient (circle-id uint) (recipient principal))
    (let
        (
            (circle (unwrap! (map-get? circles circle-id) err-not-found))
            (current-round (get current-round circle))
            (member-info (unwrap! (map-get? circle-members {circle-id: circle-id, member: recipient}) err-not-member))
        )
        (asserts! (is-eq tx-sender (get creator circle)) err-owner-only)
        (asserts! (get is-active circle) err-circle-not-active)
        (asserts! (not (get has-received member-info)) err-already-received)
        
        (map-set round-recipients
            {circle-id: circle-id, round: current-round}
            {
                recipient: recipient,
                total-amount: u0,
                has-claimed: false
            }
        )
        
        (ok true)
    )
)

;; Claim payout for current round
(define-public (claim-payout (circle-id uint))
    (let
        (
            (circle (unwrap! (map-get? circles circle-id) err-not-found))
            (current-round (get current-round circle))
            (round-recipient-info (unwrap! (map-get? round-recipients {circle-id: circle-id, round: current-round}) err-not-found))
            (recipient (get recipient round-recipient-info))
            (member-info (unwrap! (map-get? circle-members {circle-id: circle-id, member: tx-sender}) err-not-member))
            (payout-amount (* (get contribution-amount circle) (get current-members circle)))
        )
        (asserts! (is-eq tx-sender recipient) err-not-recipient)
        (asserts! (not (get has-claimed round-recipient-info)) err-already-claimed)
        (asserts! (get is-active circle) err-circle-not-active)
        
        ;; Transfer payout to recipient
        (try! (as-contract (stx-transfer? payout-amount tx-sender recipient)))
        
        ;; Mark as claimed
        (map-set round-recipients
            {circle-id: circle-id, round: current-round}
            (merge round-recipient-info {has-claimed: true, total-amount: payout-amount})
        )
        
        ;; Update member info
        (map-set circle-members
            {circle-id: circle-id, member: tx-sender}
            (merge member-info {has-received: true})
        )
        
        (ok payout-amount)
    )
)

;; Advance to next round
(define-public (advance-round (circle-id uint))
    (let
        (
            (circle (unwrap! (map-get? circles circle-id) err-not-found))
            (current-round (get current-round circle))
        )
        (asserts! (is-eq tx-sender (get creator circle)) err-owner-only)
        (asserts! (get is-active circle) err-circle-not-active)
        (asserts! (< current-round (get total-rounds circle)) err-circle-complete)
        
        (if (is-eq (+ current-round u1) (get total-rounds circle))
            (map-set circles circle-id
                (merge circle 
                    {
                        current-round: (+ current-round u1),
                        is-active: false,
                        is-complete: true
                    }
                )
            )
            (map-set circles circle-id
                (merge circle {current-round: (+ current-round u1)})
            )
        )
        
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-circle (circle-id uint))
    (map-get? circles circle-id)
)

(define-read-only (get-member-info (circle-id uint) (member principal))
    (map-get? circle-members {circle-id: circle-id, member: member})
)

(define-read-only (get-round-contribution (circle-id uint) (round uint) (member principal))
    (map-get? round-contributions {circle-id: circle-id, round: round, member: member})
)

(define-read-only (get-round-recipient (circle-id uint) (round uint))
    (map-get? round-recipients {circle-id: circle-id, round: round})
)

(define-read-only (get-member-circle (member principal) (index uint))
    (map-get? member-circles {member: member, index: index})
)

(define-read-only (get-member-total-circles (member principal))
    (default-to u0 (map-get? member-circle-count member))
)

(define-read-only (get-contract-owner)
    contract-owner
)

(define-read-only (get-total-circles)
    (var-get circle-nonce)
)