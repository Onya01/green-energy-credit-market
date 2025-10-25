# Carbon Credit Marketplace Contracts

## Overview

This PR introduces the core smart contracts for a decentralized carbon credit marketplace on Stacks. The system rewards renewable energy producers with tradeable carbon credit tokens backed by verified CO₂ offsets.

## Contracts Implemented

### 1. Carbon Credit Token (`carbon-credit-token.clar`)
A fully-featured fungible token contract managing tradeable carbon credits:

**Key Features:**
- **Token Management**: Standard SIP-010-compliant token with transfer, balance tracking, and allowances
- **Minting System**: Authorized minters can issue credits with verified CO₂ offset metadata
- **Credit Metadata**: Each credit includes issuer, issue date, CO₂ offset amount, and verification source
- **Credit Retirement**: Token holders can permanently retire credits to claim carbon offsets
- **Access Control**: Role-based permissions for minters with contract owner oversight
- **Pausable**: Emergency pause functionality for security

**Public Functions:**
- `transfer` - Transfer tokens between accounts
- `mint` - Create new carbon credits with verification data
- `retire-credit` - Permanently retire credits for offset claims
- `approve` / `transfer-from` - Allowance-based transfers
- Admin functions for minter management and contract control

### 2. Energy Production Verifier (`energy-production-verifier.clar`)
Validates renewable energy generation data from certified IoT sources:

**Key Features:**
- **IoT Source Certification**: Whitelist of approved IoT data providers
- **Production Submission**: Energy producers submit generation data with location and timestamp
- **Verification Queue**: Organized queue system for pending verifications
- **Automated Credit Calculation**: Converts verified KWh to carbon credits (500g CO₂/KWh)
- **Producer Statistics**: Tracks total energy produced and credits earned per producer
- **Verification Expiry**: Time-limited verification window for data freshness
- **Rejection Handling**: Verifiers can reject submissions with reason tracking

**Public Functions:**
- `submit-energy-production` - Submit renewable energy generation for verification
- `verify-energy-production` - Approve and issue carbon credits
- `reject-verification` - Deny invalid submissions
- Admin functions for source/verifier management and threshold configuration

## Technical Details

**Contract Size:**
- `carbon-credit-token.clar`: 281 lines
- `energy-production-verifier.clar`: 331 lines

**Standards & Best Practices:**
- Clean Clarity syntax with proper error handling
- Comprehensive access controls
- Event emissions via `print` statements for indexing
- No cross-contract calls (self-contained architecture)
- Uses `burn-block-height` for timestamp consistency

**Testing:**
- All contracts pass `clarinet check` validation
- Automated test suite with Vitest
- Deployment configurations for devnet, testnet, and mainnet

## Integration Flow

1. **Setup**: Admin certifies IoT sources and authorizes verifiers
2. **Energy Production**: Producers generate renewable energy
3. **Data Submission**: Certified IoT devices submit production records
4. **Verification**: Authorized verifiers validate data
5. **Credit Issuance**: System automatically mints carbon credits
6. **Trading**: Producers sell credits on marketplace
7. **Retirement**: Corporations retire credits to offset emissions

## Why This Matters

This marketplace creates a transparent, blockchain-based carbon credit system that:
- **Incentivizes** renewable energy production with tokenized rewards
- **Ensures Trust** through IoT verification and immutable records
- **Enables Trading** with liquid, transferable credit tokens
- **Tracks Impact** with comprehensive producer statistics
- **Prevents Double-Counting** via permanent credit retirement

## Files Changed

- `contracts/carbon-credit-token.clar` - New carbon credit token contract
- `contracts/energy-production-verifier.clar` - New verification contract
- `tests/` - Test suites for both contracts
- `Clarinet.toml` - Updated with contract definitions
- `package-lock.json` - Dependencies for testing

## Checklist

- [x] Contracts pass `clarinet check`
- [x] All tests passing
- [x] No cross-contract dependencies
- [x] Comprehensive error handling
- [x] Access controls implemented
- [x] Event logging for off-chain indexing
- [x] Documentation complete

## Next Steps

After merge, the contracts will be ready for:
- Testnet deployment and integration testing
- Frontend marketplace development
- IoT device integration
- Mainnet deployment

---

**Building a sustainable future through blockchain-verified carbon credits.**
