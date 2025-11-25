# CharityFuel

A decentralized nonprofit platform built on the Stacks blockchain that enables transparent charitable giving through a novel gas token mechanism. Donors purchase CharityFuel tokens with STX, and proceeds are automatically split between the donation pool and operational costs, ensuring sustainable platform operations while maximizing charitable impact.

## Overview

CharityFuel revolutionizes charitable giving by creating a transparent, blockchain-based donation system where:
- Donors purchase gas tokens (CharityFuel tokens) using STX
- Each purchase automatically splits funds between operational costs and the donation pool
- Donors use their gas tokens to make donations to approved charities
- All transactions are recorded immutably on the Stacks blockchain
- Complete transparency in fund allocation and charity disbursements

## Features

### Core Functionality
- **Gas Token Purchase**: Donors buy CharityFuel tokens with STX at a fixed rate (1 token = 1 STX)
- **Automated Fund Splitting**: Purchases are automatically divided between operational costs and donation pool based on configurable percentage
- **Token-Based Donations**: Donors burn their gas tokens to trigger STX transfers to approved charities
- **Charity Management**: Owner-controlled whitelist system for approved charitable organizations
- **Donor Tracking**: Comprehensive statistics tracking for each donor's contributions
- **Charity Analytics**: Detailed records of funds received by each charity

### Administrative Controls
- **Operational Cost Configuration**: Adjustable percentage allocation for platform sustainability
- **Charity Approval System**: Add, deactivate, and reactivate approved charities
- **Fund Withdrawal**: Secure withdrawal mechanism for operational funds
- **Owner-Only Functions**: Protected administrative functions restricted to contract owner

### Transparency Features
- **Real-Time Balance Queries**: Check gas token balances for any account
- **Pool Visibility**: Public visibility of donation pool and operational fund balances
- **Purchase Split Calculator**: Preview exactly how funds will be allocated before purchase
- **Donor Statistics**: Track individual donor purchase and donation history
- **Charity Records**: View total funds received by each charity

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Token Details
- **Token Name**: charity-fuel-token
- **Token Type**: Fungible Token (FT)
- **Price**: 1 STX per token (1,000,000 microSTX)
- **Supply**: Unlimited (minted on purchase, burned on donation)

### Contract Architecture

#### Data Storage
- **Fungible Token**: charity-fuel-token (SIP-010 compatible)
- **Data Variables**:
  - `operational-cost-percentage`: Operational cost in basis points (default: 1000 = 10%)
  - `total-operational-funds`: Total STX collected for operations
  - `total-donation-pool`: Total STX available for donations
  - `total-tokens-purchased`: Cumulative gas tokens purchased

#### Data Maps
- **donor-stats**: Tracks each donor's purchase history, donations, and last purchase block
- **approved-charities**: Manages charity whitelist with activation status and received amounts

#### Error Codes
- `u100`: Owner-only function called by non-owner
- `u101`: Insufficient balance
- `u102`: Invalid amount (zero or negative)
- `u103`: Invalid percentage (exceeds 100%)
- `u104`: Not enough STX in donation pool
- `u105`: Transfer failed
- `u106`: Invalid or inactive recipient

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed (v1.0.0 or later)
- [Stacks CLI](https://docs.stacks.co/build-apps/references/stacks-cli) for deployment
- Node.js (optional, for testing scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CharityFuel
```

2. Navigate to the contract directory:
```bash
cd CharityFuel_contract
```

3. Verify contract syntax:
```bash
clarinet check
```

4. Run the development console:
```bash
clarinet console
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Donors

#### Purchase Gas Tokens
```clarity
;; Purchase 10 CharityFuel tokens (costs 10 STX)
(contract-call? .CharityFuel purchase-gas-tokens u10)
```

#### Check Your Token Balance
```clarity
;; Check your gas token balance
(contract-call? .CharityFuel get-balance tx-sender)
```

#### Preview Purchase Split
```clarity
;; See how 10 tokens worth of STX will be split
(contract-call? .CharityFuel calculate-purchase-split u10)
;; Returns: {total-stx: u10000000, operational: u1000000, donation: u9000000}
```

#### Make a Donation
```clarity
;; Donate 5 tokens worth of STX to an approved charity
(contract-call? .CharityFuel donate u5 'SP2...CHARITY-ADDRESS)
```

#### View Your Donation History
```clarity
;; Check your donor statistics
(contract-call? .CharityFuel get-donor-stats tx-sender)
;; Returns: {total-purchased: u15, total-donated: u5, last-purchase-block: u12345}
```

### For Contract Owner

#### Add an Approved Charity
```clarity
;; Add a new charity to the whitelist
(contract-call? .CharityFuel add-charity 'SP2...CHARITY-ADDRESS)
```

#### Deactivate a Charity
```clarity
;; Temporarily deactivate a charity
(contract-call? .CharityFuel deactivate-charity 'SP2...CHARITY-ADDRESS)
```

#### Reactivate a Charity
```clarity
;; Reactivate a previously deactivated charity
(contract-call? .CharityFuel reactivate-charity 'SP2...CHARITY-ADDRESS)
```

#### Adjust Operational Cost Percentage
```clarity
;; Set operational cost to 15% (1500 basis points)
(contract-call? .CharityFuel set-operational-cost u1500)
```

#### Withdraw Operational Funds
```clarity
;; Withdraw 5 STX from operational funds
(contract-call? .CharityFuel withdraw-operational-funds u5000000)
```

### Query Functions

#### Check Charity Status
```clarity
;; View charity information
(contract-call? .CharityFuel get-charity-info 'SP2...CHARITY-ADDRESS)
;; Returns: {total-received: u50000000, is-active: true}
```

#### View Platform Statistics
```clarity
;; Get total donation pool
(contract-call? .CharityFuel get-donation-pool)

;; Get total operational funds
(contract-call? .CharityFuel get-operational-funds)

;; Get total tokens purchased
(contract-call? .CharityFuel get-total-tokens-purchased)

;; Get current operational cost percentage
(contract-call? .CharityFuel get-operational-cost-percentage)
```

## Contract Functions Documentation

### Public Functions

#### `purchase-gas-tokens (amount uint)`
Purchase CharityFuel tokens by sending STX to the contract.

**Parameters:**
- `amount`: Number of gas tokens to purchase

**Returns:** `(response uint uint)`
- Success: Number of tokens minted
- Error: Error code if validation fails

**Behavior:**
- Transfers STX from caller to contract (amount * 1 STX per token)
- Splits funds between operational costs and donation pool
- Mints gas tokens to caller
- Updates donor statistics

**Requirements:**
- Amount must be greater than 0
- Caller must have sufficient STX balance

---

#### `donate (amount uint) (recipient principal)`
Donate to an approved charity by burning gas tokens.

**Parameters:**
- `amount`: Number of gas tokens to burn
- `recipient`: Principal address of the charity

**Returns:** `(response uint uint)`
- Success: Amount of STX transferred (in microSTX)
- Error: Error code if validation fails

**Behavior:**
- Burns caller's gas tokens
- Transfers equivalent STX from donation pool to charity
- Updates donor and charity statistics

**Requirements:**
- Amount must be greater than 0
- Recipient must be an approved and active charity
- Caller must have sufficient gas token balance
- Donation pool must have sufficient STX

---

#### `add-charity (charity principal)`
Add a new charity to the approved list.

**Parameters:**
- `charity`: Principal address of the charity to approve

**Returns:** `(response bool uint)`
- Success: true
- Error: Error code if caller is not owner

**Access:** Owner only

---

#### `deactivate-charity (charity principal)`
Temporarily deactivate a charity from receiving donations.

**Parameters:**
- `charity`: Principal address of the charity to deactivate

**Returns:** `(response bool uint)`
- Success: true
- Error: Error code if charity doesn't exist or caller is not owner

**Access:** Owner only

---

#### `reactivate-charity (charity principal)`
Reactivate a previously deactivated charity.

**Parameters:**
- `charity`: Principal address of the charity to reactivate

**Returns:** `(response bool uint)`
- Success: true
- Error: Error code if charity doesn't exist or caller is not owner

**Access:** Owner only

---

#### `set-operational-cost (new-percentage uint)`
Update the operational cost percentage.

**Parameters:**
- `new-percentage`: New percentage in basis points (100 = 1%, 10000 = 100%)

**Returns:** `(response bool uint)`
- Success: true
- Error: Error code if percentage > 10000 or caller is not owner

**Access:** Owner only

---

#### `withdraw-operational-funds (amount uint)`
Withdraw STX from operational funds to owner's address.

**Parameters:**
- `amount`: Amount of microSTX to withdraw

**Returns:** `(response uint uint)`
- Success: Amount withdrawn
- Error: Error code if insufficient funds or caller is not owner

**Access:** Owner only

---

### Read-Only Functions

#### `get-balance (account principal)`
Get the gas token balance of an account.

**Parameters:**
- `account`: Principal address to query

**Returns:** `(response uint uint)` - Token balance

---

#### `get-total-supply ()`
Get the total supply of gas tokens currently in circulation.

**Returns:** `(response uint uint)` - Total supply

---

#### `get-donor-stats (donor principal)`
Get comprehensive statistics for a donor.

**Parameters:**
- `donor`: Principal address of the donor

**Returns:** `(response (optional {total-purchased: uint, total-donated: uint, last-purchase-block: uint}) uint)`

---

#### `get-charity-info (charity principal)`
Get information about a charity.

**Parameters:**
- `charity`: Principal address of the charity

**Returns:** `(response (optional {total-received: uint, is-active: bool}) uint)`

---

#### `get-operational-cost-percentage ()`
Get the current operational cost percentage in basis points.

**Returns:** `(response uint uint)` - Percentage (1000 = 10%)

---

#### `get-operational-funds ()`
Get the total operational funds available.

**Returns:** `(response uint uint)` - Amount in microSTX

---

#### `get-donation-pool ()`
Get the total donation pool available.

**Returns:** `(response uint uint)` - Amount in microSTX

---

#### `get-total-tokens-purchased ()`
Get the cumulative number of tokens purchased.

**Returns:** `(response uint uint)` - Total tokens

---

#### `get-token-price ()`
Get the token price in microSTX.

**Returns:** `(response uint uint)` - Price (1000000 = 1 STX)

---

#### `get-contract-owner ()`
Get the contract owner's principal address.

**Returns:** `(response principal uint)` - Owner address

---

#### `calculate-purchase-split (token-amount uint)`
Calculate how STX would be split for a token purchase.

**Parameters:**
- `token-amount`: Number of tokens to calculate for

**Returns:** `(response {total-stx: uint, operational: uint, donation: uint} uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .CharityFuel get-contract-owner)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Or deploy manually using Stacks CLI:
```bash
stacks deploy contracts/CharityFuel.clar --testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly before mainnet deployment

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify the deployment:
```bash
clarinet contracts verify <CONTRACT-ID> --mainnet
```

### Post-Deployment Checklist

1. Verify contract ownership
2. Set appropriate operational cost percentage
3. Add initial approved charities
4. Test token purchase and donation flows
5. Monitor contract balance and pool allocations
6. Set up event monitoring for donations

## Security Notes

### Access Control
- **Owner-Only Functions**: Critical administrative functions are restricted to the contract owner (deployer)
- **Immutable Ownership**: Contract owner is set at deployment and cannot be changed
- **Charity Whitelist**: Only approved charities can receive donations, preventing fraud

### Fund Safety
- **Separate Pool Accounting**: Operational funds and donation pool are tracked separately
- **Balance Validation**: All transfers validate sufficient balances before execution
- **Atomic Operations**: Token minting, burning, and STX transfers happen atomically
- **No Reentrancy**: Clarity's design prevents reentrancy attacks

### Operational Considerations
- **Fixed Token Price**: 1 token = 1 STX ratio is hardcoded and cannot be manipulated
- **Basis Points**: Operational cost uses basis points (10000 = 100%) to prevent precision loss
- **Charity Deactivation**: Owner can disable charities without losing donation records
- **STX Custody**: Contract holds STX in pools; ensure proper operational fund management

### Best Practices for Operators

1. **Regular Audits**: Monitor donation pool and operational fund balances
2. **Charity Vetting**: Thoroughly vet charities before adding to approved list
3. **Operational Cost Management**: Keep operational percentage reasonable and transparent
4. **Timely Withdrawals**: Regularly withdraw operational funds to secure addresses
5. **Emergency Response**: Have procedures for deactivating compromised charities
6. **Transparency**: Publish operational cost usage and charity disbursement reports

### Known Limitations

1. **No Token Transfers**: Gas tokens cannot be transferred between users (by design)
2. **No Refunds**: Token purchases are final; ensure donors understand the commitment
3. **Owner Privileges**: Contract owner has significant control; consider multi-sig for production
4. **Price Immutability**: Token price is fixed at deployment and cannot be changed
5. **Gas Costs**: All Stacks transaction fees are paid by transaction initiators

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit by Clarity experts
- Stress testing with large token amounts
- Review of operational cost withdrawal procedures
- Multi-signature wallet for owner functions
- Time-locked administrative actions for critical changes

## License

This project's license should be specified here by the project maintainer.

## Contributing

Contributions are welcome. Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request with detailed description

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review the Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community and Clarinet development team for their tools and documentation.
