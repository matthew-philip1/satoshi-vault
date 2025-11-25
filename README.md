# SatoshiVault Protocol

## Overview

SatoshiVault is a revolutionary cross-chain collateralized lending ecosystem powering the next generation of Bitcoin-native DeFi solutions. Built on Stacks, SatoshiVault leverages Bitcoin's security to provide institutional-grade lending infrastructure with robust risk management.

This protocol enables Bitcoin holders to unlock liquidity without sacrificing custody through a system of collateralized loans, dynamic interest rates, and trustless liquidation mechanisms.

## Key Features

- **Secure Collateralized Lending**: Deposit STX as collateral to borrow assets while maintaining a minimum collateral ratio
- **Dynamic Interest Rate Model**: Optimized interest rates based on market conditions
- **Trustless Liquidation System**: Automated liquidation process when collateral ratios fall below threshold
- **Advanced Risk Management**: Multiple safety mechanisms to protect the protocol and its users
- **Transparent Governance**: Protocol parameters can be adjusted through controlled administration

## Protocol Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| MIN_COLLATERAL_RATIO | 150% | Minimum required collateral-to-loan ratio |
| LIQUIDATION_THRESHOLD | 130% | Ratio at which loans become eligible for liquidation |
| LIQUIDATION_PENALTY | 10% | Fee charged during liquidation process |
| PRICE_VALIDITY_PERIOD | 3600 | Oracle price freshness window (in blocks) |
| MAX_FEE_PERCENTAGE | 10% | Maximum protocol fee ceiling |

## Core Functions

### Collateral Management

```clarity
(define-public (deposit-collateral (amount uint)))
(define-public (withdraw-collateral (amount uint)))
```

### Loan Operations

```clarity
(define-public (borrow (amount uint)))
(define-public (repay-loan (amount uint)))
```

### Liquidation Process

```clarity
(define-public (liquidate (user principal)))
```

### Oracle Integration

```clarity
(define-public (update-btc-price (new-price-in-cents uint)))
```

### Protocol Administration

```clarity
(define-public (update-protocol-fee (new-fee uint)))
(define-public (toggle-protocol-pause))
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed for local development and testing
- Basic understanding of [Clarity language](https://docs.stacks.co/docs/write-smart-contracts/clarity-language/) and [Stacks blockchain](https://www.stacks.co/)

### Local Development

1. Clone the repository:

```bash
git clone https://github.com/mary-savi/satoshi-vault.git
cd satoshi-vault
```

1. Install dependencies:

```bash
npm install
```

1. Run tests:

```bash
npm test
```

1. Check contracts:

```bash
clarinet check
```

## Security Considerations

SatoshiVault prioritizes security through:

- Comprehensive error handling and input validation
- Safe math operations to prevent overflow/underflow
- Authorization checks for admin functions
- Strict collateral ratio enforcement
- Price validity checks for oracle data

## Error Codes

| Code | Description |
|------|-------------|
| 100 | Unauthorized access attempt |
| 101 | Insufficient account balance |
| 102 | Invalid transaction amount |
| 103 | Collateral ratio violation |
| 104 | Non-existent loan reference |
| 105 | Duplicate loan creation attempt |
| 106 | Premature liquidation attempt |
| 107 | Stale oracle price data |
| 108 | Zero value transaction |
| 109 | Fee exceeds maximum threshold |
| 110 | Price data outside acceptable bounds |
| 111 | Amount causes arithmetic overflow |
| 112 | Collateral amount too large |
| 113 | Borrow amount too large |

## Contributing

We welcome contributions to SatoshiVault! Please feel free to submit issues, pull requests, or reach out to the development team with questions.
