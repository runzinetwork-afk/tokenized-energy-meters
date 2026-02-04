;; Tokenized Smart Energy Meters for Microgrids
;; A decentralized system for tracking and automating peer-to-peer energy sales

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-meter-inactive (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-listing-not-found (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-self-purchase (err u109))
(define-constant err-insufficient-payment (err u110))
(define-constant err-transfer-failed (err u111))
(define-constant err-listing-inactive (err u112))

;; Data Variables
(define-data-var total-meters uint u0)
(define-data-var total-energy-produced uint u0)
(define-data-var total-energy-consumed uint u0)
(define-data-var total-transactions uint u0)
(define-data-var next-listing-id uint u1)
(define-data-var next-transaction-id uint u1)

;; Data Maps

;; Smart meter registration and metadata
(define-map meters
  principal
  {
    meter-id: uint,
    owner: principal,
    location: (string-ascii 100),
    capacity: uint,
    energy-produced: uint,
    energy-consumed: uint,
    energy-balance: uint,
    total-earned: uint,
    total-spent: uint,
    registration-block: uint,
    is-active: bool,
    meter-type: (string-ascii 20)
  }
)

;; Energy marketplace listings
(define-map energy-listings
  uint
  {
    listing-id: uint,
    seller: principal,
    energy-amount: uint,
    price-per-kwh: uint,
    total-price: uint,
    created-at: uint,
    is-active: bool,
    expires-at: uint
  }
)

;; Transaction history
(define-map transactions
  uint
  {
    transaction-id: uint,
    seller: principal,
    buyer: principal,
    energy-amount: uint,
    price-paid: uint,
    timestamp: uint,
    listing-id: uint
  }
)

;; User transaction count for iteration
(define-map user-transaction-count
  principal
  uint
)

;; Seller listings tracking
(define-map seller-listings
  { seller: principal, index: uint }
  uint
)

(define-map seller-listing-count
  principal
  uint
)

;; Public Functions

;; Register a new smart energy meter
(define-public (register-meter (location (string-ascii 100)) (capacity uint) (meter-type (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (new-meter-id (+ (var-get total-meters) u1))
    )
    (asserts! (is-none (map-get? meters caller)) err-already-exists)
    (asserts! (> capacity u0) err-invalid-amount)
    
    (map-set meters caller {
      meter-id: new-meter-id,
      owner: caller,
      location: location,
      capacity: capacity,
      energy-produced: u0,
      energy-consumed: u0,
      energy-balance: u0,
      total-earned: u0,
      total-spent: u0,
      registration-block: stacks-block-height,
      is-active: true,
      meter-type: meter-type
    })
    
    (var-set total-meters new-meter-id)
    (ok new-meter-id)
  )
)

;; Record energy production and mint energy tokens
(define-public (record-production (energy-amount uint))
  (let
    (
      (caller tx-sender)
      (meter (unwrap! (map-get? meters caller) err-not-found))
    )
    (asserts! (get is-active meter) err-meter-inactive)
    (asserts! (> energy-amount u0) err-invalid-amount)
    
    (map-set meters caller
      (merge meter {
        energy-produced: (+ (get energy-produced meter) energy-amount),
        energy-balance: (+ (get energy-balance meter) energy-amount)
      })
    )
    
    (var-set total-energy-produced (+ (var-get total-energy-produced) energy-amount))
    (ok true)
  )
)

;; Record energy consumption
(define-public (record-consumption (energy-amount uint))
  (let
    (
      (caller tx-sender)
      (meter (unwrap! (map-get? meters caller) err-not-found))
    )
    (asserts! (get is-active meter) err-meter-inactive)
    (asserts! (> energy-amount u0) err-invalid-amount)
    
    (map-set meters caller
      (merge meter {
        energy-consumed: (+ (get energy-consumed meter) energy-amount)
      })
    )
    
    (var-set total-energy-consumed (+ (var-get total-energy-consumed) energy-amount))
    (ok true)
  )
)

;; List energy for sale on the marketplace
(define-public (list-energy-for-sale (energy-amount uint) (price-per-kwh uint) (duration-blocks uint))
  (let
    (
      (caller tx-sender)
      (meter (unwrap! (map-get? meters caller) err-not-found))
      (listing-id (var-get next-listing-id))
      (total-price (* energy-amount price-per-kwh))
      (seller-count (default-to u0 (map-get? seller-listing-count caller)))
    )
    (asserts! (get is-active meter) err-meter-inactive)
    (asserts! (> energy-amount u0) err-invalid-amount)
    (asserts! (> price-per-kwh u0) err-invalid-price)
    (asserts! (>= (get energy-balance meter) energy-amount) err-insufficient-balance)
    
    ;; Deduct energy from seller's balance
    (map-set meters caller
      (merge meter {
        energy-balance: (- (get energy-balance meter) energy-amount)
      })
    )
    
    ;; Create listing
    (map-set energy-listings listing-id {
      listing-id: listing-id,
      seller: caller,
      energy-amount: energy-amount,
      price-per-kwh: price-per-kwh,
      total-price: total-price,
      created-at: stacks-block-height,
      is-active: true,
      expires-at: (+ stacks-block-height duration-blocks)
    })
    
    ;; Track seller listings
    (map-set seller-listings { seller: caller, index: seller-count } listing-id)
    (map-set seller-listing-count caller (+ seller-count u1))
    
    (var-set next-listing-id (+ listing-id u1))
    (ok listing-id)
  )
)

;; Purchase energy from the marketplace
(define-public (purchase-energy (listing-id uint))
  (let
    (
      (caller tx-sender)
      (listing (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
      (buyer-meter (unwrap! (map-get? meters caller) err-not-found))
      (seller-meter (unwrap! (map-get? meters (get seller listing)) err-not-found))
      (transaction-id (var-get next-transaction-id))
      (buyer-tx-count (default-to u0 (map-get? user-transaction-count caller)))
      (seller-tx-count (default-to u0 (map-get? user-transaction-count (get seller listing))))
    )
    (asserts! (get is-active listing) err-listing-inactive)
    (asserts! (get is-active buyer-meter) err-meter-inactive)
    (asserts! (not (is-eq caller (get seller listing))) err-self-purchase)
    (asserts! (<= stacks-block-height (get expires-at listing)) err-listing-inactive)
    
    ;; Transfer payment from buyer to seller
    (unwrap! (stx-transfer? (get total-price listing) caller (get seller listing)) err-transfer-failed)
    
    ;; Update buyer's energy balance
    (map-set meters caller
      (merge buyer-meter {
        energy-balance: (+ (get energy-balance buyer-meter) (get energy-amount listing)),
        total-spent: (+ (get total-spent buyer-meter) (get total-price listing))
      })
    )
    
    ;; Update seller's earnings
    (map-set meters (get seller listing)
      (merge seller-meter {
        total-earned: (+ (get total-earned seller-meter) (get total-price listing))
      })
    )
    
    ;; Deactivate listing
    (map-set energy-listings listing-id
      (merge listing { is-active: false })
    )
    
    ;; Record transaction
    (map-set transactions transaction-id {
      transaction-id: transaction-id,
      seller: (get seller listing),
      buyer: caller,
      energy-amount: (get energy-amount listing),
      price-paid: (get total-price listing),
      timestamp: stacks-block-height,
      listing-id: listing-id
    })
    
    ;; Update transaction counts
    (map-set user-transaction-count caller (+ buyer-tx-count u1))
    (map-set user-transaction-count (get seller listing) (+ seller-tx-count u1))
    
    (var-set next-transaction-id (+ transaction-id u1))
    (var-set total-transactions (+ (var-get total-transactions) u1))
    
    (ok transaction-id)
  )
)

;; Cancel an active listing
(define-public (cancel-listing (listing-id uint))
  (let
    (
      (caller tx-sender)
      (listing (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
      (seller-meter (unwrap! (map-get? meters caller) err-not-found))
    )
    (asserts! (is-eq caller (get seller listing)) err-unauthorized)
    (asserts! (get is-active listing) err-listing-inactive)
    
    ;; Return energy to seller's balance
    (map-set meters caller
      (merge seller-meter {
        energy-balance: (+ (get energy-balance seller-meter) (get energy-amount listing))
      })
    )
    
    ;; Deactivate listing
    (map-set energy-listings listing-id
      (merge listing { is-active: false })
    )
    
    (ok true)
  )
)

;; Update meter status (activate/deactivate)
(define-public (update-meter-status (is-active bool))
  (let
    (
      (caller tx-sender)
      (meter (unwrap! (map-get? meters caller) err-not-found))
    )
    (map-set meters caller
      (merge meter { is-active: is-active })
    )
    (ok true)
  )
)

;; Settle transaction and update consumption records
(define-public (settle-transaction (transaction-id uint) (actual-energy-used uint))
  (let
    (
      (caller tx-sender)
      (transaction (unwrap! (map-get? transactions transaction-id) err-not-found))
      (buyer-meter (unwrap! (map-get? meters (get buyer transaction)) err-not-found))
    )
    (asserts! (is-eq caller (get buyer transaction)) err-unauthorized)
    (asserts! (<= actual-energy-used (get energy-amount transaction)) err-invalid-amount)
    (asserts! (>= (get energy-balance buyer-meter) actual-energy-used) err-insufficient-balance)
    
    ;; Deduct used energy from buyer's balance
    (map-set meters (get buyer transaction)
      (merge buyer-meter {
        energy-balance: (- (get energy-balance buyer-meter) actual-energy-used),
        energy-consumed: (+ (get energy-consumed buyer-meter) actual-energy-used)
      })
    )
    
    (var-set total-energy-consumed (+ (var-get total-energy-consumed) actual-energy-used))
    (ok true)
  )
)

;; Administrative function to adjust meter data (owner only)
(define-public (admin-adjust-meter (meter-owner principal) (energy-adjustment int))
  (let
    (
      (meter (unwrap! (map-get? meters meter-owner) err-not-found))
      (current-balance (get energy-balance meter))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (if (> energy-adjustment 0)
      (map-set meters meter-owner
        (merge meter {
          energy-balance: (+ current-balance (to-uint energy-adjustment))
        })
      )
      (map-set meters meter-owner
        (merge meter {
          energy-balance: (- current-balance (to-uint (* energy-adjustment -1)))
        })
      )
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get meter information
(define-read-only (get-meter-info (meter-owner principal))
  (ok (unwrap! (map-get? meters meter-owner) err-not-found))
)

;; Get energy balance for a meter
(define-read-only (get-energy-balance (meter-owner principal))
  (ok (get energy-balance (unwrap! (map-get? meters meter-owner) err-not-found)))
)

;; Get listing details
(define-read-only (get-listing-details (listing-id uint))
  (ok (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
)

;; Get transaction details
(define-read-only (get-transaction-details (transaction-id uint))
  (ok (unwrap! (map-get? transactions transaction-id) err-not-found))
)

;; Calculate total cost for energy purchase
(define-read-only (calculate-energy-cost (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
    )
    (ok (get total-price listing))
  )
)

;; Get grid statistics
(define-read-only (get-grid-statistics)
  (ok {
    total-meters: (var-get total-meters),
    total-energy-produced: (var-get total-energy-produced),
    total-energy-consumed: (var-get total-energy-consumed),
    total-transactions: (var-get total-transactions),
    active-listings: (- (var-get next-listing-id) u1)
  })
)

;; Check if meter is registered
(define-read-only (is-meter-registered (meter-owner principal))
  (ok (is-some (map-get? meters meter-owner)))
)

;; Get user transaction count
(define-read-only (get-user-transaction-count (user principal))
  (ok (default-to u0 (map-get? user-transaction-count user)))
)

;; Get seller's listing count
(define-read-only (get-seller-listing-count (seller principal))
  (ok (default-to u0 (map-get? seller-listing-count seller)))
)

;; Get seller's specific listing by index
(define-read-only (get-seller-listing-by-index (seller principal) (index uint))
  (ok (unwrap! (map-get? seller-listings { seller: seller, index: index }) err-not-found))
)

;; Check if listing is still valid
(define-read-only (is-listing-valid (listing-id uint))
  (let
    (
      (listing (unwrap! (map-get? energy-listings listing-id) err-listing-not-found))
    )
    (ok (and (get is-active listing) (<= stacks-block-height (get expires-at listing))))
  )
)

;; Get meter's total earnings
(define-read-only (get-meter-earnings (meter-owner principal))
  (ok (get total-earned (unwrap! (map-get? meters meter-owner) err-not-found)))
)

;; Get meter's total spending
(define-read-only (get-meter-spending (meter-owner principal))
  (ok (get total-spent (unwrap! (map-get? meters meter-owner) err-not-found)))
)

;; Calculate net energy position (produced - consumed)
(define-read-only (get-net-energy-position (meter-owner principal))
  (let
    (
      (meter (unwrap! (map-get? meters meter-owner) err-not-found))
      (produced (get energy-produced meter))
      (consumed (get energy-consumed meter))
    )
    (ok {
      produced: produced,
      consumed: consumed,
      net-position: (if (>= produced consumed) (- produced consumed) u0),
      is-net-producer: (>= produced consumed)
    })
  )
)

;; title: energy-meter-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

