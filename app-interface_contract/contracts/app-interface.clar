;; title: app-interface
;; version: 1.0.0
;; summary: IP registry for mobile app user interface design and interaction patents
;; description: A smart contract for registering, managing, and transferring intellectual property
;;              rights for mobile application user interface designs and interaction patterns.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-invalid-patent (err u104))
(define-constant err-patent-expired (err u105))

;; data vars
(define-data-var patent-id-nonce uint u0)

;; data maps
;; Patent registry: stores patent details
(define-map patents
  { patent-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    patent-hash: (buff 32),
    registration-date: uint,
    expiration-date: uint,
    is-active: bool
  }
)

;; Owner to patents mapping: tracks all patents owned by a principal
(define-map owner-patents
  { owner: principal, patent-id: uint }
  { exists: bool }
)

;; Patent count per owner
(define-map owner-patent-count
  { owner: principal }
  { count: uint }
)

;; Patent transfer history
(define-map transfer-history
  { patent-id: uint, transfer-id: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint
  }
)

;; Transfer count per patent
(define-map patent-transfer-count
  { patent-id: uint }
  { count: uint }
)

;; public functions

;; Register a new patent
(define-public (register-patent
    (title (string-ascii 100))
    (description (string-utf8 500))
    (patent-hash (buff 32))
    (validity-period uint))
  (let
    (
      (new-patent-id (+ (var-get patent-id-nonce) u1))
      (current-block block-height)
      (expiration-block (+ current-block validity-period))
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-patent)
    (asserts! (> (len description) u0) err-invalid-patent)
    (asserts! (> validity-period u0) err-invalid-patent)

    ;; Create patent entry
    (map-set patents
      { patent-id: new-patent-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        patent-hash: patent-hash,
        registration-date: current-block,
        expiration-date: expiration-block,
        is-active: true
      }
    )

    ;; Update owner-patents mapping
    (map-set owner-patents
      { owner: tx-sender, patent-id: new-patent-id }
      { exists: true }
    )

    ;; Update owner patent count
    (map-set owner-patent-count
      { owner: tx-sender }
      { count: (+ (get-owner-patent-count tx-sender) u1) }
    )

    ;; Initialize transfer count
    (map-set patent-transfer-count
      { patent-id: new-patent-id }
      { count: u0 }
    )

    ;; Increment nonce
    (var-set patent-id-nonce new-patent-id)

    (ok new-patent-id)
  )
)

;; Transfer patent ownership
(define-public (transfer-patent (patent-id uint) (new-owner principal))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent))
      (transfer-count (get-patent-transfer-count patent-id))
      (new-transfer-id (+ transfer-count u1))
    )
    ;; Verify caller is current owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)

    ;; Verify patent is active
    (asserts! (get is-active patent) err-invalid-patent)

    ;; Verify patent hasn't expired
    (asserts! (< block-height (get expiration-date patent)) err-patent-expired)

    ;; Update patent owner
    (map-set patents
      { patent-id: patent-id }
      (merge patent { owner: new-owner })
    )

    ;; Remove from old owner's patents
    (map-delete owner-patents { owner: current-owner, patent-id: patent-id })

    ;; Decrease old owner's count
    (map-set owner-patent-count
      { owner: current-owner }
      { count: (- (get-owner-patent-count current-owner) u1) }
    )

    ;; Add to new owner's patents
    (map-set owner-patents
      { owner: new-owner, patent-id: patent-id }
      { exists: true }
    )

    ;; Increase new owner's count
    (map-set owner-patent-count
      { owner: new-owner }
      { count: (+ (get-owner-patent-count new-owner) u1) }
    )

    ;; Record transfer history
    (map-set transfer-history
      { patent-id: patent-id, transfer-id: new-transfer-id }
      {
        from: current-owner,
        to: new-owner,
        timestamp: block-height
      }
    )

    ;; Update transfer count
    (map-set patent-transfer-count
      { patent-id: patent-id }
      { count: new-transfer-id }
    )

    (ok true)
  )
)

;; Deactivate a patent (owner only)
(define-public (deactivate-patent (patent-id uint))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent))
    )
    ;; Verify caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)

    ;; Update patent status
    (map-set patents
      { patent-id: patent-id }
      (merge patent { is-active: false })
    )

    (ok true)
  )
)

;; Reactivate a patent (owner only, if not expired)
(define-public (reactivate-patent (patent-id uint))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent))
    )
    ;; Verify caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)

    ;; Verify patent hasn't expired
    (asserts! (< block-height (get expiration-date patent)) err-patent-expired)

    ;; Update patent status
    (map-set patents
      { patent-id: patent-id }
      (merge patent { is-active: true })
    )

    (ok true)
  )
)

;; Extend patent expiration (owner only)
(define-public (extend-patent (patent-id uint) (additional-blocks uint))
  (let
    (
      (patent (unwrap! (map-get? patents { patent-id: patent-id }) err-not-found))
      (current-owner (get owner patent))
      (current-expiration (get expiration-date patent))
      (new-expiration (+ current-expiration additional-blocks))
    )
    ;; Verify caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)

    ;; Verify additional blocks is valid
    (asserts! (> additional-blocks u0) err-invalid-patent)

    ;; Update expiration date
    (map-set patents
      { patent-id: patent-id }
      (merge patent { expiration-date: new-expiration })
    )

    (ok new-expiration)
  )
)

;; read only functions

;; Get patent details
(define-read-only (get-patent (patent-id uint))
  (ok (map-get? patents { patent-id: patent-id }))
)

;; Get current patent ID nonce
(define-read-only (get-patent-nonce)
  (ok (var-get patent-id-nonce))
)

;; Check if a principal owns a specific patent
(define-read-only (is-patent-owner (patent-id uint) (owner principal))
  (match (map-get? patents { patent-id: patent-id })
    patent (ok (is-eq (get owner patent) owner))
    (ok false)
  )
)

;; Get owner's patent count
(define-read-only (get-owner-patent-count (owner principal))
  (default-to u0
    (get count (map-get? owner-patent-count { owner: owner }))
  )
)

;; Check if owner has a specific patent
(define-read-only (has-patent (owner principal) (patent-id uint))
  (default-to false
    (get exists (map-get? owner-patents { owner: owner, patent-id: patent-id }))
  )
)

;; Get patent transfer count
(define-read-only (get-patent-transfer-count (patent-id uint))
  (default-to u0
    (get count (map-get? patent-transfer-count { patent-id: patent-id }))
  )
)

;; Get specific transfer record
(define-read-only (get-transfer-record (patent-id uint) (transfer-id uint))
  (ok (map-get? transfer-history { patent-id: patent-id, transfer-id: transfer-id }))
)

;; Check if patent is active and valid
(define-read-only (is-patent-valid (patent-id uint))
  (match (map-get? patents { patent-id: patent-id })
    patent (ok (and
      (get is-active patent)
      (< block-height (get expiration-date patent))
    ))
    (ok false)
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)
