(define-non-fungible-token anti-counterfeit-product uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-manufacturer-not-authorized (err u102))
(define-constant err-product-already-exists (err u103))
(define-constant err-product-not-found (err u104))
(define-constant err-invalid-product-id (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-manufacturer-already-authorized (err u107))
(define-constant err-manufacturer-not-found (err u108))
(define-constant err-warranty-already-set (err u109))
(define-constant err-invalid-warranty-period (err u110))
(define-constant err-metadata-frozen (err u111))
(define-constant err-metadata-not-found (err u112))

(define-data-var next-product-id uint u1)

(define-map authorized-manufacturers
    principal
    bool
)

(define-map product-metadata
    uint
    {
        manufacturer: principal,
        product-name: (string-ascii 100),
        serial-number: (string-ascii 50),
        manufacturing-date: uint,
        category: (string-ascii 50),
        description: (string-ascii 200),
        verified: bool,
    }
)

(define-map product-history
    uint
    {
        created-at: uint,
        last-transfer: uint,
        transfer-count: uint,
    }
)

(define-map manufacturer-info
    principal
    {
        company-name: (string-ascii 100),
        authorized-at: uint,
        products-count: uint,
    }
)

(define-map product-warranty
    uint
    {
        warranty-period-blocks: uint,
        warranty-start: uint,
        warranty-terms: (string-ascii 200),
    }
)

(define-map token-metadata
    uint
    {
        uri: (string-ascii 200),
        content-hash: (buff 32),
        frozen: bool,
    }
)

(define-public (authorize-manufacturer
        (manufacturer principal)
        (company-name (string-ascii 100))
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? authorized-manufacturers manufacturer))
            err-manufacturer-already-authorized
        )
        (map-set authorized-manufacturers manufacturer true)
        (map-set manufacturer-info manufacturer {
            company-name: company-name,
            authorized-at: stacks-block-height,
            products-count: u0,
        })
        (ok true)
    )
)

(define-public (revoke-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? authorized-manufacturers manufacturer))
            err-manufacturer-not-found
        )
        (map-delete authorized-manufacturers manufacturer)
        (map-delete manufacturer-info manufacturer)
        (ok true)
    )
)

(define-public (set-product-warranty
        (product-id uint)
        (warranty-period-blocks uint)
        (warranty-terms (string-ascii 200))
    )
    (let (
            (product-data (unwrap! (map-get? product-metadata product-id) err-product-not-found))
            (manufacturer (get manufacturer product-data))
        )
        (asserts! (is-eq tx-sender manufacturer) err-manufacturer-not-authorized)
        (asserts! (> warranty-period-blocks u0) err-invalid-warranty-period)
        (asserts! (is-none (map-get? product-warranty product-id))
            err-warranty-already-set
        )
        (map-set product-warranty product-id {
            warranty-period-blocks: warranty-period-blocks,
            warranty-start: stacks-block-height,
            warranty-terms: warranty-terms,
        })
        (ok true)
    )
)

(define-public (mint-product
        (to principal)
        (product-name (string-ascii 100))
        (serial-number (string-ascii 50))
        (category (string-ascii 50))
        (description (string-ascii 200))
    )
    (let (
            (current-id (var-get next-product-id))
            (current-block stacks-block-height)
        )
        (asserts!
            (default-to false (map-get? authorized-manufacturers tx-sender))
            err-manufacturer-not-authorized
        )
        (try! (nft-mint? anti-counterfeit-product current-id to))
        (map-set product-metadata current-id {
            manufacturer: tx-sender,
            product-name: product-name,
            serial-number: serial-number,
            manufacturing-date: current-block,
            category: category,
            description: description,
            verified: true,
        })
        (map-set product-history current-id {
            created-at: current-block,
            last-transfer: current-block,
            transfer-count: u0,
        })
        (match (map-get? manufacturer-info tx-sender)
            manufacturer-data (begin
                (map-set manufacturer-info tx-sender
                    (merge manufacturer-data { products-count: (+ (get products-count manufacturer-data) u1) })
                )
                true
            )
            false
        )
        (var-set next-product-id (+ current-id u1))
        (ok current-id)
    )
)

(define-public (transfer-product
        (product-id uint)
        (to principal)
    )
    (let (
            (current-owner (unwrap! (nft-get-owner? anti-counterfeit-product product-id)
                err-product-not-found
            ))
            (current-block stacks-block-height)
        )
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        (try! (nft-transfer? anti-counterfeit-product product-id tx-sender to))
        (match (map-get? product-history product-id)
            history-data (begin
                (map-set product-history product-id
                    (merge history-data {
                        last-transfer: current-block,
                        transfer-count: (+ (get transfer-count history-data) u1),
                    })
                )
                true
            )
            false
        )
        (ok true)
    )
)

(define-public (verify-product (product-id uint))
    (let (
            (product-data (unwrap! (map-get? product-metadata product-id) err-product-not-found))
            (manufacturer (get manufacturer product-data))
        )
        (ok {
            is-authentic: (and
                (get verified product-data)
                (default-to false
                    (map-get? authorized-manufacturers manufacturer)
                )
            ),
            manufacturer: manufacturer,
            product-name: (get product-name product-data),
            serial-number: (get serial-number product-data),
            manufacturing-date: (get manufacturing-date product-data),
        })
    )
)

(define-public (update-product-verification
        (product-id uint)
        (verified bool)
    )
    (let (
            (product-data (unwrap! (map-get? product-metadata product-id) err-product-not-found))
            (manufacturer (get manufacturer product-data))
        )
        (asserts!
            (or
                (is-eq tx-sender contract-owner)
                (is-eq tx-sender manufacturer)
            )
            err-owner-only
        )
        (map-set product-metadata product-id
            (merge product-data { verified: verified })
        )
        (ok true)
    )
)

(define-public (burn-product (product-id uint))
    (let ((current-owner (unwrap! (nft-get-owner? anti-counterfeit-product product-id)
            err-product-not-found
        )))
        (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
        (try! (nft-burn? anti-counterfeit-product product-id current-owner))
        (map-delete product-metadata product-id)
        (map-delete product-history product-id)
        (map-delete product-warranty product-id)
        (map-delete token-metadata product-id)
        (ok true)
    )
)

(define-public (set-token-metadata
        (product-id uint)
        (uri (string-ascii 200))
        (content-hash (buff 32))
    )
    (let (
            (owner (unwrap! (nft-get-owner? anti-counterfeit-product product-id)
                err-product-not-found
            ))
            (pmeta (unwrap! (map-get? product-metadata product-id) err-product-not-found))
            (manufacturer (get manufacturer pmeta))
        )
        (asserts!
            (or
                (is-eq tx-sender manufacturer)
                (is-eq tx-sender owner)
                (is-eq tx-sender contract-owner)
            )
            err-owner-only
        )
        (match (map-get? token-metadata product-id)
            existing (begin
                (asserts! (not (get frozen existing)) err-metadata-frozen)
                (map-set token-metadata product-id {
                    uri: uri,
                    content-hash: content-hash,
                    frozen: (get frozen existing),
                })
                (ok true)
            )
            (begin
                (map-set token-metadata product-id {
                    uri: uri,
                    content-hash: content-hash,
                    frozen: false,
                })
                (ok true)
            )
        )
    )
)

(define-public (freeze-token-metadata (product-id uint))
    (let (
            (owner (unwrap! (nft-get-owner? anti-counterfeit-product product-id)
                err-product-not-found
            ))
            (pmeta (unwrap! (map-get? product-metadata product-id) err-product-not-found))
            (manufacturer (get manufacturer pmeta))
            (md (unwrap! (map-get? token-metadata product-id) err-metadata-not-found))
        )
        (asserts!
            (or
                (is-eq tx-sender manufacturer)
                (is-eq tx-sender owner)
                (is-eq tx-sender contract-owner)
            )
            err-owner-only
        )
        (if (get frozen md)
            (ok true)
            (begin
                (map-set token-metadata product-id (merge md { frozen: true }))
                (ok true)
            )
        )
    )
)

(define-read-only (get-product-metadata (product-id uint))
    (map-get? product-metadata product-id)
)

(define-read-only (get-product-history (product-id uint))
    (map-get? product-history product-id)
)

(define-read-only (get-product-owner (product-id uint))
    (nft-get-owner? anti-counterfeit-product product-id)
)

(define-read-only (is-manufacturer-authorized (manufacturer principal))
    (default-to false (map-get? authorized-manufacturers manufacturer))
)

(define-read-only (get-manufacturer-info (manufacturer principal))
    (map-get? manufacturer-info manufacturer)
)

(define-read-only (get-last-product-id)
    (- (var-get next-product-id) u1)
)

(define-read-only (get-contract-info)
    {
        contract-owner: contract-owner,
        total-products: (- (var-get next-product-id) u1),
        current-block: stacks-block-height,
    }
)

(define-read-only (get-product-authenticity (product-id uint))
    (match (map-get? product-metadata product-id)
        product-data (let (
                (manufacturer (get manufacturer product-data))
                (is-verified (get verified product-data))
                (is-manufacturer-auth (default-to false
                    (map-get? authorized-manufacturers manufacturer)
                ))
            )
            (ok {
                authentic: (and is-verified is-manufacturer-auth),
                verified: is-verified,
                manufacturer-authorized: is-manufacturer-auth,
                product-name: (get product-name product-data),
                serial-number: (get serial-number product-data),
            })
        )
        err-product-not-found
    )
)

(define-read-only (search-products-by-manufacturer (manufacturer principal))
    (ok (map-get? manufacturer-info manufacturer))
)

(define-read-only (get-product-chain-of-custody (product-id uint))
    (match (map-get? product-history product-id)
        history-data (match (map-get? product-metadata product-id)
            metadata (ok {
                product-id: product-id,
                manufacturer: (get manufacturer metadata),
                created-at: (get created-at history-data),
                last-transfer: (get last-transfer history-data),
                transfer-count: (get transfer-count history-data),
                current-owner: (nft-get-owner? anti-counterfeit-product product-id),
            })
            err-product-not-found
        )
        err-product-not-found
    )
)

(define-public (batch-verify-products (product-ids (list 10 uint)))
    (ok (map get-product-authenticity product-ids))
)

(define-read-only (get-products-by-category (category (string-ascii 50)))
    (ok "Category search not implemented in this version")
)

(define-read-only (get-manufacturer-products-count (manufacturer principal))
    (match (map-get? manufacturer-info manufacturer)
        info (ok (get products-count info))
        err-manufacturer-not-found
    )
)

(define-public (emergency-halt (product-id uint))
    (let ((product-data (unwrap! (map-get? product-metadata product-id) err-product-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set product-metadata product-id
            (merge product-data { verified: false })
        )
        (ok true)
    )
)

(define-read-only (get-total-supply)
    (- (var-get next-product-id) u1)
)

(define-read-only (get-token-metadata (product-id uint))
    (map-get? token-metadata product-id)
)

(define-read-only (get-token-uri (product-id uint))
    (match (map-get? token-metadata product-id)
        md (ok (some (get uri md)))
        (ok none)
    )
)

(define-read-only (get-product-warranty (product-id uint))
    (map-get? product-warranty product-id)
)

(define-read-only (check-warranty-status (product-id uint))
    (match (map-get? product-warranty product-id)
        warranty-data (let (
                (warranty-start (get warranty-start warranty-data))
                (warranty-period (get warranty-period-blocks warranty-data))
                (warranty-end (+ warranty-start warranty-period))
                (current-block stacks-block-height)
            )
            (ok {
                has-warranty: true,
                is-active: (<= current-block warranty-end),
                warranty-start: warranty-start,
                warranty-end: warranty-end,
                blocks-remaining: (if (<= current-block warranty-end)
                    (- warranty-end current-block)
                    u0
                ),
                warranty-terms: (get warranty-terms warranty-data),
            })
        )
        (ok {
            has-warranty: false,
            is-active: false,
            warranty-start: u0,
            warranty-end: u0,
            blocks-remaining: u0,
            warranty-terms: "",
        })
    )
)

(define-read-only (get-warranty-expiration (product-id uint))
    (match (map-get? product-warranty product-id)
        warranty-data (ok (+ (get warranty-start warranty-data)
            (get warranty-period-blocks warranty-data)
        ))
        err-product-not-found
    )
)
