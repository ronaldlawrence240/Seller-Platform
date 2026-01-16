# Decentralized E-Commerce Platform with Integrated Analytics Engine

A comprehensive blockchain-based marketplace smart contract built on the Stacks blockchain. This contract enables merchants to list products, process sales, and gain insights into customer behavior while maintaining complete transparency and immutability.

## Overview

This smart contract provides a full-featured e-commerce platform with built-in business intelligence capabilities. It manages product listings, processes transactions, tracks customer profiles, monitors seller performance, and provides category-level analytics.

## Features

### Core Marketplace Functions
- Product listing and management
- Real-time inventory tracking
- Transaction processing with automated fee calculation
- Multi-seller support
- Category-based organization

### Analytics and Business Intelligence
- Customer purchase history and behavior tracking
- Seller performance metrics and reputation scoring
- Category performance analysis
- Loyalty points system
- Sales reporting capabilities

### Administrative Controls
- Platform fee management
- Platform activation toggle
- Analyst permission management
- Access control mechanisms

## Smart Contract Architecture

### Data Structures

**Products Map**
Stores all marketplace listings with the following attributes:
- Product name (up to 50 characters)
- Price in STX
- Stock quantity
- Category classification
- Seller principal
- Units sold
- Revenue generated
- Creation block height
- Active status

**Transactions Map**
Maintains complete purchase history including:
- Product and transaction IDs
- Buyer and seller principals
- Quantity purchased
- Total amount
- Block height
- Payment method

**Customer Profiles Map**
Tracks customer behavior:
- Total purchases and spending
- First and last purchase blocks
- Favorite category
- Loyalty points

**Seller Profiles Map**
Monitors seller performance:
- Product and sale counts
- Total revenue
- Reputation score
- Join date
- Active status

**Category Metrics Map**
Aggregates category-level data:
- Product count
- Total sales and revenue
- Average price

## Key Functions

### Public Functions

**create-product**
```clarity
(create-product (product-name (string-ascii 50)) (price uint) (stock uint) (category (string-ascii 30)))
```
Creates a new product listing. Validates price, stock limits, and category format.

**purchase-product**
```clarity
(purchase-product (id uint) (quantity uint))
```
Processes a product purchase, updates inventory, records transaction, and updates all relevant metrics.

**update-product**
```clarity
(update-product (id uint) (new-price uint) (additional-stock uint))
```
Allows sellers to modify product price and restock inventory. Only the product owner can update.

**deactivate-product**
```clarity
(deactivate-product (id uint))
```
Deactivates a product listing. Only the product owner can deactivate.

**set-commission-rate**
```clarity
(set-commission-rate (new-rate uint))
```
Admin-only function to adjust platform commission rate. Maximum rate is 10%.

**toggle-platform-status**
```clarity
(toggle-platform-status)
```
Admin-only function to enable or disable platform operations.

**authorize-analyst**
```clarity
(authorize-analyst (analyst principal))
```
Grants analytics dashboard access to specified address.

**revoke-analyst**
```clarity
(revoke-analyst (analyst principal))
```
Removes analytics access from specified address.

**generate-sales-report**
```clarity
(generate-sales-report (start-block uint) (end-block uint))
```
Generates platform statistics for specified block range. Requires admin or analyst permissions.

**generate-customer-report**
```clarity
(generate-customer-report (customer principal))
```
Creates detailed customer behavior report. Requires admin or analyst permissions.

### Read-Only Functions

**get-platform-stats**
Returns current platform statistics including total revenue, transaction count, fee percentage, and active status.

**get-product**
Retrieves complete product information by ID.

**get-transaction**
Fetches transaction details by ID.

**get-customer-profile**
Returns customer analytics profile.

**get-seller-profile**
Returns seller performance metrics.

**get-category-stats**
Retrieves category performance data.

**get-customer-average-order**
Calculates average order value for a customer.

**is-top-seller**
Determines if a product meets top seller threshold.

**has-analyst-access**
Checks if an address has analytics access.

## Error Codes

- **ERR-ADMIN-ONLY (u100)**: Unauthorized administrative access
- **ERR-PRODUCT-NOT-FOUND (u101)**: Product ID does not exist
- **ERR-DUPLICATE-ENTRY (u102)**: Entry already exists
- **ERR-INVALID-QUANTITY (u103)**: Invalid purchase quantity
- **ERR-INVALID-PRICE (u104)**: Invalid price value
- **ERR-INSUFFICIENT-STOCK (u105)**: Not enough inventory
- **ERR-UNAUTHORIZED (u106)**: Unauthorized action
- **ERR-PLATFORM-INACTIVE (u107)**: Platform is disabled
- **ERR-NAME-TOO-SHORT (u108)**: Product name is too short
- **ERR-PRODUCT-DISABLED (u109)**: Product is not active
- **ERR-COMMISSION-TOO-HIGH (u110)**: Commission rate exceeds limit
- **ERR-INVALID-BLOCK-RANGE (u111)**: Invalid block range specified
- **ERR-STOCK-LIMIT-EXCEEDED (u112)**: Stock exceeds maximum limit
- **ERR-INVALID-CATEGORY (u113)**: Invalid category name

## Platform Configuration

**Default Settings**
- Platform fee: 0.25% (25 basis points)
- Maximum stock per product: 1,000,000 units
- Maximum commission rate: 10% (1000 basis points)
- Default seller reputation: 5

**Validation Rules**
- Product names must be at least 1 character
- Prices must be greater than 0
- Stock quantities: 0 to 1,000,000
- Category names: 1 to 30 characters
- No whitespace, slashes, or quotes in categories

## Usage Examples

### Listing a Product
```clarity
(contract-call? .ecommerce-platform create-product 
  "Wireless Headphones" 
  u50000000 
  u100 
  "Electronics")
```

### Making a Purchase
```clarity
(contract-call? .ecommerce-platform purchase-product u1 u2)
```

### Updating Product Details
```clarity
(contract-call? .ecommerce-platform update-product u1 u45000000 u50)
```

### Checking Platform Statistics
```clarity
(contract-call? .ecommerce-platform get-platform-stats)
```

## Security Considerations

- Only sellers can modify their own products
- Only admin can change platform settings
- Analytics access is permission-based
- All transactions are immutable once recorded
- Stock validation prevents overselling
- Price validation ensures valid pricing

## Analytics Capabilities

The contract provides comprehensive analytics through:
- Real-time customer lifetime value tracking
- Seller performance monitoring
- Category trend analysis
- Average order value calculations
- Top product identification
- Loyalty program automation

## Administrative Best Practices

1. Review commission rates periodically
2. Monitor platform earnings and transaction volumes
3. Grant analyst access selectively
4. Use platform toggle for maintenance windows
5. Regularly audit seller reputations
6. Track category performance for market insights