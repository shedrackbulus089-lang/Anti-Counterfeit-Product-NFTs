(define-constant MAX_PER_CATEGORY u1000)
(define-constant ERR_DUPLICATE u1)
(define-constant ERR_FULL u2)

(define-map category-product-index
  {
    category: (string-ascii 32),
    product-id: uint,
  }
  { present: bool }
)

(define-map category-stats
  { category: (string-ascii 32) }
  { count: uint }
)

(define-read-only (get-category-size (category (string-ascii 32)))
  (match (map-get? category-stats { category: category })
    stats (get count stats)
    u0
  )
)

(define-read-only (is-indexed
    (category (string-ascii 32))
    (product-id uint)
  )
  (is-some (map-get? category-product-index {
    category: category,
    product-id: product-id,
  }))
)

(define-public (index-product
    (category (string-ascii 32))
    (product-id uint)
  )
  (let (
      (existing (map-get? category-product-index {
        category: category,
        product-id: product-id,
      }))
      (stats (map-get? category-stats { category: category }))
      (current-count (match stats
        s (get count s)
        u0
      ))
    )
    (if (is-some existing)
      (err ERR_DUPLICATE)
      (if (>= current-count MAX_PER_CATEGORY)
        (err ERR_FULL)
        (begin
          (map-set category-product-index {
            category: category,
            product-id: product-id,
          } { present: true }
          )
          (map-set category-stats { category: category } { count: (+ current-count u1) })
          (ok true)
        )
      )
    )
  )
)
