# KoloFi - Decentralized Savings Circle Platform

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Clarity](https://img.shields.io/badge/clarity-2.0-purple.svg)
![Stacks](https://img.shields.io/badge/stacks-blockchain-orange.svg)

## 📖 Overview

KoloFi is a decentralized savings and lending circle platform built on the Stacks blockchain using Clarity smart contracts. The name "Kolo" comes from various African languages meaning "circle" or "group," representing the community-driven nature of rotating savings and credit associations (ROSCAs).

KoloFi enables users to create and participate in trustless savings circles where members contribute regular amounts and take turns receiving the pooled funds, all managed transparently on-chain.

## 🌟 Features

- **Create Savings Circles**: Set up customized savings groups with defined contribution amounts and member limits
- **Join Existing Circles**: Participate in multiple savings circles simultaneously
- **Automated Contributions**: Make secure, on-chain contributions each round
- **Fair Payout System**: Transparent recipient selection and automated fund distribution
- **Round Management**: Systematic progression through savings rounds
- **Member Tracking**: Complete history of contributions and payouts
- **Trustless Operations**: Smart contract enforced rules eliminate need for trusted intermediaries

## 🏗️ Architecture

### Core Components

```
KoloFi Smart Contract
├── Circle Management
│   ├── Circle Creation
│   ├── Circle Activation
│   └── Circle Completion
├── Member Management
│   ├── Join Circles
│   ├── Track Membership
│   └── Member Status
├── Contribution System
│   ├── Round Contributions
│   ├── Contribution Tracking
│   └── Payment Processing
└── Payout System
    ├── Recipient Selection
    ├── Claim Processing
    └── Fund Distribution
```

### Data Structures

#### Circles Map
```clarity
{
    creator: principal,
    name: string-ascii,
    contribution-amount: uint,
    max-members: uint,
    current-members: uint,
    current-round: uint,
    total-rounds: uint,
    is-active: bool,
    is-complete: bool,
    created-at: uint
}
```

#### Circle Members Map
```clarity
{
    join-round: uint,
    position: uint,
    total-contributed: uint,
    has-received: bool,
    is-active: bool
}
```

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet deployment
- Node.js (v16 or higher) - For testing scripts

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/yourusername/kolofi.git
cd kolofi
```

2. **Initialize Clarinet project**
```bash
clarinet new kolofi-project
cd kolofi-project
```

3. **Add the contract**
```bash
# Copy the kolofi.clar file to contracts directory
cp ../kolofi.clar contracts/
```

4. **Check syntax**
```bash
clarinet check
```

5. **Run tests**
```bash
clarinet test
```

## 📝 Usage Guide

### Creating a Savings Circle

```clarity
;; Create a circle with:
;; - Name: "Monthly Savings"
;; - Contribution: 1000000 micro-STX (1 STX)
;; - Max Members: 10

(contract-call? .kolofi create-circle "Monthly Savings" u1000000 u10)
;; Returns: (ok u0) where u0 is the circle-id
```

### Joining a Circle

```clarity
;; Join circle with ID 0
(contract-call? .kolofi join-circle u0)
;; Returns: (ok true)
```

### Contributing to Current Round

```clarity
;; Contribute to circle 0
(contract-call? .kolofi contribute u0)
;; Returns: (ok true)
;; Automatically transfers STX from your wallet to contract
```

### Setting Round Recipient (Circle Creator Only)

```clarity
;; Set recipient for current round of circle 0
(contract-call? .kolofi set-round-recipient u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

### Claiming Payout

```clarity
;; Claim payout if you're the designated recipient
(contract-call? .kolofi claim-payout u0)
;; Returns: (ok u10000000) - amount claimed in micro-STX
```

### Advancing to Next Round (Circle Creator Only)

```clarity
;; Move to next round for circle 0
(contract-call? .kolofi advance-round u0)
;; Returns: (ok true)
```

## 🔍 Read-Only Functions

### Get Circle Information

```clarity
(contract-call? .kolofi get-circle u0)
;; Returns circle details or none
```

### Get Member Information

```clarity
(contract-call? .kolofi get-member-info u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns member details for specified circle
```

### Get Round Contribution

```clarity
(contract-call? .kolofi get-round-contribution u0 u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns contribution details for specific round
```

### Get Round Recipient

```clarity
(contract-call? .kolofi get-round-recipient u0 u1)
;; Returns recipient information for specified round
```

### Get Member's Circles

```clarity
(contract-call? .kolofi get-member-circle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u0)
;; Returns circle-id at specified index
```

### Get Total Circles for Member

```clarity
(contract-call? .kolofi get-member-total-circles 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns total number of circles member has joined
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract/circle owner |
| u101 | err-not-found | Circle or record not found |
| u102 | err-already-exists | Member already joined circle |
| u103 | err-not-member | Sender is not a circle member |
| u104 | err-insufficient-funds | Contribution amount too low |
| u105 | err-circle-full | Circle has reached max members |
| u106 | err-circle-not-active | Circle is not active |
| u107 | err-already-contributed | Already contributed this round |
| u108 | err-not-recipient | Not the designated recipient |
| u109 | err-already-claimed | Payout already claimed |
| u110 | err-round-not-complete | Current round not finished |
| u111 | err-circle-complete | Circle has completed all rounds |
| u112 | N/A | Invalid member count (must be 3-20) |
| u113 | N/A | Member already received payout |

## 🔒 Security Features

### Access Control
- Circle creators control recipient selection and round advancement
- Only designated recipients can claim payouts
- Members can only contribute to circles they've joined

### Financial Safety
- Automatic STX transfer validation
- Prevention of double contributions
- Locked funds until proper claim conditions met
- No fund extraction except through valid claims

### State Management
- Immutable contribution records
- Transparent round tracking
- Automated circle lifecycle management
- Member status validation on all operations

## 🧪 Testing

### Unit Tests

Create a test file `tests/kolofi_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Can create a savings circle",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        let block = chain.mineBlock([
            Tx.contractCall(
                'kolofi',
                'create-circle',
                [
                    types.ascii("Test Circle"),
                    types.uint(1000000),
                    types.uint(5)
                ],
                deployer.address
            )
        ]);
        
        block.receipts[0].result.expectOk().expectUint(0);
    }
});

Clarinet.test({
    name: "Can join a circle",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const wallet1 = accounts.get('wallet_1')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('kolofi', 'create-circle',
                [types.ascii("Test"), types.uint(1000000), types.uint(5)],
                deployer.address
            ),
            Tx.contractCall('kolofi', 'join-circle',
                [types.uint(0)],
                wallet1.address
            )
        ]);
        
        block.receipts[1].result.expectOk().expectBool(true);
    }
});
```

Run tests:
```bash
clarinet test
```

## 📊 Use Cases

### 1. Community Savings Groups
Perfect for communities looking to save together for common goals or individual needs.

### 2. Small Business Financing
Entrepreneurs can pool resources and take turns accessing capital for business growth.

### 3. Emergency Fund Pools
Create safety net circles where members contribute to help each other during emergencies.

### 4. Group Investment Clubs
Pool funds for investment opportunities with transparent, automated management.

## 🛣️ Roadmap

- [x] Core circle creation and management
- [x] Member contribution system
- [x] Payout claiming mechanism
- [ ] Reputation system for members
- [ ] Default handling and insurance pools
- [ ] Multi-token support (SIP-010 tokens)
- [ ] Governance features for circle rules
- [ ] Mobile-friendly web interface
- [ ] Analytics dashboard
- [ ] Social features and referrals

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

### Coding Standards
- Follow Clarity best practices
- Add comprehensive tests for new features
- Update documentation for API changes
- Use clear, descriptive variable names