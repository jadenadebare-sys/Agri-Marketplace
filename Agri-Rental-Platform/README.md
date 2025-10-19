# Agricultural Equipment Marketplace Smart Contract

## Overview

A decentralized peer-to-peer marketplace for renting agricultural equipment built on the Stacks blockchain. This smart contract provides a complete solution for equipment owners to list their assets and for farmers to rent equipment with built-in escrow, reputation management, and dispute resolution mechanisms.

## Features

### Core Functionality
- Equipment listing and registration
- Rental agreement management
- Automated escrow services
- Security deposit handling
- Rental period extensions
- Equipment status tracking

### Trust and Safety
- User reputation scoring system
- Equipment rating and review system
- Dispute filing and resolution
- User verification system
- Administrative oversight capabilities

### Platform Management
- Configurable service fees
- Emergency rental cancellation
- Equipment availability management
- Dynamic pricing updates

## Contract Architecture

### Data Structures

#### Equipment Registry
Stores information about listed equipment including:
- Owner details
- Equipment name, description, and category
- Rental pricing and security deposit
- Availability status
- Location information
- Rating scores and rental history

#### Rental Agreements
Tracks active and completed rentals with:
- Equipment and party information
- Rental duration and pricing
- Security deposit amounts
- Transaction status
- Timeline information

#### User Profiles
Maintains reputation data including:
- Reputation score (0-1000 scale)
- Transaction history
- Success rate
- Verification status

#### Reviews and Disputes
- Equipment ratings (1-5 stars)
- Review comments
- Dispute records and resolutions

## Status Codes

### Equipment Status
- `0` - Available
- `1` - Currently Rented
- `2` - Under Maintenance
- `3` - Decommissioned

### Rental Status
- `0` - Active
- `1` - Completed
- `2` - Overdue
- `3` - Cancelled

## Public Functions

### Equipment Management

#### `list-equipment-for-rent`
Register new equipment for rental.

**Parameters:**
- `equipment-name` (string-ascii 100) - Name of the equipment
- `equipment-description` (string-ascii 500) - Detailed description
- `category-type` (string-ascii 50) - Equipment category
- `price-per-day` (uint) - Daily rental rate in microSTX
- `required-deposit` (uint) - Security deposit amount in microSTX
- `equipment-location` (string-ascii 200) - Location information

**Returns:** Equipment ID

#### `modify-equipment-availability`
Update equipment availability status (owner only).

**Parameters:**
- `equipment-id` (uint) - Equipment identifier
- `updated-status` (uint) - New status code

#### `adjust-equipment-pricing`
Modify rental rates and deposit requirements (owner only).

**Parameters:**
- `equipment-id` (uint) - Equipment identifier
- `updated-daily-rate` (uint) - New daily rate
- `updated-deposit` (uint) - New deposit amount

### Rental Operations

#### `initiate-equipment-rental`
Start a new rental agreement.

**Parameters:**
- `equipment-id` (uint) - Equipment to rent
- `duration-in-days` (uint) - Rental period (1-365 days)

**Payment:** Transfers security deposit to escrow and rental payment to owner

**Returns:** Rental transaction ID

#### `complete-equipment-return`
Finalize rental and return equipment (renter only).

**Parameters:**
- `rental-id` (uint) - Rental transaction identifier

**Returns:** Security deposit to renter, updates reputation

#### `prolong-rental-period`
Extend active rental with additional payment.

**Parameters:**
- `rental-id` (uint) - Rental transaction identifier
- `extra-days` (uint) - Additional days to extend

### Reviews and Reputation

#### `post-equipment-review`
Submit rating and review for equipment.

**Parameters:**
- `equipment-id` (uint) - Equipment identifier
- `star-rating` (uint) - Rating (1-5)
- `review-text` (string-ascii 500) - Review comment

### Dispute Resolution

#### `file-rental-dispute`
Initiate dispute for rental transaction.

**Parameters:**
- `rental-id` (uint) - Disputed rental identifier
- `dispute-description` (string-ascii 500) - Reason for dispute

**Returns:** Dispute case ID

#### `adjudicate-dispute`
Resolve dispute (administrator only).

**Parameters:**
- `dispute-id` (uint) - Dispute identifier
- `rule-for-complainant` (bool) - Decision outcome

### Administrative Functions

#### `configure-service-fee`
Set platform commission rate (administrator only).

**Parameters:**
- `new-fee-percentage` (uint) - Fee percentage (0-20%)

#### `grant-user-verification`
Verify user account (administrator only).

**Parameters:**
- `user-address` (principal) - User to verify

#### `emergency-cancel-rental`
Cancel active rental in emergencies (administrator only).

**Parameters:**
- `rental-id` (uint) - Rental to cancel

## Read-Only Functions

### Query Functions

- `fetch-equipment-details` - Get equipment information
- `fetch-rental-details` - Get rental transaction details
- `fetch-user-profile` - Get user reputation and statistics
- `fetch-equipment-review` - Get specific review
- `fetch-dispute-details` - Get dispute information
- `fetch-platform-fee-rate` - Get current service fee
- `fetch-marketplace-statistics` - Get platform statistics

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks permission |
| 101 | ERR-EQUIPMENT-DOES-NOT-EXIST | Invalid equipment ID |
| 102 | ERR-EQUIPMENT-CURRENTLY-UNAVAILABLE | Equipment not available |
| 103 | ERR-RENTAL-RECORD-NOT-FOUND | Invalid rental ID |
| 104 | ERR-ACTIVE-RENTAL-EXISTS | Rental already active |
| 105 | ERR-PAYMENT-AMOUNT-INSUFFICIENT | Insufficient payment |
| 106 | ERR-NO-ACTIVE-RENTAL | No active rental found |
| 107 | ERR-RENTAL-PERIOD-EXCEEDED | Rental period invalid |
| 108 | ERR-INVALID-RENTAL-DURATION | Duration out of range |
| 109 | ERR-EQUIPMENT-CURRENTLY-IN-USE | Equipment in use |
| 110 | ERR-INVALID-DEPOSIT-AMOUNT | Invalid deposit/rate |
| 111 | ERR-DISPUTE-RECORD-EXISTS | Dispute already exists |
| 112 | ERR-UNAUTHORIZED-PARTY | Not a party to transaction |
| 113 | ERR-RATING-OUT-OF-RANGE | Rating must be 1-5 |
| 114 | ERR-EQUIPMENT-REGISTRATION-EXISTS | Equipment already registered |
| 115 | ERR-INVALID-INPUT-PROVIDED | Invalid input parameter |

## Configuration

### Default Settings
- Minimum rental duration: 1 day
- Maximum rental duration: 365 days
- Default service fee: 5%
- Maximum service fee: 20%
- Initial reputation score: 100
- Block estimation: 144 blocks per day

### Reputation System
- Successful transaction: +10 points (max 1000)
- Failed transaction: -5 points (min 0)
- Starting score: 100 points