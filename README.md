# UniversalInvoiceX

A decentralized multi-industry invoice factoring marketplace built on the Stacks blockchain. UniversalInvoiceX enables businesses to tokenize their invoices and sell them to investors at a discount for immediate liquidity, while investors earn returns by purchasing invoices below face value.

## Overview

Invoice factoring is a financial transaction where businesses sell their accounts receivable (invoices) to third parties at a discount in exchange for immediate cash. UniversalInvoiceX brings this traditional financial instrument on-chain, creating a transparent, automated, and accessible marketplace for businesses of all sizes and industries.

## Features

- **Multi-Industry Support**: Tokenize invoices from any industry sector
- **Immediate Liquidity**: Businesses can convert outstanding invoices to immediate cash
- **Discount-Based Pricing**: Flexible discount rates up to 90% of invoice face value
- **Automated Settlements**: Smart contract handles all payment transfers and fee distributions
- **Transparent Tracking**: Complete invoice lifecycle tracking from creation to settlement
- **Investor Returns**: Investors earn the difference between purchase price and invoice face value
- **Platform Fee Management**: Configurable platform fees with owner controls
- **Comprehensive Statistics**: Built-in platform analytics and reporting
- **Metadata Support**: Optional metadata URI for additional invoice documentation

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Contract**: UniversalInvoiceX.clar

### Data Structures

#### Invoice Structure
```clarity
{
    issuer: principal,              // Business that created the invoice
    debtor-name: string-ascii,      // Name of the party owing payment
    industry: string-ascii,         // Industry classification
    invoice-amount: uint,           // Face value of the invoice
    discount-rate: uint,            // Discount in basis points (e.g., 500 = 5%)
    purchase-price: uint,           // Calculated price after discount
    due-date: uint,                 // Block height when payment is due
    status: uint,                   // Current invoice status
    purchaser: optional principal,  // Investor who purchased the invoice
    created-at: uint,               // Block height of creation
    purchased-at: optional uint,    // Block height of purchase
    paid-at: optional uint,         // Block height of payment
    metadata-uri: optional string   // URI for additional documentation
}
```

#### Invoice Status Values
- `status-active (1)`: Available for purchase
- `status-purchased (2)`: Purchased by an investor
- `status-paid (3)`: Debtor has paid the invoice
- `status-defaulted (4)`: Payment past due date

#### Platform Fee
- Default: 2.5% (250 basis points)
- Adjustable by contract owner
- Maximum: 10% (1000 basis points)
- Deducted from purchase price upon invoice purchase

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/UniversalInvoiceX.git
cd UniversalInvoiceX
```

2. Install dependencies:
```bash
cd UniversalInvoiceX_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### For Businesses (Invoice Issuers)

#### Creating an Invoice

```clarity
(contract-call? .UniversalInvoiceX create-invoice
    "Acme Corporation"           ;; debtor-name
    "Manufacturing"              ;; industry
    u1000000                     ;; invoice-amount (1,000 STX)
    u500                         ;; discount-rate (5%)
    u52560                       ;; due-date (block height ~365 days)
    (some "ipfs://Qm...")        ;; metadata-uri (optional)
)
;; Returns: (ok u1) - Invoice ID
```

**Parameters Explained**:
- `debtor-name`: Name of the customer who owes payment
- `industry`: Industry classification for categorization
- `invoice-amount`: Face value in microSTX (1 STX = 1,000,000 microSTX)
- `discount-rate`: Discount in basis points (500 = 5%, 1000 = 10%)
- `due-date`: Block height when payment is due (approximately 144 blocks per day)
- `metadata-uri`: Optional link to invoice documents (PDF, images, etc.)

**Purchase Price Calculation**:
```
Purchase Price = Invoice Amount - (Invoice Amount × Discount Rate / 10000)
Example: 1,000 STX - (1,000 × 500 / 10000) = 950 STX
```

#### Checking Your Invoices

```clarity
;; Get total invoice count
(contract-call? .UniversalInvoiceX get-issuer-invoice-count tx-sender)
;; Returns: (ok u5) - You have created 5 invoices

;; Get specific invoice by index
(contract-call? .UniversalInvoiceX get-issuer-invoice
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u0)
;; Returns: (ok u1) - Invoice ID at index 0
```

### For Investors (Invoice Purchasers)

#### Purchasing an Invoice

```clarity
(contract-call? .UniversalInvoiceX purchase-invoice u1)
;; Returns: (ok true)
;; Transfers 950 STX from purchaser to issuer (minus 2.5% platform fee)
```

**What Happens During Purchase**:
1. Contract validates invoice is active and not expired
2. Calculates platform fee (2.5% of purchase price)
3. Transfers `purchase-price - platform-fee` to invoice issuer
4. Transfers platform fee to contract owner
5. Updates invoice status to "purchased"
6. Records purchaser and timestamp

#### Marking Invoice as Paid

After receiving payment from the debtor:

```clarity
(contract-call? .UniversalInvoiceX mark-invoice-paid u1)
;; Returns: (ok true)
```

#### Marking Invoice as Defaulted

If payment is not received after due date:

```clarity
(contract-call? .UniversalInvoiceX mark-invoice-defaulted u1)
;; Returns: (ok true)
;; Can only be called after due-date block height has passed
```

#### Checking Your Investments

```clarity
;; Get total purchased invoice count
(contract-call? .UniversalInvoiceX get-purchaser-invoice-count tx-sender)
;; Returns: (ok u3) - You have purchased 3 invoices

;; Get specific invoice by index
(contract-call? .UniversalInvoiceX get-purchaser-invoice
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u0)
;; Returns: (ok u1) - Invoice ID at index 0
```

### Read-Only Functions

#### Get Invoice Details

```clarity
(contract-call? .UniversalInvoiceX get-invoice u1)
;; Returns full invoice data structure
```

#### Check Invoice Availability

```clarity
(contract-call? .UniversalInvoiceX is-invoice-available u1)
;; Returns: (ok true) if active and not expired
```

#### Calculate Purchase Price

```clarity
(contract-call? .UniversalInvoiceX calculate-purchase-price
    u1000000    ;; invoice-amount
    u500)       ;; discount-rate
;; Returns: u950000 (950 STX)
```

#### Get Platform Statistics

```clarity
;; Total invoices created
(contract-call? .UniversalInvoiceX get-platform-stat "total-invoices")

;; Total invoices purchased
(contract-call? .UniversalInvoiceX get-platform-stat "total-purchased")

;; Total invoices paid
(contract-call? .UniversalInvoiceX get-platform-stat "total-paid")

;; Total invoices defaulted
(contract-call? .UniversalInvoiceX get-platform-stat "total-defaulted")

;; Total trading volume
(contract-call? .UniversalInvoiceX get-platform-stat "total-volume")
```

#### Get Current Platform Fee

```clarity
(contract-call? .UniversalInvoiceX get-platform-fee)
;; Returns: (ok u250) - 2.5% in basis points
```

### Administrative Functions

#### Update Platform Fee (Owner Only)

```clarity
(contract-call? .UniversalInvoiceX set-platform-fee u300)
;; Sets platform fee to 3% (300 basis points)
;; Returns: (ok true)
;; Maximum allowed: u1000 (10%)
```

## Contract Functions Documentation

### Public Functions

#### `create-invoice`
Creates a new invoice token on the marketplace.

**Parameters**:
- `debtor-name` (string-ascii 100): Name of the debtor
- `industry` (string-ascii 50): Industry classification
- `invoice-amount` (uint): Face value of the invoice
- `discount-rate` (uint): Discount rate in basis points (max 9000 = 90%)
- `due-date` (uint): Block height when payment is due
- `metadata-uri` (optional string-ascii 256): URI to additional documentation

**Returns**: `(ok invoice-id)` or error

**Validations**:
- Invoice amount must be greater than 0
- Discount rate cannot exceed 90% (9000 basis points)
- Due date must be in the future

#### `purchase-invoice`
Allows investors to purchase an active invoice.

**Parameters**:
- `invoice-id` (uint): ID of the invoice to purchase

**Returns**: `(ok true)` or error

**Validations**:
- Invoice must have status "active"
- Invoice must not be expired
- Purchaser cannot be the issuer
- Purchaser must have sufficient STX balance

**Side Effects**:
- Transfers funds from purchaser to issuer (minus platform fee)
- Transfers platform fee to contract owner
- Updates invoice status to "purchased"
- Records purchaser and timestamp

#### `mark-invoice-paid`
Marks a purchased invoice as paid (called by purchaser after receiving payment).

**Parameters**:
- `invoice-id` (uint): ID of the invoice

**Returns**: `(ok true)` or error

**Validations**:
- Caller must be the invoice purchaser
- Invoice must have status "purchased"

#### `mark-invoice-defaulted`
Marks a purchased invoice as defaulted (called by purchaser after due date).

**Parameters**:
- `invoice-id` (uint): ID of the invoice

**Returns**: `(ok true)` or error

**Validations**:
- Caller must be the invoice purchaser
- Invoice must have status "purchased"
- Current block height must exceed due date

#### `set-platform-fee`
Updates the platform fee percentage (owner only).

**Parameters**:
- `new-fee-percentage` (uint): New fee in basis points

**Returns**: `(ok true)` or error

**Validations**:
- Caller must be contract owner
- Fee cannot exceed 10% (1000 basis points)

### Read-Only Functions

#### `get-invoice`
Retrieves complete invoice data.

**Parameters**: `invoice-id` (uint)
**Returns**: `(ok invoice-data)` or error

#### `get-issuer-invoice`
Gets invoice ID by issuer and index.

**Parameters**: `issuer` (principal), `index` (uint)
**Returns**: `(ok invoice-id)` or error

#### `get-issuer-invoice-count`
Returns total invoices created by an issuer.

**Parameters**: `issuer` (principal)
**Returns**: `(ok count)`

#### `get-purchaser-invoice`
Gets invoice ID by purchaser and index.

**Parameters**: `purchaser` (principal), `index` (uint)
**Returns**: `(ok invoice-id)` or error

#### `get-purchaser-invoice-count`
Returns total invoices purchased by an investor.

**Parameters**: `purchaser` (principal)
**Returns**: `(ok count)`

#### `get-platform-fee`
Returns current platform fee percentage.

**Returns**: `(ok fee-percentage)`

#### `get-invoice-nonce`
Returns the current invoice ID counter.

**Returns**: `(ok nonce)`

#### `get-platform-stat`
Retrieves platform statistics.

**Parameters**: `stat-name` (string-ascii 20)
**Returns**: `(ok value)`

**Available Stats**:
- `"total-invoices"`: Total invoices created
- `"total-purchased"`: Total invoices purchased
- `"total-paid"`: Total invoices paid
- `"total-defaulted"`: Total defaulted invoices
- `"total-volume"`: Total trading volume

#### `calculate-purchase-price`
Calculates the purchase price after applying discount.

**Parameters**: `invoice-amount` (uint), `discount-rate` (uint)
**Returns**: Calculated purchase price (uint)

#### `is-invoice-available`
Checks if an invoice is active and available for purchase.

**Parameters**: `invoice-id` (uint)
**Returns**: `(ok true/false)` or error

### Error Codes

- `u100`: Owner only operation
- `u101`: Invoice not found
- `u102`: Unauthorized operation
- `u103`: Already exists
- `u104`: Invalid amount
- `u105`: Invalid discount rate
- `u106`: Invoice already purchased
- `u107`: Invoice not purchased
- `u108`: Invoice already paid
- `u109`: Invoice expired
- `u110`: Insufficient funds
- `u111`: Invalid status

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .UniversalInvoiceX get-platform-fee)
```

### Testnet Deployment

1. Configure your `Clarinet.toml` file with testnet settings

2. Deploy using Clarinet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update `Clarinet.toml` for mainnet deployment

3. Deploy:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Configuration

After deployment, the contract owner may want to:

1. Verify the platform fee is set appropriately
2. Monitor initial transactions
3. Set up analytics tracking
4. Configure frontend integration

## Security Considerations

### Access Control
- **Invoice Creation**: Any user can create invoices
- **Invoice Purchase**: Any user except the issuer can purchase
- **Payment Marking**: Only purchaser can mark paid/defaulted
- **Fee Updates**: Only contract owner can modify platform fee

### Validation Checks
- Invoice amounts must be positive
- Discount rates capped at 90%
- Due dates must be in the future at creation
- Invoices can only be purchased once
- Status transitions are enforced
- Purchasers cannot buy their own invoices

### Fund Safety
- STX transfers use built-in `stx-transfer?` function
- Platform fees automatically distributed
- No custodial holdings (funds transfer atomically)
- All transfers wrapped in `try!` for automatic rollback on failure

### Best Practices for Users

**For Businesses**:
- Set realistic discount rates based on creditworthiness
- Provide accurate due dates
- Include metadata URIs for invoice verification
- Only tokenize legitimate invoices

**For Investors**:
- Verify invoice details before purchase
- Check debtor creditworthiness
- Consider industry and amount
- Monitor due dates
- Mark invoices as paid/defaulted promptly

### Known Limitations
- No dispute resolution mechanism built-in
- Payment verification relies on purchaser honesty
- No automated payment collection from debtors
- Invoice metadata stored off-chain (referenced by URI)
- No partial invoice purchases supported

### Recommended Enhancements for Production
- Integration with oracles for payment verification
- Multi-signature support for large invoices
- Reputation system for issuers and debtors
- Insurance or guarantee mechanisms
- Automated payment reminders
- Secondary market for invoice trading
- KYC/AML compliance integration

## Platform Statistics

The contract tracks comprehensive statistics:

- **Total Invoices**: Number of invoices created
- **Total Purchased**: Number of invoices sold
- **Total Paid**: Number of successfully paid invoices
- **Total Defaulted**: Number of defaulted invoices
- **Total Volume**: Cumulative trading volume in STX

These statistics can be queried using `get-platform-stat` function.

## License

ISC

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Acknowledgments

Built with Clarity smart contract language on the Stacks blockchain, bringing Bitcoin-grade security to invoice factoring.
