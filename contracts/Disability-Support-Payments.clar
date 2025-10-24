(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_BENEFICIARY_NOT_FOUND (err u102))
(define-constant ERR_BENEFICIARY_EXISTS (err u103))
(define-constant ERR_INSUFFICIENT_FUNDS (err u104))
(define-constant ERR_PAYMENT_FAILED (err u105))
(define-constant ERR_INVALID_STATUS (err u106))
(define-constant ERR_PAYMENT_NOT_DUE (err u107))
(define-constant ERR_INVALID_DISABILITY_LEVEL (err u108))

(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_SUSPENDED u2)
(define-constant STATUS_TERMINATED u3)

(define-constant DISABILITY_LEVEL_MILD u1)
(define-constant DISABILITY_LEVEL_MODERATE u2)
(define-constant DISABILITY_LEVEL_SEVERE u3)

(define-constant PAYMENT_INTERVAL_BLOCKS u144)
(define-constant MIN_PAYMENT_AMOUNT u1000000)
(define-constant MAX_PAYMENT_AMOUNT u50000000)

(define-data-var contract-balance uint u0)
(define-data-var total-beneficiaries uint u0)
(define-data-var next-beneficiary-id uint u1)
(define-data-var admin principal tx-sender)

(define-map beneficiaries
    { beneficiary-id: uint }
    {
        wallet: principal,
        disability-level: uint,
        monthly-amount: uint,
        status: uint,
        last-payment-block: uint,
        total-received: uint,
        registration-block: uint,
    }
)

(define-map beneficiary-lookup
    { wallet: principal }
    { beneficiary-id: uint }
)

(define-map payment-history
    { payment-id: uint }
    {
        beneficiary-id: uint,
        amount: uint,
        payment-block: uint,
        payment-type: (string-ascii 20),
    }
)

(define-data-var next-payment-id uint u1)

(define-map operators
    { operator: principal }
    { enabled: bool }
)

(define-private (calculate-payment-amount (disability-level uint))
    (if (is-eq disability-level DISABILITY_LEVEL_MILD)
        u5000000
        (if (is-eq disability-level DISABILITY_LEVEL_MODERATE)
            u10000000
            u20000000
        )
    )
)

(define-private (is-valid-disability-level (level uint))
    (or
        (is-eq level DISABILITY_LEVEL_MILD)
        (or
            (is-eq level DISABILITY_LEVEL_MODERATE)
            (is-eq level DISABILITY_LEVEL_SEVERE)
        )
    )
)

(define-private (is-payment-due (last-payment-block uint))
    (>= (- stacks-block-height last-payment-block) PAYMENT_INTERVAL_BLOCKS)
)

(define-private (record-payment
        (beneficiary-id uint)
        (amount uint)
        (payment-type (string-ascii 20))
    )
    (let ((payment-id (var-get next-payment-id)))
        (map-set payment-history { payment-id: payment-id } {
            beneficiary-id: beneficiary-id,
            amount: amount,
            payment-block: stacks-block-height,
            payment-type: payment-type,
        })
        (var-set next-payment-id (+ payment-id u1))
        (ok payment-id)
    )
)

(define-read-only (get-admin)
    (var-get admin)
)

(define-read-only (get-contract-balance)
    (var-get contract-balance)
)

(define-read-only (get-total-beneficiaries)
    (var-get total-beneficiaries)
)

(define-read-only (get-beneficiary (beneficiary-id uint))
    (map-get? beneficiaries { beneficiary-id: beneficiary-id })
)

(define-read-only (get-beneficiary-by-wallet (wallet principal))
    (match (map-get? beneficiary-lookup { wallet: wallet })
        lookup-data (get-beneficiary (get beneficiary-id lookup-data))
        none
    )
)

(define-read-only (get-payment-details (payment-id uint))
    (map-get? payment-history { payment-id: payment-id })
)

(define-read-only (calculate-next-payment (beneficiary-id uint))
    (match (get-beneficiary beneficiary-id)
        beneficiary-data (let (
                (last-payment (get last-payment-block beneficiary-data))
                (amount (get monthly-amount beneficiary-data))
                (status (get status beneficiary-data))
            )
            (if (and
                    (is-eq status STATUS_ACTIVE)
                    (is-payment-due last-payment)
                )
                (ok {
                    amount: amount,
                    due: true,
                })
                (ok {
                    amount: amount,
                    due: false,
                })
            )
        )
        ERR_BENEFICIARY_NOT_FOUND
    )
)

(define-read-only (is-operator (who principal))
    (match (map-get? operators { operator: who })
        data (get enabled data)
        false
    )
)

(define-public (set-admin (new-admin principal))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
        (asserts! (is-standard new-admin) ERR_INVALID_AMOUNT)
        (var-set admin new-admin)
        (ok true)
    )
)

(define-public (set-operator
        (who principal)
        (enabled bool)
    )
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
        (asserts! (is-standard who) ERR_INVALID_AMOUNT)
        (map-set operators { operator: who } { enabled: enabled })
        (ok enabled)
    )
)

(define-public (fund-contract (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        (ok amount)
    )
)

(define-public (register-beneficiary
        (wallet principal)
        (disability-level uint)
    )
    (let (
            (beneficiary-id (var-get next-beneficiary-id))
            (payment-amount (calculate-payment-amount disability-level))
        )
        (asserts! (or (is-eq tx-sender (var-get admin)) (is-operator tx-sender))
            ERR_UNAUTHORIZED
        )
        (asserts! (is-standard wallet) ERR_INVALID_AMOUNT)
        (asserts! (is-valid-disability-level disability-level)
            ERR_INVALID_DISABILITY_LEVEL
        )
        (asserts! (is-none (map-get? beneficiary-lookup { wallet: wallet }))
            ERR_BENEFICIARY_EXISTS
        )

        (map-set beneficiaries { beneficiary-id: beneficiary-id } {
            wallet: wallet,
            disability-level: disability-level,
            monthly-amount: payment-amount,
            status: STATUS_ACTIVE,
            last-payment-block: u0,
            total-received: u0,
            registration-block: stacks-block-height,
        })

        (map-set beneficiary-lookup { wallet: wallet } { beneficiary-id: beneficiary-id })

        (var-set next-beneficiary-id (+ beneficiary-id u1))
        (var-set total-beneficiaries (+ (var-get total-beneficiaries) u1))

        (ok beneficiary-id)
    )
)

(define-public (update-beneficiary-status
        (beneficiary-id uint)
        (new-status uint)
    )
    (begin
        (asserts! (or (is-eq tx-sender (var-get admin)) (is-operator tx-sender))
            ERR_UNAUTHORIZED
        )
        (asserts!
            (or
                (is-eq new-status STATUS_ACTIVE)
                (or
                    (is-eq new-status STATUS_SUSPENDED)
                    (is-eq new-status STATUS_TERMINATED)
                )
            )
            ERR_INVALID_STATUS
        )

        (match (get-beneficiary beneficiary-id)
            beneficiary-data (begin
                (asserts! (> beneficiary-id u0) ERR_INVALID_AMOUNT)
                (map-set beneficiaries { beneficiary-id: beneficiary-id }
                    (merge beneficiary-data { status: new-status })
                )
                (ok true)
            )
            ERR_BENEFICIARY_NOT_FOUND
        )
    )
)

(define-public (process-payment (beneficiary-id uint))
    (match (get-beneficiary beneficiary-id)
        beneficiary-data (let (
                (wallet (get wallet beneficiary-data))
                (amount (get monthly-amount beneficiary-data))
                (status (get status beneficiary-data))
                (last-payment (get last-payment-block beneficiary-data))
                (total-received (get total-received beneficiary-data))
            )
            (asserts! (is-eq status STATUS_ACTIVE) ERR_INVALID_STATUS)
            (asserts! (is-payment-due last-payment) ERR_PAYMENT_NOT_DUE)
            (asserts! (>= (var-get contract-balance) amount)
                ERR_INSUFFICIENT_FUNDS
            )
            (asserts! (> beneficiary-id u0) ERR_INVALID_AMOUNT)

            (try! (as-contract (stx-transfer? amount tx-sender wallet)))

            (map-set beneficiaries { beneficiary-id: beneficiary-id }
                (merge beneficiary-data {
                    last-payment-block: stacks-block-height,
                    total-received: (+ total-received amount),
                })
            )

            (var-set contract-balance (- (var-get contract-balance) amount))

            (unwrap! (record-payment beneficiary-id amount "monthly")
                ERR_PAYMENT_FAILED
            )

            (ok amount)
        )
        ERR_BENEFICIARY_NOT_FOUND
    )
)

(define-public (emergency-payment
        (beneficiary-id uint)
        (amount uint)
    )
    (begin
        (asserts! (or (is-eq tx-sender (var-get admin)) (is-operator tx-sender))
            ERR_UNAUTHORIZED
        )
        (asserts!
            (and (>= amount MIN_PAYMENT_AMOUNT) (<= amount MAX_PAYMENT_AMOUNT))
            ERR_INVALID_AMOUNT
        )

        (match (get-beneficiary beneficiary-id)
            beneficiary-data (let (
                    (wallet (get wallet beneficiary-data))
                    (status (get status beneficiary-data))
                    (total-received (get total-received beneficiary-data))
                )
                (asserts! (is-eq status STATUS_ACTIVE) ERR_INVALID_STATUS)
                (asserts! (>= (var-get contract-balance) amount)
                    ERR_INSUFFICIENT_FUNDS
                )
                (asserts! (> beneficiary-id u0) ERR_INVALID_AMOUNT)

                (try! (as-contract (stx-transfer? amount tx-sender wallet)))

                (map-set beneficiaries { beneficiary-id: beneficiary-id }
                    (merge beneficiary-data { total-received: (+ total-received amount) })
                )

                (var-set contract-balance (- (var-get contract-balance) amount))

                (unwrap! (record-payment beneficiary-id amount "emergency")
                    ERR_PAYMENT_FAILED
                )

                (ok amount)
            )
            ERR_BENEFICIARY_NOT_FOUND
        )
    )
)

(define-public (withdraw-funds (amount uint))
    (begin
        (asserts! (is-eq tx-sender (var-get admin)) ERR_UNAUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= (var-get contract-balance) amount) ERR_INSUFFICIENT_FUNDS)

        (try! (as-contract (stx-transfer? amount tx-sender (var-get admin))))
        (var-set contract-balance (- (var-get contract-balance) amount))

        (ok amount)
    )
)
