;; Decentralized E-Commerce Platform with Integrated Analytics Engine Contract
;; A comprehensive blockchain-based marketplace that combines product management,
;; transaction processing, and business intelligence. This contract provides merchants
;; with tools to list products, process sales, and gain insights into customer behavior,
;; while maintaining complete transparency and immutability on the Stacks blockchain.

;; Contract owner who has administrative privileges
(define-constant admin-principal tx-sender)

;; Error codes for access control and validation
(define-constant ERR-ADMIN-ONLY (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-ENTRY (err u102))
(define-constant ERR-INVALID-QUANTITY (err u103))
(define-constant ERR-INVALID-PRICE (err u104))
(define-constant ERR-INSUFFICIENT-STOCK (err u105))
(define-constant ERR-UNAUTHORIZED (err u106))
(define-constant ERR-PLATFORM-INACTIVE (err u107))
(define-constant ERR-NAME-TOO-SHORT (err u108))
(define-constant ERR-PRODUCT-DISABLED (err u109))
(define-constant ERR-COMMISSION-TOO-HIGH (err u110))
(define-constant ERR-INVALID-BLOCK-RANGE (err u111))
(define-constant ERR-STOCK-LIMIT-EXCEEDED (err u112))
(define-constant ERR-INVALID-CATEGORY (err u113))

;; Platform-wide operational settings
(define-data-var platform-fee-percentage uint u25)
(define-data-var total-platform-earnings uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var platform-active bool true)

;; Auto-incrementing identifiers for products and transactions
(define-data-var product-id-counter uint u1)
(define-data-var transaction-id-counter uint u1)

;; Core product catalog storing all marketplace listings
(define-map products
    { product-id: uint }
    {
        name: (string-ascii 50),
        price: uint,
        stock-quantity: uint,
        category: (string-ascii 30),
        seller: principal,
        units-sold: uint,
        revenue-generated: uint,
        created-at-block: uint,
        is-active: bool
    }
)

;; Transaction ledger maintaining complete purchase history
(define-map transactions
    { transaction-id: uint }
    {
        product-id: uint,
        buyer: principal,
        seller: principal,
        quantity: uint,
        total-amount: uint,
        block-height: uint,
        payment-method: (string-ascii 20)
    }
)

;; Customer profiles tracking purchasing patterns and loyalty
(define-map customer-profiles
    { customer: principal }
    {
        total-purchases: uint,
        total-spent: uint,
        first-purchase-block: uint,
        last-purchase-block: uint,
        favorite-category: (string-ascii 30),
        loyalty-points: uint
    }
)

;; Seller dashboards monitoring business performance
(define-map seller-profiles
    { seller: principal }
    {
        product-count: uint,
        sale-count: uint,
        total-revenue: uint,
        reputation-score: uint,
        joined-at-block: uint,
        is-active: bool
    }
)

;; Category performance metrics for market intelligence
(define-map category-metrics
    { category: (string-ascii 30) }
    {
        product-count: uint,
        total-sales: uint,
        total-revenue: uint,
        average-price: uint
    }
)

;; Access control list for analytics dashboard users
(define-map analyst-permissions
    { analyst: principal }
    { authorized: bool }
)

;; Validates stock quantity is within acceptable range
(define-private (is-valid-stock-amount (amount uint))
    (and (>= amount u0) (<= amount u1000000))
)

;; Validates category name meets length requirements
(define-private (is-valid-category (category-name (string-ascii 30)))
    (and (> (len category-name) u0) (<= (len category-name) u30))
)

;; Checks if product exists in the marketplace
(define-private (product-exists (id uint))
    (and (> id u0) (< id (var-get product-id-counter)))
)

;; Returns current platform statistics and configuration
(define-read-only (get-platform-stats)
    {
        total-revenue: (var-get total-platform-earnings),
        total-transactions: (var-get transaction-counter),
        fee-percentage: (var-get platform-fee-percentage),
        is-active: (var-get platform-active)
    }
)

;; Retrieves product information by ID
(define-read-only (get-product (id uint))
    (map-get? products { product-id: id })
)

;; Retrieves transaction details by ID
(define-read-only (get-transaction (id uint))
    (map-get? transactions { transaction-id: id })
)

;; Fetches customer analytics profile
(define-read-only (get-customer-profile (customer principal))
    (map-get? customer-profiles { customer: customer })
)

;; Fetches seller performance metrics
(define-read-only (get-seller-profile (seller principal))
    (map-get? seller-profiles { seller: seller })
)

;; Retrieves category performance data
(define-read-only (get-category-stats (category (string-ascii 30)))
    (map-get? category-metrics { category: category })
)

;; Calculates average order value for a customer
(define-read-only (get-customer-average-order (customer principal))
    (match (map-get? customer-profiles { customer: customer })
        profile
        (let ((spent (get total-spent profile))
              (orders (get total-purchases profile)))
            (if (> orders u0)
                (/ spent orders)
                u0))
        u0)
)

;; Determines if product is a top seller based on threshold
(define-read-only (is-top-seller (id uint) (threshold uint))
    (match (map-get? products { product-id: id })
        product
        (>= (get units-sold product) threshold)
        false)
)

;; Checks if address has analyst access
(define-read-only (has-analyst-access (address principal))
    (default-to false (get authorized (map-get? analyst-permissions { analyst: address })))
)

;; Creates a new product listing in the marketplace
(define-public (create-product (product-name (string-ascii 50)) (price uint) (stock uint) (category (string-ascii 30)))
    (let ((new-id (var-get product-id-counter))
          (seller tx-sender))
        (asserts! (var-get platform-active) ERR-PLATFORM-INACTIVE)
        (asserts! (> price u0) ERR-INVALID-PRICE)
        (asserts! (> (len product-name) u0) ERR-NAME-TOO-SHORT)
        (asserts! (is-valid-stock-amount stock) ERR-STOCK-LIMIT-EXCEEDED)
        (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
        
        (map-set products
            { product-id: new-id }
            {
                name: product-name,
                price: price,
                stock-quantity: stock,
                category: category,
                seller: seller,
                units-sold: u0,
                revenue-generated: u0,
                created-at-block: block-height,
                is-active: true
            }
        )
        
        (update-seller-metrics seller u1 u0 u0)
        (update-category-stats category u1 u0 u0 price)
        (var-set product-id-counter (+ new-id u1))
        
        (ok new-id))
)

;; Processes a product purchase and updates all related metrics
(define-public (purchase-product (id uint) (quantity uint))
    (let ((buyer tx-sender)
          (new-transaction-id (var-get transaction-id-counter)))
        (asserts! (var-get platform-active) ERR-PLATFORM-INACTIVE)
        (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
        (asserts! (product-exists id) ERR-PRODUCT-NOT-FOUND)
        
        (match (map-get? products { product-id: id })
            product
            (let ((seller (get seller product))
                  (price (get price product))
                  (stock (get stock-quantity product))
                  (total (+ price quantity))
                  (fee (/ (* total (var-get platform-fee-percentage)) u10000)))
                
                (asserts! (get is-active product) ERR-PRODUCT-DISABLED)
                (asserts! (>= stock quantity) ERR-INSUFFICIENT-STOCK)
                
                (map-set products
                    { product-id: id }
                    (merge product {
                        stock-quantity: (- stock quantity),
                        units-sold: (+ (get units-sold product) quantity),
                        revenue-generated: (+ (get revenue-generated product) total)
                    })
                )
                
                (map-set transactions
                    { transaction-id: new-transaction-id }
                    {
                        product-id: id,
                        buyer: buyer,
                        seller: seller,
                        quantity: quantity,
                        total-amount: total,
                        block-height: block-height,
                        payment-method: "STX"
                    }
                )
                
                (update-customer-metrics buyer total (get category product))
                (update-seller-metrics seller u0 quantity total)
                (update-category-stats (get category product) u0 quantity total price)
                
                (var-set total-platform-earnings (+ (var-get total-platform-earnings) total))
                (var-set transaction-counter (+ (var-get transaction-counter) u1))
                (var-set transaction-id-counter (+ new-transaction-id u1))
                
                (ok new-transaction-id))
            ERR-PRODUCT-NOT-FOUND))
)

;; Updates product price and restocks inventory
(define-public (update-product (id uint) (new-price uint) (additional-stock uint))
    (begin
        (asserts! (product-exists id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (> new-price u0) ERR-INVALID-PRICE)
        (asserts! (is-valid-stock-amount additional-stock) ERR-STOCK-LIMIT-EXCEEDED)
        
        (match (map-get? products { product-id: id })
            product
            (begin
                (asserts! (is-eq tx-sender (get seller product)) ERR-UNAUTHORIZED)
                
                (map-set products
                    { product-id: id }
                    (merge product {
                        price: new-price,
                        stock-quantity: (+ (get stock-quantity product) additional-stock)
                    })
                )
                (ok true))
            ERR-PRODUCT-NOT-FOUND))
)

;; Deactivates a product listing
(define-public (deactivate-product (id uint))
    (begin
        (asserts! (product-exists id) ERR-PRODUCT-NOT-FOUND)
        
        (match (map-get? products { product-id: id })
            product
            (begin
                (asserts! (is-eq tx-sender (get seller product)) ERR-UNAUTHORIZED)
                
                (map-set products
                    { product-id: id }
                    (merge product { is-active: false })
                )
                (ok true))
            ERR-PRODUCT-NOT-FOUND))
)

;; Updates the platform commission rate
(define-public (set-commission-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY)
        (asserts! (<= new-rate u1000) ERR-COMMISSION-TOO-HIGH)
        (var-set platform-fee-percentage new-rate)
        (ok true))
)

;; Toggles platform operational status
(define-public (toggle-platform-status)
    (begin
        (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY)
        (var-set platform-active (not (var-get platform-active)))
        (ok (var-get platform-active)))
)

;; Grants analytics access to an address
(define-public (authorize-analyst (analyst principal))
    (begin
        (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY)
        (asserts! (not (is-eq analyst admin-principal)) ERR-UNAUTHORIZED)
        (map-set analyst-permissions { analyst: analyst } { authorized: true })
        (ok true))
)

;; Revokes analytics access from an address
(define-public (revoke-analyst (analyst principal))
    (begin
        (asserts! (is-eq tx-sender admin-principal) ERR-ADMIN-ONLY)
        (asserts! (not (is-eq analyst admin-principal)) ERR-UNAUTHORIZED)
        (map-set analyst-permissions { analyst: analyst } { authorized: false })
        (ok true))
)

;; Updates customer purchase history and loyalty points
(define-private (update-customer-metrics (customer principal) (amount uint) (category (string-ascii 30)))
    (let ((profile (default-to
            {
                total-purchases: u0,
                total-spent: u0,
                first-purchase-block: block-height,
                last-purchase-block: u0,
                favorite-category: category,
                loyalty-points: u0
            }
            (map-get? customer-profiles { customer: customer }))))
        
        (map-set customer-profiles
            { customer: customer }
            {
                total-purchases: (+ (get total-purchases profile) u1),
                total-spent: (+ (get total-spent profile) amount),
                first-purchase-block: (if (is-eq (get total-purchases profile) u0) 
                                   block-height 
                                   (get first-purchase-block profile)),
                last-purchase-block: block-height,
                favorite-category: category,
                loyalty-points: (+ (get loyalty-points profile) (/ amount u100))
            }
        )
    )
)

;; Updates seller performance and reputation metrics
(define-private (update-seller-metrics (seller principal) (new-products uint) (new-sales uint) (revenue uint))
    (let ((profile (default-to
            {
                product-count: u0,
                sale-count: u0,
                total-revenue: u0,
                reputation-score: u5,
                joined-at-block: block-height,
                is-active: true
            }
            (map-get? seller-profiles { seller: seller }))))
        
        (map-set seller-profiles
            { seller: seller }
            {
                product-count: (+ (get product-count profile) new-products),
                sale-count: (+ (get sale-count profile) new-sales),
                total-revenue: (+ (get total-revenue profile) revenue),
                reputation-score: (get reputation-score profile),
                joined-at-block: (if (is-eq (get product-count profile) u0) 
                              block-height 
                              (get joined-at-block profile)),
                is-active: true
            }
        )
    )
)

;; Updates category-level performance aggregates
(define-private (update-category-stats (category (string-ascii 30)) (new-products uint) (new-sales uint) (revenue uint) (price uint))
    (let ((stats (default-to
            {
                product-count: u0,
                total-sales: u0,
                total-revenue: u0,
                average-price: u0
            }
            (map-get? category-metrics { category: category }))))
        
        (let ((updated-count (+ (get product-count stats) new-products))
              (updated-revenue (+ (get total-revenue stats) revenue)))
            
            (map-set category-metrics
                { category: category }
                {
                    product-count: updated-count,
                    total-sales: (+ (get total-sales stats) new-sales),
                    total-revenue: updated-revenue,
                    average-price: (if (> updated-count u0)
                                      (/ updated-revenue updated-count)
                                      u0)
                }
            )
        )
    )
)

;; Generates sales report for specified block range
(define-public (generate-sales-report (start-block uint) (end-block uint))
    (begin
        (asserts! (or (is-eq tx-sender admin-principal) (has-analyst-access tx-sender)) ERR-UNAUTHORIZED)
        (asserts! (<= start-block end-block) ERR-INVALID-BLOCK-RANGE)
        (ok (get-platform-stats)))
)

;; Generates detailed customer behavior report
(define-public (generate-customer-report (customer principal))
    (begin
        (asserts! (or (is-eq tx-sender admin-principal) (has-analyst-access tx-sender)) ERR-UNAUTHORIZED)
        (match (map-get? customer-profiles { customer: customer })
            profile
            (ok {
                customer: customer,
                average-order-value: (get-customer-average-order customer),
                profile: profile
            })
            ERR-PRODUCT-NOT-FOUND))
)