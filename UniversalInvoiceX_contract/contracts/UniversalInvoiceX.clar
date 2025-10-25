;; title: UniversalInvoiceX
;; version: 1.0.0
;; summary: Multi-industry invoice factoring marketplace where any business can tokenize invoices
;; description: This smart contract enables businesses to tokenize their invoices and sell them to investors
;;              at a discount for immediate liquidity. Supports multiple industries and automated settlements.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-discount (err u105))
(define-constant err-already-purchased (err u106))
(define-constant err-not-purchased (err u107))
(define-constant err-already-paid (err u108))
(define-constant err-invoice-expired (err u109))
(define-constant err-insufficient-funds (err u110))
(define-constant err-invalid-status (err u111))

;; Invoice status constants
(define-constant status-active u1)
(define-constant status-purchased u2)
(define-constant status-paid u3)
(define-constant status-defaulted u4)

;; data vars
;;
(define-data-var invoice-nonce uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (basis points: 250/10000)

;; data maps
;;

;; Invoice data structure
(define-map invoices
    uint ;; invoice-id
    {
        issuer: principal,
        debtor-name: (string-ascii 100),
        industry: (string-ascii 50),
        invoice-amount: uint,
        discount-rate: uint, ;; basis points (e.g., 500 = 5%)
        purchase-price: uint,
        due-date: uint, ;; block height
        status: uint,
        purchaser: (optional principal),
        created-at: uint, ;; block height
        purchased-at: (optional uint),
        paid-at: (optional uint),
        metadata-uri: (optional (string-ascii 256))
    }
)

;; Track invoices by issuer
(define-map issuer-invoices
    { issuer: principal, index: uint }
    uint ;; invoice-id
)

(define-map issuer-invoice-count
    principal
    uint
)

;; Track invoices by purchaser
(define-map purchaser-invoices
    { purchaser: principal, index: uint }
    uint ;; invoice-id
)

(define-map purchaser-invoice-count
    principal
    uint
)

;; Platform statistics
(define-map platform-stats
    (string-ascii 20)
    uint
)

;; public functions
;;

;; Create a new invoice
(define-public (create-invoice
    (debtor-name (string-ascii 100))
    (industry (string-ascii 50))
    (invoice-amount uint)
    (discount-rate uint)
    (due-date uint)
    (metadata-uri (optional (string-ascii 256))))
    (let
        (
            (invoice-id (+ (var-get invoice-nonce) u1))
            (issuer tx-sender)
            (purchase-price (calculate-purchase-price invoice-amount discount-rate))
            (issuer-count (default-to u0 (map-get? issuer-invoice-count issuer)))
        )
        ;; Validations
        (asserts! (> invoice-amount u0) err-invalid-amount)
        (asserts! (<= discount-rate u9000) err-invalid-discount) ;; max 90% discount
        (asserts! (> due-date stacks-block-height) err-invoice-expired)

        ;; Create invoice
        (map-set invoices invoice-id {
            issuer: issuer,
            debtor-name: debtor-name,
            industry: industry,
            invoice-amount: invoice-amount,
            discount-rate: discount-rate,
            purchase-price: purchase-price,
            due-date: due-date,
            status: status-active,
            purchaser: none,
            created-at: stacks-block-height,
            purchased-at: none,
            paid-at: none,
            metadata-uri: metadata-uri
        })

        ;; Update issuer tracking
        (map-set issuer-invoices { issuer: issuer, index: issuer-count } invoice-id)
        (map-set issuer-invoice-count issuer (+ issuer-count u1))

        ;; Update nonce
        (var-set invoice-nonce invoice-id)

        ;; Update platform stats
        (increment-stat "total-invoices")

        (ok invoice-id)
    )
)

;; Purchase an invoice
(define-public (purchase-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (purchaser tx-sender)
            (purchase-price (get purchase-price invoice))
            (issuer (get issuer invoice))
            (platform-fee (/ (* purchase-price (var-get platform-fee-percentage)) u10000))
            (issuer-payment (- purchase-price platform-fee))
            (purchaser-count (default-to u0 (map-get? purchaser-invoice-count purchaser)))
        )
        ;; Validations
        (asserts! (is-eq (get status invoice) status-active) err-invalid-status)
        (asserts! (> (get due-date invoice) stacks-block-height) err-invoice-expired)
        (asserts! (not (is-eq purchaser issuer)) err-unauthorized)

        ;; Transfer funds from purchaser to issuer (minus platform fee)
        (try! (stx-transfer? issuer-payment purchaser issuer))

        ;; Transfer platform fee to contract owner
        (try! (stx-transfer? platform-fee purchaser contract-owner))

        ;; Update invoice status
        (map-set invoices invoice-id (merge invoice {
            status: status-purchased,
            purchaser: (some purchaser),
            purchased-at: (some stacks-block-height)
        }))

        ;; Track purchaser's invoices
        (map-set purchaser-invoices { purchaser: purchaser, index: purchaser-count } invoice-id)
        (map-set purchaser-invoice-count purchaser (+ purchaser-count u1))

        ;; Update platform stats
        (increment-stat "total-purchased")
        (increment-stat-by "total-volume" purchase-price)

        (ok true)
    )
)

;; Mark invoice as paid (only purchaser can call this after receiving payment)
(define-public (mark-invoice-paid (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (purchaser (unwrap! (get purchaser invoice) err-not-purchased))
        )
        ;; Validations
        (asserts! (is-eq tx-sender purchaser) err-unauthorized)
        (asserts! (is-eq (get status invoice) status-purchased) err-invalid-status)

        ;; Update invoice status
        (map-set invoices invoice-id (merge invoice {
            status: status-paid,
            paid-at: (some stacks-block-height)
        }))

        ;; Update platform stats
        (increment-stat "total-paid")

        (ok true)
    )
)

;; Mark invoice as defaulted (only purchaser can call this after due date)
(define-public (mark-invoice-defaulted (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (purchaser (unwrap! (get purchaser invoice) err-not-purchased))
        )
        ;; Validations
        (asserts! (is-eq tx-sender purchaser) err-unauthorized)
        (asserts! (is-eq (get status invoice) status-purchased) err-invalid-status)
        (asserts! (> stacks-block-height (get due-date invoice)) err-invoice-expired)

        ;; Update invoice status
        (map-set invoices invoice-id (merge invoice {
            status: status-defaulted
        }))

        ;; Update platform stats
        (increment-stat "total-defaulted")

        (ok true)
    )
)

;; Update platform fee (owner only)
(define-public (set-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u1000) err-invalid-amount) ;; max 10%
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; read only functions
;;

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (unwrap! (map-get? invoices invoice-id) err-not-found))
)

;; Get invoice by issuer and index
(define-read-only (get-issuer-invoice (issuer principal) (index uint))
    (ok (unwrap! (map-get? issuer-invoices { issuer: issuer, index: index }) err-not-found))
)

;; Get invoice count for issuer
(define-read-only (get-issuer-invoice-count (issuer principal))
    (ok (default-to u0 (map-get? issuer-invoice-count issuer)))
)

;; Get invoice by purchaser and index
(define-read-only (get-purchaser-invoice (purchaser principal) (index uint))
    (ok (unwrap! (map-get? purchaser-invoices { purchaser: purchaser, index: index }) err-not-found))
)

;; Get invoice count for purchaser
(define-read-only (get-purchaser-invoice-count (purchaser principal))
    (ok (default-to u0 (map-get? purchaser-invoice-count purchaser)))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percentage))
)

;; Get current invoice nonce
(define-read-only (get-invoice-nonce)
    (ok (var-get invoice-nonce))
)

;; Get platform stat
(define-read-only (get-platform-stat (stat-name (string-ascii 20)))
    (ok (default-to u0 (map-get? platform-stats stat-name)))
)

;; Calculate purchase price based on discount
(define-read-only (calculate-purchase-price (invoice-amount uint) (discount-rate uint))
    (- invoice-amount (/ (* invoice-amount discount-rate) u10000))
)

;; Check if invoice is active and available for purchase
(define-read-only (is-invoice-available (invoice-id uint))
    (match (map-get? invoices invoice-id)
        invoice (ok (and
            (is-eq (get status invoice) status-active)
            (> (get due-date invoice) stacks-block-height)
        ))
        err-not-found
    )
)

;; private functions
;;

;; Increment platform statistic by 1
(define-private (increment-stat (stat-name (string-ascii 20)))
    (let
        (
            (current-value (default-to u0 (map-get? platform-stats stat-name)))
        )
        (map-set platform-stats stat-name (+ current-value u1))
    )
)

;; Increment platform statistic by specific amount
(define-private (increment-stat-by (stat-name (string-ascii 20)) (amount uint))
    (let
        (
            (current-value (default-to u0 (map-get? platform-stats stat-name)))
        )
        (map-set platform-stats stat-name (+ current-value amount))
    )
)
