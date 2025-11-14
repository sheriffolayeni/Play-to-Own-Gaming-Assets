# Play-to-Own Gaming Assets Smart Contract

A comprehensive Clarity smart contract for blockchain-based gaming asset ownership, trading, and play-to-earn mechanics on the Stacks blockchain.

## Overview

This contract enables true ownership of in-game assets as NFTs, allowing players to mint, trade, and earn from their gaming achievements. It features a built-in marketplace with royalty support, ensuring creators benefit from secondary sales.

## Key Features

### 🎮 Asset Management
- **Mint Gaming Assets**: Create unique assets with custom attributes (name, type, rarity, power level)
- **Transfer Ownership**: Send assets to other players
- **Lock/Unlock Mechanism**: Prevent trading during active gameplay
- **Metadata Support**: Store asset data via URI references

### 💰 Marketplace
- **List for Sale**: Set custom prices for assets
- **Peer-to-Peer Trading**: Direct buying/selling between players
- **Creator Royalties**: Up to 10% royalty on secondary sales
- **Platform Fees**: 2.5% marketplace fee (adjustable by admin)

### 🏆 Play-to-Earn
- **Reward Claims**: Claim rewards with 144-block cooldown (≈24 hours)
- **Achievement System**: Framework for milestone-based rewards
- **Player Statistics**: Track earnings, spending, and asset portfolio

### 🔐 Security
- **Input Validation**: All user inputs are validated and sanitized
- **Platform Pause**: Emergency stop mechanism
- **Authorization Checks**: Owner-only operations
- **Balance Verification**: Prevents overspending

## Smart Contract Functions

### Public Functions

#### Asset Operations
```clarity
(mint-asset name asset-type rarity power-level metadata-uri royalty-percent)
```
Creates a new gaming asset. Royalty percent in basis points (100 = 1%).

```clarity
(transfer-asset asset-id recipient)
```
Transfers asset ownership to another principal.

```clarity
(lock-asset asset-id) / (unlock-asset asset-id)
```
Lock or unlock an asset to prevent/allow trading.

#### Marketplace Operations
```clarity
(list-for-sale asset-id price)
```
List an asset for sale at specified price.

```clarity
(delist-from-sale asset-id)
```
Remove asset from marketplace.

```clarity
(buy-asset asset-id)
```
Purchase a listed asset (requires sufficient balance).

#### Financial Operations
```clarity
(deposit-funds amount)
```
Deposit STX tokens into internal balance.

```clarity
(withdraw-funds amount)
```
Withdraw STX tokens from internal balance.

```clarity
(claim-play-reward reward-amount)
```
Claim play-to-earn rewards (24-hour cooldown).

#### Admin Functions
```clarity
(set-marketplace-fee new-fee)
```
Adjust marketplace fee (owner only).

```clarity
(toggle-platform-pause)
```
Enable/disable platform operations (owner only).

```clarity
(set-achievement-reward achievement-id reward-amount required-assets)
```
Configure achievement rewards (owner only).

### Read-Only Functions
```clarity
(get-asset asset-id)
(get-asset-owner asset-id)
(get-listing asset-id)
(get-user-balance user)
(get-user-stats user)
(get-marketplace-fee)
(is-platform-paused)
(get-rental-info asset-id)
```

## Data Structures

### Asset Properties
- **owner**: Current asset owner
- **name**: Asset name (max 50 chars)
- **asset-type**: Category (max 20 chars)
- **rarity**: Rarity tier (max 10 chars)
- **power-level**: Numeric power rating
- **created-at**: Block height of creation
- **metadata-uri**: External metadata link (max 256 chars)
- **locked**: Trading lock status
- **royalty-percent**: Creator royalty (basis points)
- **creator**: Original minter

### User Statistics
- **total-assets**: Number of assets owned
- **total-earned**: Cumulative earnings
- **total-spent**: Cumulative spending
- **achievements**: Achievement count
- **last-reward-claim**: Last claim block height

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only operation |
| u101 | Asset/listing not found |
| u102 | Already exists |
| u103 | Unauthorized |
| u104 | Insufficient balance |
| u105 | Invalid price |
| u106 | Asset not for sale |
| u107 | Self-transfer prohibited |
| u108 | Asset is locked |
| u109 | Invalid royalty percentage |
| u110 | Cooldown still active |
| u111 | Invalid input |
| u999 | Platform paused |

## Usage Examples

### Minting an Asset
```clarity
(contract-call? .play-to-own mint-asset 
  "Legendary Sword" 
  "weapon" 
  "legendary" 
  u9500 
  "ipfs://QmXyz..." 
  u500) ;; 5% royalty
```

### Listing for Sale
```clarity
(contract-call? .play-to-own list-for-sale u1 u1000000) ;; 1 STX
```

### Buying an Asset
```clarity
;; First deposit funds
(contract-call? .play-to-own deposit-funds u1000000)

;; Then purchase
(contract-call? .play-to-own buy-asset u1)
```

## Security Considerations

1. **Input Validation**: All inputs are validated before processing
2. **Reentrancy Protection**: Uses Clarity's built-in safety features
3. **Access Control**: Admin functions restricted to contract owner
4. **Balance Checks**: Prevents overdraft and arithmetic overflow
5. **Asset Locking**: Prevents manipulation during gameplay

## Deployment

Deploy using Clarinet or Stacks CLI:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Testing

Run unit tests with Clarinet:
```bash
clarinet test
```

## Integration Guide

### For Game Developers
1. Mint assets when players earn/purchase items
2. Lock assets during active gameplay
3. Unlock assets after game sessions
4. Integrate marketplace for player trading

### For Players
1. Deposit STX to participate in marketplace
2. Buy/sell assets freely
3. Earn rewards through gameplay
4. Track portfolio via user statistics

## Roadmap

- [ ] Asset rental system implementation
- [ ] Batch minting capabilities
- [ ] Enhanced achievement mechanics
- [ ] Cross-game asset compatibility
- [ ] Governance token integration
