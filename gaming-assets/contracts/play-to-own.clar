;; Play-to-Own Gaming Assets Smart Contract
;; A comprehensive system for gaming asset ownership, trading, and rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-not-for-sale (err u106))
(define-constant err-self-transfer (err u107))
(define-constant err-asset-locked (err u108))
(define-constant err-invalid-royalty (err u109))
(define-constant err-cooldown-active (err u110))
(define-constant err-invalid-input (err u111))

;; Data Variables
(define-data-var asset-id-nonce uint u0)
(define-data-var marketplace-fee uint u250)
(define-data-var platform-paused bool false)

;; Data Maps
(define-map assets
  { asset-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    asset-type: (string-ascii 20),
    rarity: (string-ascii 10),
    power-level: uint,
    created-at: uint,
    metadata-uri: (string-ascii 256),
    locked: bool,
    royalty-percent: uint,
    creator: principal
  }
)

(define-map asset-listings
  { asset-id: uint }
  { price: uint, seller: principal, listed-at: uint }
)

(define-map user-balances
  { user: principal }
  { balance: uint }
)

(define-map user-stats
  { user: principal }
  {
    total-assets: uint,
    total-earned: uint,
    total-spent: uint,
    achievements: uint,
    last-reward-claim: uint
  }
)

(define-map asset-rental
  { asset-id: uint }
  {
    renter: principal,
    rental-end: uint,
    rental-price: uint
  }
)

(define-map achievement-rewards
  { achievement-id: uint }
  { reward-amount: uint, required-assets: uint }
)

;; Read-only functions
(define-read-only (get-asset (asset-id uint))
  (map-get? assets { asset-id: asset-id })
)

(define-read-only (get-asset-owner (asset-id uint))
  (match (map-get? assets { asset-id: asset-id })
    asset (ok (get owner asset))
    err-not-found
  )
)

(define-read-only (get-listing (asset-id uint))
  (map-get? asset-listings { asset-id: asset-id })
)

(define-read-only (get-user-balance (user principal))
  (default-to { balance: u0 }
    (map-get? user-balances { user: user })
  )
)

(define-read-only (get-user-stats (user principal))
  (default-to 
    { total-assets: u0, total-earned: u0, total-spent: u0, achievements: u0, last-reward-claim: u0 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-marketplace-fee)
  (ok (var-get marketplace-fee))
)

(define-read-only (is-platform-paused)
  (ok (var-get platform-paused))
)

(define-read-only (get-rental-info (asset-id uint))
  (map-get? asset-rental { asset-id: asset-id })
)

;; Private functions
(define-private (is-asset-owner (asset-id uint) (user principal))
  (match (map-get? assets { asset-id: asset-id })
    asset (is-eq (get owner asset) user)
    false
  )
)

(define-private (calculate-fee (amount uint) (fee-basis-points uint))
  (/ (* amount fee-basis-points) u10000)
)

(define-private (update-user-stats (user principal) (earned uint) (spent uint) (assets-delta int))
  (let (
    (current-stats (get-user-stats user))
    (new-total-assets (if (>= assets-delta 0)
                        (+ (get total-assets current-stats) (to-uint assets-delta))
                        (- (get total-assets current-stats) (to-uint (* assets-delta -1)))))
  )
    (map-set user-stats { user: user }
      {
        total-assets: new-total-assets,
        total-earned: (+ (get total-earned current-stats) earned),
        total-spent: (+ (get total-spent current-stats) spent),
        achievements: (get achievements current-stats),
        last-reward-claim: (get last-reward-claim current-stats)
      }
    )
  )
)

(define-private (validate-string-input (input (string-ascii 256)))
  (> (len input) u0)
)

;; Public functions
(define-public (mint-asset 
  (name (string-ascii 50))
  (asset-type (string-ascii 20))
  (rarity (string-ascii 10))
  (power-level uint)
  (metadata-uri (string-ascii 256))
  (royalty-percent uint)
)
  (let (
    (new-asset-id (+ (var-get asset-id-nonce) u1))
    (validated-name name)
    (validated-type asset-type)
    (validated-rarity rarity)
    (validated-power power-level)
    (validated-uri metadata-uri)
    (validated-royalty royalty-percent)
  )
    (asserts! (not (var-get platform-paused)) (err u999))
    (asserts! (> (len validated-name) u0) err-invalid-input)
    (asserts! (> (len validated-type) u0) err-invalid-input)
    (asserts! (> (len validated-rarity) u0) err-invalid-input)
    (asserts! (> (len validated-uri) u0) err-invalid-input)
    (asserts! (<= validated-power u1000000) err-invalid-input)
    (asserts! (<= validated-royalty u1000) err-invalid-royalty)
    
    (map-set assets
      { asset-id: new-asset-id }
      {
        owner: tx-sender,
        name: validated-name,
        asset-type: validated-type,
        rarity: validated-rarity,
        power-level: validated-power,
        created-at: block-height,
        metadata-uri: validated-uri,
        locked: false,
        royalty-percent: validated-royalty,
        creator: tx-sender
      }
    )
    
    (var-set asset-id-nonce new-asset-id)
    (update-user-stats tx-sender u0 u0 1)
    (ok new-asset-id)
  )
)

(define-public (transfer-asset (asset-id uint) (recipient principal))
  (let (
    (validated-id asset-id)
    (asset-data (unwrap! (map-get? assets { asset-id: validated-id }) err-not-found))
  )
    (asserts! (not (var-get platform-paused)) (err u999))
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (is-eq (get owner asset-data) tx-sender) err-unauthorized)
    (asserts! (not (is-eq tx-sender recipient)) err-self-transfer)
    (asserts! (not (get locked asset-data)) err-asset-locked)
    
    (map-set assets
      { asset-id: validated-id }
      (merge asset-data { owner: recipient })
    )
    
    (update-user-stats tx-sender u0 u0 -1)
    (update-user-stats recipient u0 u0 1)
    (ok true)
  )
)

(define-public (list-for-sale (asset-id uint) (price uint))
  (let (
    (validated-id asset-id)
    (validated-price price)
    (asset-data (unwrap! (map-get? assets { asset-id: validated-id }) err-not-found))
  )
    (asserts! (not (var-get platform-paused)) (err u999))
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (is-eq (get owner asset-data) tx-sender) err-unauthorized)
    (asserts! (> validated-price u0) err-invalid-price)
    (asserts! (not (get locked asset-data)) err-asset-locked)
    
    (map-set asset-listings
      { asset-id: validated-id }
      { price: validated-price, seller: tx-sender, listed-at: block-height }
    )
    (ok true)
  )
)

(define-public (delist-from-sale (asset-id uint))
  (let (
    (validated-id asset-id)
    (listing (unwrap! (map-get? asset-listings { asset-id: validated-id }) err-not-found))
  )
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (is-eq (get seller listing) tx-sender) err-unauthorized)
    (map-delete asset-listings { asset-id: validated-id })
    (ok true)
  )
)

(define-public (buy-asset (asset-id uint))
  (let (
    (validated-id asset-id)
    (asset-data (unwrap! (map-get? assets { asset-id: validated-id }) err-not-found))
    (listing (unwrap! (map-get? asset-listings { asset-id: validated-id }) err-not-for-sale))
    (price (get price listing))
    (seller (get seller listing))
    (buyer-balance (get balance (get-user-balance tx-sender)))
    (marketplace-fee-amount (calculate-fee price (var-get marketplace-fee)))
    (royalty-amount (calculate-fee price (get royalty-percent asset-data)))
    (seller-amount (- (- price marketplace-fee-amount) royalty-amount))
  )
    (asserts! (not (var-get platform-paused)) (err u999))
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (not (is-eq tx-sender seller)) err-self-transfer)
    (asserts! (>= buyer-balance price) err-insufficient-balance)
    
    (map-set user-balances { user: tx-sender }
      { balance: (- buyer-balance price) }
    )
    
    (map-set user-balances { user: seller }
      { balance: (+ (get balance (get-user-balance seller)) seller-amount) }
    )
    
    (map-set user-balances { user: (get creator asset-data) }
      { balance: (+ (get balance (get-user-balance (get creator asset-data))) royalty-amount) }
    )
    
    (map-set assets
      { asset-id: validated-id }
      (merge asset-data { owner: tx-sender })
    )
    
    (map-delete asset-listings { asset-id: validated-id })
    
    (update-user-stats tx-sender u0 price 1)
    (update-user-stats seller (+ seller-amount royalty-amount) u0 -1)
    
    (ok true)
  )
)

(define-public (deposit-funds (amount uint))
  (let (
    (validated-amount amount)
    (current-balance (get balance (get-user-balance tx-sender)))
  )
    (asserts! (> validated-amount u0) err-invalid-price)
    (asserts! (<= validated-amount u1000000000000) err-invalid-input)
    (try! (stx-transfer? validated-amount tx-sender (as-contract tx-sender)))
    
    (map-set user-balances { user: tx-sender }
      { balance: (+ current-balance validated-amount) }
    )
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint))
  (let (
    (validated-amount amount)
    (current-balance (get balance (get-user-balance tx-sender)))
  )
    (asserts! (> validated-amount u0) err-invalid-input)
    (asserts! (>= current-balance validated-amount) err-insufficient-balance)
    (try! (as-contract (stx-transfer? validated-amount tx-sender tx-sender)))
    
    (map-set user-balances { user: tx-sender }
      { balance: (- current-balance validated-amount) }
    )
    (ok true)
  )
)

(define-public (lock-asset (asset-id uint))
  (let (
    (validated-id asset-id)
    (asset-data (unwrap! (map-get? assets { asset-id: validated-id }) err-not-found))
  )
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (is-eq (get owner asset-data) tx-sender) err-unauthorized)
    (map-set assets { asset-id: validated-id }
      (merge asset-data { locked: true })
    )
    (ok true)
  )
)

(define-public (unlock-asset (asset-id uint))
  (let (
    (validated-id asset-id)
    (asset-data (unwrap! (map-get? assets { asset-id: validated-id }) err-not-found))
  )
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (is-eq (get owner asset-data) tx-sender) err-unauthorized)
    (map-set assets { asset-id: validated-id }
      (merge asset-data { locked: false })
    )
    (ok true)
  )
)

(define-public (claim-play-reward (reward-amount uint))
  (let (
    (validated-reward reward-amount)
    (stats (get-user-stats tx-sender))
    (current-balance (get balance (get-user-balance tx-sender)))
    (last-claim (get last-reward-claim stats))
  )
    (asserts! (not (var-get platform-paused)) (err u999))
    (asserts! (> validated-reward u0) err-invalid-input)
    (asserts! (<= validated-reward u100000000) err-invalid-input)
    (asserts! (>= (- block-height last-claim) u144) err-cooldown-active)
    
    (map-set user-balances { user: tx-sender }
      { balance: (+ current-balance validated-reward) }
    )
    
    (map-set user-stats { user: tx-sender }
      (merge stats { 
        total-earned: (+ (get total-earned stats) validated-reward),
        last-reward-claim: block-height
      })
    )
    (ok true)
  )
)

(define-public (set-marketplace-fee (new-fee uint))
  (let (
    (validated-fee new-fee)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= validated-fee u1000) err-invalid-royalty)
    (var-set marketplace-fee validated-fee)
    (ok true)
  )
)

(define-public (toggle-platform-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok true)
  )
)

(define-public (set-achievement-reward (achievement-id uint) (reward-amount uint) (required-assets uint))
  (let (
    (validated-id achievement-id)
    (validated-reward reward-amount)
    (validated-required required-assets)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> validated-id u0) err-invalid-input)
    (asserts! (> validated-reward u0) err-invalid-input)
    (asserts! (> validated-required u0) err-invalid-input)
    (asserts! (<= validated-reward u1000000000) err-invalid-input)
    (asserts! (<= validated-required u10000) err-invalid-input)
    
    (map-set achievement-rewards
      { achievement-id: validated-id }
      { reward-amount: validated-reward, required-assets: validated-required }
    )
    (ok true)
  )
)