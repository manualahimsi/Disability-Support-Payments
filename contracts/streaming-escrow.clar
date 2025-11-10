(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_PARAMS (err u201))
(define-constant ERR_STREAM_NOT_FOUND (err u202))
(define-constant ERR_STREAM_PAUSED (err u203))
(define-constant ERR_STREAM_CANCELLED (err u204))
(define-constant ERR_NO_FUNDS_AVAILABLE (err u205))
(define-constant ERR_TRANSFER_FAILED (err u206))

(define-data-var next-stream-id uint u1)

(define-map streams
    { stream-id: uint }
    {
        sender: principal,
        recipient: principal,
        rate-per-block: uint,
        start-height: uint,
        end-height: uint,
        withdrawn: uint,
        paused: bool,
        cancelled: bool,
    }
)

(define-read-only (get-stream (stream-id uint))
    (map-get? streams { stream-id: stream-id })
)

(define-read-only (available-to-withdraw (stream-id uint))
    (match (get-stream stream-id)
        stream-data (let (
                (current-height stacks-block-height)
                (start (get start-height stream-data))
                (end (get end-height stream-data))
                (rate (get rate-per-block stream-data))
                (withdrawn (get withdrawn stream-data))
                (paused (get paused stream-data))
                (cancelled (get cancelled stream-data))
                (effective-height (if (<= current-height end)
                    current-height
                    end
                ))
                (elapsed (if (>= effective-height start)
                    (- effective-height start)
                    u0
                ))
                (total-accrued (* elapsed rate))
                (available (if (>= total-accrued withdrawn)
                    (- total-accrued withdrawn)
                    u0
                ))
            )
            (if (or paused cancelled)
                u0
                available
            )
        )
        u0
    )
)

(define-public (create-stream
        (recipient principal)
        (rate-per-block uint)
        (duration-blocks uint)
    )
    (let (
            (stream-id (var-get next-stream-id))
            (start-height stacks-block-height)
            (end-height (+ start-height duration-blocks))
            (total-amount (* rate-per-block duration-blocks))
        )
        (asserts! (is-standard recipient) ERR_INVALID_PARAMS)
        (asserts! (> rate-per-block u0) ERR_INVALID_PARAMS)
        (asserts! (> duration-blocks u0) ERR_INVALID_PARAMS)

        (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))

        (map-set streams { stream-id: stream-id } {
            sender: tx-sender,
            recipient: recipient,
            rate-per-block: rate-per-block,
            start-height: start-height,
            end-height: end-height,
            withdrawn: u0,
            paused: false,
            cancelled: false,
        })

        (var-set next-stream-id (+ stream-id u1))

        (print {
            event: "stream-created",
            stream-id: stream-id,
            sender: tx-sender,
            recipient: recipient,
            rate-per-block: rate-per-block,
            duration-blocks: duration-blocks,
            total-amount: total-amount,
        })

        (ok stream-id)
    )
)

(define-public (withdraw (stream-id uint))
    (match (get-stream stream-id)
        stream-data (let (
                (recipient (get recipient stream-data))
                (withdrawn (get withdrawn stream-data))
                (paused (get paused stream-data))
                (cancelled (get cancelled stream-data))
                (available (available-to-withdraw stream-id))
            )
            (asserts! (is-eq tx-sender recipient) ERR_UNAUTHORIZED)
            (asserts! (not paused) ERR_STREAM_PAUSED)
            (asserts! (not cancelled) ERR_STREAM_CANCELLED)
            (asserts! (> available u0) ERR_NO_FUNDS_AVAILABLE)

            (try! (as-contract (stx-transfer? available tx-sender recipient)))

            (map-set streams { stream-id: stream-id }
                (merge stream-data { withdrawn: (+ withdrawn available) })
            )

            (print {
                event: "withdrawn",
                stream-id: stream-id,
                recipient: recipient,
                amount: available,
            })

            (ok available)
        )
        ERR_STREAM_NOT_FOUND
    )
)

(define-public (pause-stream (stream-id uint))
    (match (get-stream stream-id)
        stream-data (let (
                (sender (get sender stream-data))
                (paused (get paused stream-data))
                (cancelled (get cancelled stream-data))
            )
            (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
            (asserts! (not cancelled) ERR_STREAM_CANCELLED)
            (asserts! (not paused) ERR_INVALID_PARAMS)

            (map-set streams { stream-id: stream-id }
                (merge stream-data { paused: true })
            )

            (print {
                event: "stream-paused",
                stream-id: stream-id,
                sender: sender,
            })

            (ok true)
        )
        ERR_STREAM_NOT_FOUND
    )
)

(define-public (resume-stream (stream-id uint))
    (match (get-stream stream-id)
        stream-data (let (
                (sender (get sender stream-data))
                (paused (get paused stream-data))
                (cancelled (get cancelled stream-data))
            )
            (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
            (asserts! (not cancelled) ERR_STREAM_CANCELLED)
            (asserts! paused ERR_INVALID_PARAMS)

            (map-set streams { stream-id: stream-id }
                (merge stream-data { paused: false })
            )

            (print {
                event: "stream-resumed",
                stream-id: stream-id,
                sender: sender,
            })

            (ok true)
        )
        ERR_STREAM_NOT_FOUND
    )
)

(define-public (cancel-stream (stream-id uint))
    (match (get-stream stream-id)
        stream-data (let (
                (sender (get sender stream-data))
                (recipient (get recipient stream-data))
                (cancelled (get cancelled stream-data))
                (rate (get rate-per-block stream-data))
                (start (get start-height stream-data))
                (end (get end-height stream-data))
                (withdrawn (get withdrawn stream-data))
                (current-height stacks-block-height)
                (effective-height (if (<= current-height end)
                    current-height
                    end
                ))
                (elapsed (if (>= effective-height start)
                    (- effective-height start)
                    u0
                ))
                (total-accrued (* elapsed rate))
                (available-recipient (if (>= total-accrued withdrawn)
                    (- total-accrued withdrawn)
                    u0
                ))
                (total-funded (* rate (- end start)))
                (refund-sender (if (>= total-funded total-accrued)
                    (- total-funded total-accrued)
                    u0
                ))
            )
            (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
            (asserts! (not cancelled) ERR_STREAM_CANCELLED)

            (if (> available-recipient u0)
                (try! (as-contract (stx-transfer? available-recipient tx-sender recipient)))
                true
            )

            (if (> refund-sender u0)
                (try! (as-contract (stx-transfer? refund-sender tx-sender sender)))
                true
            )

            (map-set streams { stream-id: stream-id }
                (merge stream-data {
                    cancelled: true,
                    withdrawn: (+ withdrawn available-recipient),
                })
            )

            (print {
                event: "stream-cancelled",
                stream-id: stream-id,
                sender: sender,
                recipient-paid: available-recipient,
                sender-refunded: refund-sender,
            })

            (ok {
                recipient-paid: available-recipient,
                sender-refunded: refund-sender,
            })
        )
        ERR_STREAM_NOT_FOUND
    )
)
