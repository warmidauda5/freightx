;; FreightX Carbon Offset Exchange
;; A blockchain-based system for tracking freight emissions and purchasing carbon offsets
;; Enables freight companies to log shipments, calculate emissions, and purchase verified carbon credits

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-AMOUNT (err u400))
(define-constant ERR-INVALID-EMISSION-FACTOR (err u403))
(define-constant ERR-SHIPMENT-ALREADY-COMPLETED (err u405))
(define-constant ERR-SHIPMENT-NOT-COMPLETED (err u406))
(define-constant ERR-INVALID-OFFSET-AMOUNT (err u407))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Emission factors (kg CO2 per km per transport type)
(define-constant TRUCK-EMISSION-FACTOR u250)  ;; 0.25 kg CO2/km
(define-constant SHIP-EMISSION-FACTOR u150)   ;; 0.15 kg CO2/km
(define-constant RAIL-EMISSION-FACTOR u100)   ;; 0.10 kg CO2/km
(define-constant AIR-EMISSION-FACTOR u500)    ;; 0.50 kg CO2/km

;; Carbon credit price (micro-STX per kg CO2)
(define-constant CARBON-CREDIT-PRICE u1000000) ;; 1 STX per kg CO2

;; Transport types
(define-constant TRANSPORT-TRUCK u1)
(define-constant TRANSPORT-SHIP u2)
(define-constant TRANSPORT-RAIL u3)
(define-constant TRANSPORT-AIR u4)

;; ============================================
;; DATA STRUCTURES
;; ============================================

;; Company registration data
(define-map companies principal {
  name: (string-ascii 50),
  registration-date: uint,
  total-emissions: uint,
  total-offsets-purchased: uint,
  is-active: bool
})

;; Shipment tracking data
(define-map shipments uint {
  company: principal,
  origin: (string-ascii 30),
  destination: (string-ascii 30),
  distance: uint,
  transport-type: uint,
  cargo-weight: uint,
  emissions-calculated: uint,
  is-completed: bool,
  created-at: uint,
  completed-at: (optional uint)
})

;; Carbon offset records
(define-map offsets uint {
  company: principal,
  shipment-id: (optional uint),
  offset-amount: uint,
  cost: uint,
  purchased-at: uint,
  offset-type: (string-ascii 20)
})

;; Company carbon balances (emissions - offsets)
(define-map carbon-balances principal {
  total-emissions: uint,
  total-offsets: uint,
  net-emissions: uint,
  last-updated: uint
})

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Counters
(define-data-var next-shipment-id uint u1)
(define-data-var next-offset-id uint u1)
(define-data-var total-companies uint u0)
(define-data-var total-shipments uint u0)
(define-data-var total-offsets-sold uint u0)
(define-data-var total-revenue uint u0)

;; System settings
(define-data-var system-active bool true)
(define-data-var min-offset-amount uint u1)
(define-data-var max-offset-amount uint u100000)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Calculate emissions based on transport type and distance
(define-private (calculate-emissions (transport-type uint) (distance uint) (cargo-weight uint))
  (let (
    (emission-factor 
      (if (is-eq transport-type TRANSPORT-TRUCK) TRUCK-EMISSION-FACTOR
      (if (is-eq transport-type TRANSPORT-SHIP) SHIP-EMISSION-FACTOR
      (if (is-eq transport-type TRANSPORT-RAIL) RAIL-EMISSION-FACTOR
      (if (is-eq transport-type TRANSPORT-AIR) AIR-EMISSION-FACTOR
      u0)))))
    (weight-multiplier (if (> cargo-weight u1000) (/ cargo-weight u1000) u1))
  )
    (if (> emission-factor u0)
      (ok (* (* emission-factor distance) weight-multiplier))
      ERR-INVALID-EMISSION-FACTOR)
  )
)

;; Update company's carbon balance
(define-private (update-carbon-balance (company principal) (emission-change int) (offset-change int))
  (let (
    (current-balance (default-to 
      { total-emissions: u0, total-offsets: u0, net-emissions: u0, last-updated: u0 }
      (map-get? carbon-balances company)))
    (emission-delta (if (> emission-change 0) (to-uint emission-change) u0))
    (offset-delta (if (> offset-change 0) (to-uint offset-change) u0))
    (new-emissions (+ (get total-emissions current-balance) emission-delta))
    (new-offsets (+ (get total-offsets current-balance) offset-delta))
    (new-net-emissions (if (>= new-emissions new-offsets) 
                       (- new-emissions new-offsets) 
                       u0))
  )
    (map-set carbon-balances company {
      total-emissions: new-emissions,
      total-offsets: new-offsets,
      net-emissions: new-net-emissions,
      last-updated: burn-block-height
    })
  )
)

;; Validate transport type
(define-private (is-valid-transport-type (transport-type uint))
  (or 
    (is-eq transport-type TRANSPORT-TRUCK)
    (or 
      (is-eq transport-type TRANSPORT-SHIP)
      (or 
        (is-eq transport-type TRANSPORT-RAIL)
        (is-eq transport-type TRANSPORT-AIR)))))

;; ============================================
;; PUBLIC FUNCTIONS - COMPANY MANAGEMENT
;; ============================================

;; Register a freight company
(define-public (register-company (name (string-ascii 50)))
  (let (
    (company tx-sender)
    (existing-company (map-get? companies company))
  )
    (if (is-some existing-company)
      ERR-ALREADY-EXISTS
      (begin
        (map-set companies company {
          name: name,
          registration-date: burn-block-height,
          total-emissions: u0,
          total-offsets-purchased: u0,
          is-active: true
        })
        (var-set total-companies (+ (var-get total-companies) u1))
        (ok true)
      )
    )
  )
)

;; Get company information
(define-read-only (get-company-info (company principal))
  (map-get? companies company)
)

;; Get company carbon balance
(define-read-only (get-carbon-balance (company principal))
  (map-get? carbon-balances company)
)

;; ============================================
;; PUBLIC FUNCTIONS - SHIPMENT TRACKING
;; ============================================

;; Create a new shipment record
(define-public (create-shipment 
    (origin (string-ascii 30)) 
    (destination (string-ascii 30)) 
    (distance uint) 
    (transport-type uint)
    (cargo-weight uint))
  (let (
    (company tx-sender)
    (shipment-id (var-get next-shipment-id))
    (company-info (map-get? companies company))
  )
    (if (is-none company-info)
      ERR-UNAUTHORIZED
      (if (not (is-valid-transport-type transport-type))
        ERR-INVALID-EMISSION-FACTOR
        (if (or (is-eq distance u0) (is-eq cargo-weight u0))
          ERR-INVALID-AMOUNT
          (begin
            (map-set shipments shipment-id {
              company: company,
              origin: origin,
              destination: destination,
              distance: distance,
              transport-type: transport-type,
              cargo-weight: cargo-weight,
              emissions-calculated: u0,
              is-completed: false,
              created-at: burn-block-height,
              completed-at: none
            })
            (var-set next-shipment-id (+ shipment-id u1))
            (var-set total-shipments (+ (var-get total-shipments) u1))
            (ok shipment-id)
          )
        )
      )
    )
  )
)

;; Complete a shipment and calculate emissions
(define-public (complete-shipment (shipment-id uint))
  (let (
    (shipment-data (unwrap! (map-get? shipments shipment-id) ERR-NOT-FOUND))
    (company (get company shipment-data))
  )
    (if (not (is-eq tx-sender company))
      ERR-UNAUTHORIZED
      (if (get is-completed shipment-data)
        ERR-SHIPMENT-ALREADY-COMPLETED
        (let (
          (calculated-emissions (unwrap! (calculate-emissions 
            (get transport-type shipment-data) 
            (get distance shipment-data)
            (get cargo-weight shipment-data)) ERR-INVALID-EMISSION-FACTOR))
        )
          (map-set shipments shipment-id (merge shipment-data {
            emissions-calculated: calculated-emissions,
            is-completed: true,
            completed-at: (some burn-block-height)
          }))
          (update-carbon-balance company (to-int calculated-emissions) 0)
          (ok calculated-emissions)
        )
      )
    )
  )
)

;; Get shipment information
(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipments shipment-id)
)

;; ============================================
;; PUBLIC FUNCTIONS - CARBON OFFSET PURCHASING
;; ============================================

;; Purchase carbon offsets for a specific shipment
(define-public (purchase-shipment-offset (shipment-id uint))
  (let (
    (shipment-data (unwrap! (map-get? shipments shipment-id) ERR-NOT-FOUND))
    (company (get company shipment-data))
    (offset-id (var-get next-offset-id))
  )
    (if (not (is-eq tx-sender company))
      ERR-UNAUTHORIZED
      (if (not (get is-completed shipment-data))
        ERR-SHIPMENT-NOT-COMPLETED
        (let (
          (emissions-amount (get emissions-calculated shipment-data))
          (total-cost (* emissions-amount CARBON-CREDIT-PRICE))
        )
          (if (is-eq emissions-amount u0)
            ERR-INVALID-OFFSET-AMOUNT
            (begin
              (try! (stx-transfer? total-cost company CONTRACT-OWNER))
              (map-set offsets offset-id {
                company: company,
                shipment-id: (some shipment-id),
                offset-amount: emissions-amount,
                cost: total-cost,
                purchased-at: burn-block-height,
                offset-type: "shipment-specific"
              })
              (update-carbon-balance company 0 (to-int emissions-amount))
              (var-set next-offset-id (+ offset-id u1))
              (var-set total-offsets-sold (+ (var-get total-offsets-sold) emissions-amount))
              (var-set total-revenue (+ (var-get total-revenue) total-cost))
              (ok { offset-id: offset-id, amount: emissions-amount, cost: total-cost })
            )
          )
        )
      )
    )
  )
)

;; Purchase general carbon offsets (not tied to specific shipment)
(define-public (purchase-general-offset (offset-amount uint))
  (let (
    (company tx-sender)
    (company-info (unwrap! (map-get? companies company) ERR-UNAUTHORIZED))
    (offset-id (var-get next-offset-id))
    (total-cost (* offset-amount CARBON-CREDIT-PRICE))
  )
    (if (or (< offset-amount (var-get min-offset-amount)) 
            (> offset-amount (var-get max-offset-amount)))
      ERR-INVALID-OFFSET-AMOUNT
      (begin
        (try! (stx-transfer? total-cost company CONTRACT-OWNER))
        (map-set offsets offset-id {
          company: company,
          shipment-id: none,
          offset-amount: offset-amount,
          cost: total-cost,
          purchased-at: burn-block-height,
          offset-type: "general"
        })
        (update-carbon-balance company 0 (to-int offset-amount))
        (var-set next-offset-id (+ offset-id u1))
        (var-set total-offsets-sold (+ (var-get total-offsets-sold) offset-amount))
        (var-set total-revenue (+ (var-get total-revenue) total-cost))
        (ok { offset-id: offset-id, amount: offset-amount, cost: total-cost })
      )
    )
  )
)

;; Get offset information
(define-read-only (get-offset (offset-id uint))
  (map-get? offsets offset-id)
)

;; ============================================
;; PUBLIC FUNCTIONS - SYSTEM QUERIES
;; ============================================

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-companies: (var-get total-companies),
    total-shipments: (var-get total-shipments),
    total-offsets-sold: (var-get total-offsets-sold),
    total-revenue: (var-get total-revenue),
    carbon-credit-price: CARBON-CREDIT-PRICE,
    system-active: (var-get system-active)
  })
)

;; Calculate cost for offset amount
(define-read-only (calculate-offset-cost (offset-amount uint))
  (ok (* offset-amount CARBON-CREDIT-PRICE))
)

;; Get transport emission factors
(define-read-only (get-emission-factors)
  (ok {
    truck: TRUCK-EMISSION-FACTOR,
    ship: SHIP-EMISSION-FACTOR,
    rail: RAIL-EMISSION-FACTOR,
    air: AIR-EMISSION-FACTOR
  })
)

;; ============================================
;; ADMIN FUNCTIONS
;; ============================================

;; Toggle system active status (admin only)
(define-public (toggle-system-status)
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (var-set system-active (not (var-get system-active)))
      (ok (var-get system-active))
    )
    ERR-UNAUTHORIZED
  )
)

;; Update offset limits (admin only)
(define-public (update-offset-limits (min-amount uint) (max-amount uint))
  (if (is-eq tx-sender CONTRACT-OWNER)
    (begin
      (var-set min-offset-amount min-amount)
      (var-set max-offset-amount max-amount)
      (ok true)
    )
    ERR-UNAUTHORIZED
  )
)
