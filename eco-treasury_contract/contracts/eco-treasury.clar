;; title: eco-treasury
;; version: 1.0.0
;; summary: Protocol-owned carbon credit reserves and strategic allocation management
;; description: This contract manages carbon credit reserves, strategic allocations,
;;              and distribution to approved projects and stakeholders.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-allocation-not-found (err u104))
(define-constant err-allocation-already-exists (err u105))
(define-constant err-allocation-expired (err u106))
(define-constant err-allocation-already-claimed (err u107))
(define-constant err-project-not-approved (err u108))
(define-constant err-invalid-expiry (err u109))

;; data vars
;;
(define-data-var total-carbon-credits uint u0)
(define-data-var total-allocated-credits uint u0)
(define-data-var total-distributed-credits uint u0)
(define-data-var allocation-nonce uint u0)

;; data maps
;;

;; Track approved projects that can receive allocations
(define-map approved-projects
    principal
    {
        name: (string-ascii 50),
        approved-at: uint,
        is-active: bool
    }
)

;; Track strategic allocations
(define-map allocations
    uint ;; allocation-id
    {
        recipient: principal,
        amount: uint,
        purpose: (string-ascii 100),
        created-at: uint,
        expires-at: uint,
        claimed: bool,
        claimed-at: (optional uint)
    }
)

;; Track carbon credit balances by holder
(define-map carbon-credit-balances
    principal
    uint
)

;; Track treasury managers (additional authorized addresses)
(define-map treasury-managers
    principal
    bool
)

;; public functions
;;

;; Deposit carbon credits to the treasury
(define-public (deposit-credits (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (var-set total-carbon-credits (+ (var-get total-carbon-credits) amount))
        (print {
            event: "credits-deposited",
            amount: amount,
            depositor: tx-sender,
            new-total: (var-get total-carbon-credits)
        })
        (ok amount)
    )
)

;; Add a treasury manager (owner only)
(define-public (add-treasury-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set treasury-managers manager true))
    )
)

;; Remove a treasury manager (owner only)
(define-public (remove-treasury-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete treasury-managers manager))
    )
)

;; Approve a project to receive carbon credit allocations
(define-public (approve-project (project principal) (project-name (string-ascii 50)))
    (begin
        (asserts! (or (is-eq tx-sender contract-owner) (is-treasury-manager tx-sender)) err-not-authorized)
        (ok (map-set approved-projects
            project
            {
                name: project-name,
                approved-at: stacks-block-height,
                is-active: true
            }
        ))
    )
)

;; Deactivate a project
(define-public (deactivate-project (project principal))
    (let
        (
            (project-data (unwrap! (map-get? approved-projects project) err-project-not-approved))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-treasury-manager tx-sender)) err-not-authorized)
        (ok (map-set approved-projects
            project
            (merge project-data { is-active: false })
        ))
    )
)

;; Create a strategic allocation
(define-public (create-allocation
    (recipient principal)
    (amount uint)
    (purpose (string-ascii 100))
    (expiry-blocks uint))
    (let
        (
            (allocation-id (var-get allocation-nonce))
            (available-credits (get-available-credits))
            (project-data (unwrap! (map-get? approved-projects recipient) err-project-not-approved))
            (expires-at (+ stacks-block-height expiry-blocks))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-treasury-manager tx-sender)) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= available-credits amount) err-insufficient-balance)
        (asserts! (get is-active project-data) err-project-not-approved)
        (asserts! (> expiry-blocks u0) err-invalid-expiry)

        (map-set allocations
            allocation-id
            {
                recipient: recipient,
                amount: amount,
                purpose: purpose,
                created-at: stacks-block-height,
                expires-at: expires-at,
                claimed: false,
                claimed-at: none
            }
        )

        (var-set allocation-nonce (+ allocation-id u1))
        (var-set total-allocated-credits (+ (var-get total-allocated-credits) amount))

        (print {
            event: "allocation-created",
            allocation-id: allocation-id,
            recipient: recipient,
            amount: amount,
            purpose: purpose,
            expires-at: expires-at
        })

        (ok allocation-id)
    )
)

;; Claim an allocation (recipient only)
(define-public (claim-allocation (allocation-id uint))
    (let
        (
            (allocation (unwrap! (map-get? allocations allocation-id) err-allocation-not-found))
            (recipient (get recipient allocation))
            (amount (get amount allocation))
            (current-balance (default-to u0 (map-get? carbon-credit-balances recipient)))
        )
        (asserts! (is-eq tx-sender recipient) err-not-authorized)
        (asserts! (not (get claimed allocation)) err-allocation-already-claimed)
        (asserts! (<= stacks-block-height (get expires-at allocation)) err-allocation-expired)

        ;; Update allocation as claimed
        (map-set allocations
            allocation-id
            (merge allocation {
                claimed: true,
                claimed-at: (some stacks-block-height)
            })
        )

        ;; Update recipient balance
        (map-set carbon-credit-balances recipient (+ current-balance amount))

        ;; Update distributed total
        (var-set total-distributed-credits (+ (var-get total-distributed-credits) amount))

        (print {
            event: "allocation-claimed",
            allocation-id: allocation-id,
            recipient: recipient,
            amount: amount
        })

        (ok amount)
    )
)

;; Cancel an expired or unclaimed allocation
(define-public (cancel-allocation (allocation-id uint))
    (let
        (
            (allocation (unwrap! (map-get? allocations allocation-id) err-allocation-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-treasury-manager tx-sender)) err-not-authorized)
        (asserts! (not (get claimed allocation)) err-allocation-already-claimed)

        ;; Remove from allocated total
        (var-set total-allocated-credits (- (var-get total-allocated-credits) (get amount allocation)))

        ;; Delete the allocation
        (map-delete allocations allocation-id)

        (print {
            event: "allocation-cancelled",
            allocation-id: allocation-id,
            amount: (get amount allocation)
        })

        (ok true)
    )
)

;; Transfer credits between holders
(define-public (transfer-credits (amount uint) (recipient principal))
    (let
        (
            (sender-balance (default-to u0 (map-get? carbon-credit-balances tx-sender)))
            (recipient-balance (default-to u0 (map-get? carbon-credit-balances recipient)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= sender-balance amount) err-insufficient-balance)

        ;; Update balances
        (map-set carbon-credit-balances tx-sender (- sender-balance amount))
        (map-set carbon-credit-balances recipient (+ recipient-balance amount))

        (print {
            event: "credits-transferred",
            from: tx-sender,
            to: recipient,
            amount: amount
        })

        (ok amount)
    )
)

;; read only functions
;;

;; Get total carbon credits in treasury
(define-read-only (get-total-credits)
    (ok (var-get total-carbon-credits))
)

;; Get total allocated credits
(define-read-only (get-total-allocated)
    (ok (var-get total-allocated-credits))
)

;; Get total distributed credits
(define-read-only (get-total-distributed)
    (ok (var-get total-distributed-credits))
)

;; Get available credits (total - allocated)
(define-read-only (get-available-credits)
    (- (var-get total-carbon-credits) (var-get total-allocated-credits))
)

;; Get allocation details
(define-read-only (get-allocation (allocation-id uint))
    (ok (map-get? allocations allocation-id))
)

;; Get project details
(define-read-only (get-project (project principal))
    (ok (map-get? approved-projects project))
)

;; Get carbon credit balance
(define-read-only (get-balance (holder principal))
    (ok (default-to u0 (map-get? carbon-credit-balances holder)))
)

;; Check if address is treasury manager
(define-read-only (is-treasury-manager (address principal))
    (default-to false (map-get? treasury-managers address))
)

;; Get treasury statistics
(define-read-only (get-treasury-stats)
    (ok {
        total-credits: (var-get total-carbon-credits),
        total-allocated: (var-get total-allocated-credits),
        total-distributed: (var-get total-distributed-credits),
        available-credits: (get-available-credits),
        allocation-count: (var-get allocation-nonce)
    })
)

;; private functions
;;
