;; title: heirloom_seed_preservation_registry
;; version: 1.0.0
;; summary: Smart contract for Heirloom Seed Preservation Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-map seeds
  { seed-id: uint }
  {
    variety: (string-ascii 100),
    origin: (string-ascii 100),
    custodian: principal,
    created-at: uint,
    last-verified-at: uint,
    germination-rate: uint,
    quantity-stored: uint,
    is-active: bool
  }
)

(define-map seed-history
  { seed-id: uint, event-index: uint }
  {
    event-type: (string-ascii 30),
    timestamp: uint,
    recorded-by: principal,
    notes: (string-ascii 200)
  }
)

(define-map custodian-registry
  { custodian: principal }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    registered-at: uint,
    total-varieties: uint,
    is-verified: bool
  }
)

(define-data-var next-seed-id uint u1)
(define-data-var total-seeds-registered uint u0)

(define-public (register-seed (variety (string-ascii 100)) (origin (string-ascii 100)) (germination-rate uint) (quantity uint))
  (let ((seed-id (var-get next-seed-id)))
    (if (or (> germination-rate u100) (is-eq quantity u0))
      (err ERR-INVALID-INPUT)
      (begin
        (map-set seeds
          { seed-id: seed-id }
          {
            variety: variety,
            origin: origin,
            custodian: tx-sender,
            created-at: burn-block-height,
            last-verified-at: burn-block-height,
            germination-rate: germination-rate,
            quantity-stored: quantity,
            is-active: true
          }
        )
        (map-set seed-history
          { seed-id: seed-id, event-index: u0 }
          {
            event-type: "REGISTERED",
            timestamp: burn-block-height,
            recorded-by: tx-sender,
            notes: "Initial registration"
          }
        )
        (var-set next-seed-id (+ seed-id u1))
        (var-set total-seeds-registered (+ (var-get total-seeds-registered) u1))
        (ok seed-id)
      )
    )
  )
)

(define-public (verify-seed (seed-id uint) (germination-rate uint))
  (match (map-get? seeds { seed-id: seed-id })
    seed-data
      (if (is-eq (get custodian seed-data) tx-sender)
        (begin
          (map-set seeds
            { seed-id: seed-id }
            (merge seed-data { last-verified-at: burn-block-height, germination-rate: germination-rate })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-seed-quantity (seed-id uint) (new-quantity uint))
  (match (map-get? seeds { seed-id: seed-id })
    seed-data
      (if (is-eq (get custodian seed-data) tx-sender)
        (begin
          (map-set seeds
            { seed-id: seed-id }
            (merge seed-data { quantity-stored: new-quantity })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-public (register-custodian (name (string-ascii 100)) (location (string-ascii 100)))
  (if (is-some (map-get? custodian-registry { custodian: tx-sender }))
    (err ERR-ALREADY-EXISTS)
    (begin
      (map-set custodian-registry
        { custodian: tx-sender }
        {
          name: name,
          location: location,
          registered-at: burn-block-height,
          total-varieties: u0,
          is-verified: false
        }
      )
      (ok true)
    )
  )
)

(define-public (deactivate-seed (seed-id uint))
  (match (map-get? seeds { seed-id: seed-id })
    seed-data
      (if (is-eq (get custodian seed-data) tx-sender)
        (begin
          (map-set seeds
            { seed-id: seed-id }
            (merge seed-data { is-active: false })
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-seed-details (seed-id uint))
  (map-get? seeds { seed-id: seed-id })
)

(define-read-only (get-custodian-info (custodian principal))
  (map-get? custodian-registry { custodian: custodian })
)

(define-read-only (get-total-seeds)
  (var-get total-seeds-registered)
)
