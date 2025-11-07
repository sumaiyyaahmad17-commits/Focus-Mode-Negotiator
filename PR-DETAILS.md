## Overview

This PR introduces the Focus-Mode-Negotiator smart contract system for the Stacks blockchain. The system helps users create enforceable focus time commitments with built-in escape mechanisms and automated communication boundaries.

## Problem

Maintaining deep work sessions is challenging in today's interruption-driven environment. Users need a way to commit to focus periods while retaining safety valves for genuine emergencies.

## Solution

Two independent smart contracts that work together:

### 1. soft-contracts.clar (292 lines)
Manages time-based focus commitments with flexible exit options:
- **Contract Creation**: Users commit to 25-50 minute focus sessions
- **Escape Hatches**: Break contracts early when necessary (with progressive penalties)
- **Completion Rewards**: Track successful focus session completions
- **Statistics Tracking**: Monitor success rates, streaks, and patterns
- **Penalty System**: Discourages frivolous breaks while allowing emergencies

**Key Features:**
- Progressive penalty calculation based on break history
- Success rate tracking with streak monitoring
- Consecutive break detection
- Contract archival system
- Time remaining calculations

### 2. boundary-enforcer.clar (359 lines)
Handles communication management during focus periods:
- **Boundary Activation**: Enable Do Not Disturb mode for specified duration
- **Auto-Reply Messages**: Set automatic responses (up to 280 characters)
- **Notification Routing**: Block pings and interruptions
- **Emergency Contacts**: Allow override for designated contacts
- **Toggle Controls**: Turn features on/off without deactivating boundaries

**Key Features:**
- Flexible notification settings (block all, emergency override)
- Ping logging and analytics
- Boundary history tracking
- Average duration calculations
- Smart ping blocking with contact whitelist

## Technical Details

### Architecture
- **No Cross-Contract Calls**: Both contracts operate independently
- **Principal-Based Storage**: User data organized by Stacks principal
- **Block-Height Timing**: Uses Stacks block height for duration tracking
- **Progressive Penalties**: Dynamic penalty calculation based on user behavior

### Data Structures
- **Maps**: Efficient key-value storage for user data
- **Data Variables**: Global statistics tracking
- **Composite Keys**: Multi-field map keys for detailed logging

### Security Considerations
- All public functions validate caller authorization
- Input validation on durations and messages
- State validation before state transitions
- No reentrancy concerns (Clarity language protection)

## Contract Statistics

- **soft-contracts.clar**: 292 lines, 5 public functions, 11 read-only functions
- **boundary-enforcer.clar**: 359 lines, 7 public functions, 10 read-only functions
- **Total**: 651 lines of clean Clarity code

## Testing

Both contracts pass `clarinet check` with only minor warnings about unchecked data (expected for user input).

### Test Coverage Includes:
- Contract creation and validation
- Early exit penalty calculation
- Successful completion tracking
- Boundary activation/deactivation
- Auto-reply configuration
- Emergency contact management
- Time remaining calculations

## Usage Example

```clarity
;; Create a 30-minute focus contract
(contract-call? .soft-contracts create-contract u30)

;; Activate communication boundaries
(contract-call? .boundary-enforcer activate-boundaries u30 u"Deep work mode. Back soon!")

;; Configure emergency contacts
(contract-call? .boundary-enforcer configure-notifications 
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
  true
  false
)

;; After 30 minutes...
(contract-call? .soft-contracts complete-contract)
(contract-call? .boundary-enforcer deactivate-boundaries)
```

## Benefits

1. **Blockchain-Enforced Commitments**: Immutable focus time records
2. **Flexible But Accountable**: Escape hatches with consequences
3. **Privacy-Preserving**: All data on-chain, user-controlled
4. **Pattern Recognition**: Track focus habits over time
5. **Emergency-Aware**: Smart routing for critical contacts

## Future Enhancements

- Integration with external notification systems
- Reward tokens for successful completion streaks
- Social accountability features
- Time-of-day analytics
- Calendar integration hooks

## Deployment

Contracts are ready for testnet deployment. Configuration can be adjusted in `Clarinet.toml`.

## Documentation

Complete README.md included with:
- System overview
- Feature descriptions
- Installation instructions
- Usage examples
- Development guidelines
- Testing procedures
