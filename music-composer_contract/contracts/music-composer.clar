
;; title: music-composer
;; version: 1.0.0
;; summary: IP registry smart contract for music composition ownership and royalty distribution
;; description: This contract manages music composition ownership, tracks royalty splits, and handles IP transfers

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-percentage (err u104))
(define-constant err-invalid-recipient (err u105))

;; data vars
(define-data-var next-composition-id uint u1)

;; data maps
;; Main composition registry
(define-map compositions
  { composition-id: uint }
  {
    title: (string-ascii 100),
    creator: principal,
    created-at: uint,
    metadata-uri: (optional (string-ascii 200))
  }
)

;; Ownership tracking - supports multiple owners with percentage splits
(define-map composition-ownership
  { composition-id: uint, owner: principal }
  { percentage: uint }
)

;; Track all owners for a composition
(define-map composition-owners
  { composition-id: uint }
  { owners: (list 10 principal) }
)

;; Royalty distribution settings
(define-map royalty-settings
  { composition-id: uint }
  {
    total-earned: uint,
    last-distribution: uint,
    is-active: bool
  }
)

;; Individual royalty balances
(define-map royalty-balances
  { composition-id: uint, recipient: principal }
  { balance: uint }
)

;; public functions

;; Register a new music composition
(define-public (register-composition (title (string-ascii 100)) (metadata-uri (optional (string-ascii 200))))
  (let
    (
      (composition-id (var-get next-composition-id))
    )
    (map-set compositions
      { composition-id: composition-id }
      {
        title: title,
        creator: tx-sender,
        created-at: block-height,
        metadata-uri: metadata-uri
      }
    )

    ;; Set initial ownership to 100% for creator
    (map-set composition-ownership
      { composition-id: composition-id, owner: tx-sender }
      { percentage: u100 }
    )

    (map-set composition-owners
      { composition-id: composition-id }
      { owners: (list tx-sender) }
    )

    ;; Initialize royalty settings
    (map-set royalty-settings
      { composition-id: composition-id }
      {
        total-earned: u0,
        last-distribution: block-height,
        is-active: true
      }
    )

    ;; Increment composition ID counter
    (var-set next-composition-id (+ composition-id u1))

    (ok composition-id)
  )
)

;; Transfer ownership percentage to another party
(define-public (transfer-ownership (composition-id uint) (to principal) (percentage uint))
  (let
    (
      (sender-ownership (unwrap! (map-get? composition-ownership { composition-id: composition-id, owner: tx-sender }) err-unauthorized))
      (sender-percentage (get percentage sender-ownership))
    )
    ;; Verify sender owns enough percentage
    (asserts! (>= sender-percentage percentage) err-unauthorized)

    ;; Verify valid percentage (1-100)
    (asserts! (and (> percentage u0) (<= percentage u100)) err-invalid-percentage)

    ;; Update sender's ownership
    (if (is-eq sender-percentage percentage)
      ;; Remove sender completely if transferring all ownership
      (map-delete composition-ownership { composition-id: composition-id, owner: tx-sender })
      ;; Reduce sender's percentage
      (map-set composition-ownership
        { composition-id: composition-id, owner: tx-sender }
        { percentage: (- sender-percentage percentage) }
      )
    )

    ;; Add or update recipient's ownership
    (let
      (
        (existing-ownership (map-get? composition-ownership { composition-id: composition-id, owner: to }))
      )
      (if (is-some existing-ownership)
        ;; Add to existing ownership
        (map-set composition-ownership
          { composition-id: composition-id, owner: to }
          { percentage: (+ (get percentage (unwrap-panic existing-ownership)) percentage) }
        )
        ;; Create new ownership entry
        (begin
          (map-set composition-ownership
            { composition-id: composition-id, owner: to }
            { percentage: percentage }
          )
          ;; Add to owners list (if not already present)
          (let
            (
              (current-owners (unwrap! (map-get? composition-owners { composition-id: composition-id }) err-not-found))
            )
            (map-set composition-owners
              { composition-id: composition-id }
              { owners: (unwrap! (as-max-len? (append (get owners current-owners) to) u10) err-invalid-recipient) }
            )
          )
        )
      )
    )

    (ok true)
  )
)

;; Distribute royalties to a composition
(define-public (distribute-royalties (composition-id uint) (amount uint))
  (let
    (
      (composition (unwrap! (map-get? compositions { composition-id: composition-id }) err-not-found))
      (owners-data (unwrap! (map-get? composition-owners { composition-id: composition-id }) err-not-found))
      (owners (get owners owners-data))
    )
    ;; Update total earned
    (let
      (
        (current-settings (unwrap! (map-get? royalty-settings { composition-id: composition-id }) err-not-found))
      )
      (map-set royalty-settings
        { composition-id: composition-id }
        {
          total-earned: (+ (get total-earned current-settings) amount),
          last-distribution: block-height,
          is-active: (get is-active current-settings)
        }
      )
    )

    ;; Distribute to each owner based on their percentage
    (ok (fold distribute-to-owner owners { composition-id: composition-id, amount: amount, success: true }))
  )
)

;; Withdraw accumulated royalties
(define-public (withdraw-royalties (composition-id uint))
  (let
    (
      (balance-data (map-get? royalty-balances { composition-id: composition-id, recipient: tx-sender }))
      (balance (if (is-some balance-data) (get balance (unwrap-panic balance-data)) u0))
    )
    (asserts! (> balance u0) err-not-found)

    ;; Reset balance to 0
    (map-set royalty-balances
      { composition-id: composition-id, recipient: tx-sender }
      { balance: u0 }
    )

    ;; In a real implementation, this would transfer STX or other tokens
    ;; For this example, we just return the amount that would be withdrawn
    (ok balance)
  )
)

;; read only functions

;; Get composition details
(define-read-only (get-composition (composition-id uint))
  (map-get? compositions { composition-id: composition-id })
)

;; Get ownership percentage for a specific owner
(define-read-only (get-ownership (composition-id uint) (owner principal))
  (map-get? composition-ownership { composition-id: composition-id, owner: owner })
)

;; Get all owners of a composition
(define-read-only (get-composition-owners (composition-id uint))
  (map-get? composition-owners { composition-id: composition-id })
)

;; Get royalty settings
(define-read-only (get-royalty-settings (composition-id uint))
  (map-get? royalty-settings { composition-id: composition-id })
)

;; Get royalty balance for a recipient
(define-read-only (get-royalty-balance (composition-id uint) (recipient principal))
  (default-to u0
    (get balance
      (map-get? royalty-balances { composition-id: composition-id, recipient: recipient })
    )
  )
)

;; Get next composition ID
(define-read-only (get-next-composition-id)
  (var-get next-composition-id)
)

;; private functions

;; Helper function to distribute royalties to individual owners
(define-private (distribute-to-owner (owner principal) (data { composition-id: uint, amount: uint, success: bool }))
  (let
    (
      (composition-id (get composition-id data))
      (total-amount (get amount data))
      (ownership-data (map-get? composition-ownership { composition-id: composition-id, owner: owner }))
    )
    (if (is-some ownership-data)
      (let
        (
          (percentage (get percentage (unwrap-panic ownership-data)))
          (owner-share (/ (* total-amount percentage) u100))
          (current-balance (get-royalty-balance composition-id owner))
        )
        (map-set royalty-balances
          { composition-id: composition-id, recipient: owner }
          { balance: (+ current-balance owner-share) }
        )
        { composition-id: composition-id, amount: total-amount, success: true }
      )
      data
    )
  )
)
