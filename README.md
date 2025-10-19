# eco-treasury

A Clarity smart contract for managing protocol-owned carbon credit reserves and strategic allocations on the Stacks blockchain.

## Overview

eco-treasury is a comprehensive treasury management system designed to handle carbon credit reserves, track strategic allocations to approved projects, and facilitate distribution to stakeholders. The contract provides robust access control, allocation lifecycle management, and transparent tracking of carbon credit flows.

## Features

- **Carbon Credit Management**: Deposit, track, and manage carbon credit reserves
- **Project Approval System**: Whitelist and manage approved projects eligible for carbon credit allocations
- **Strategic Allocations**: Create time-bound allocations with specific purposes and expiry dates
- **Allocation Claiming**: Recipients can claim their allocated credits within the validity period
- **Treasury Managers**: Multi-role access control with contract owner and authorized treasury managers
- **Credit Transfers**: Enable peer-to-peer transfer of claimed carbon credits
- **Comprehensive Statistics**: Real-time tracking of total, allocated, distributed, and available credits
- **Event Logging**: Detailed event emissions for all critical operations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: eco-treasury

### Data Structures

**State Variables:**
- `total-carbon-credits`: Total carbon credits deposited to the treasury
- `total-allocated-credits`: Credits currently allocated but not yet distributed
- `total-distributed-credits`: Credits claimed and distributed to recipients
- `allocation-nonce`: Counter for unique allocation IDs

**Maps:**
- `approved-projects`: Whitelisted projects with metadata (name, approval timestamp, active status)
- `allocations`: Strategic allocations with recipient, amount, purpose, timestamps, and claim status
- `carbon-credit-balances`: Balance tracking for credit holders
- `treasury-managers`: Authorized addresses with treasury management permissions

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd eco-treasury
```

2. Navigate to the contract directory:
```bash
cd eco-treasury_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Depositing Carbon Credits

```clarity
;; Deposit 1000 carbon credits to the treasury
(contract-call? .eco-treasury deposit-credits u1000)
```

### Managing Treasury Managers

```clarity
;; Add a treasury manager (owner only)
(contract-call? .eco-treasury add-treasury-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Remove a treasury manager (owner only)
(contract-call? .eco-treasury remove-treasury-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Approving Projects

```clarity
;; Approve a project to receive allocations
(contract-call? .eco-treasury approve-project
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Renewable Energy Project")

;; Deactivate a project
(contract-call? .eco-treasury deactivate-project
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Creating and Managing Allocations

```clarity
;; Create a strategic allocation
;; Parameters: recipient, amount, purpose, expiry-blocks
(contract-call? .eco-treasury create-allocation
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u500
    "Q1 2024 Carbon Offset Initiative"
    u1000)  ;; Expires in 1000 blocks

;; Claim an allocation (by recipient)
(contract-call? .eco-treasury claim-allocation u0)

;; Cancel an allocation (manager/owner only)
(contract-call? .eco-treasury cancel-allocation u0)
```

### Transferring Credits

```clarity
;; Transfer credits to another holder
(contract-call? .eco-treasury transfer-credits
    u100
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Querying Treasury Data

```clarity
;; Get total credits in treasury
(contract-call? .eco-treasury get-total-credits)

;; Get available credits (total - allocated)
(contract-call? .eco-treasury get-available-credits)

;; Get comprehensive treasury statistics
(contract-call? .eco-treasury get-treasury-stats)

;; Get allocation details
(contract-call? .eco-treasury get-allocation u0)

;; Get project information
(contract-call? .eco-treasury get-project 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get credit balance for a holder
(contract-call? .eco-treasury get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if address is a treasury manager
(contract-call? .eco-treasury is-treasury-manager 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `deposit-credits`
**Parameters:** `(amount uint)`
**Authorization:** Any address
**Description:** Deposits carbon credits to the treasury, increasing the total credit pool.
**Returns:** `(ok amount)` on success

#### `add-treasury-manager`
**Parameters:** `(manager principal)`
**Authorization:** Contract owner only
**Description:** Grants treasury management permissions to an address.
**Returns:** `(ok true)` on success

#### `remove-treasury-manager`
**Parameters:** `(manager principal)`
**Authorization:** Contract owner only
**Description:** Revokes treasury management permissions from an address.
**Returns:** `(ok true)` on success

#### `approve-project`
**Parameters:** `(project principal) (project-name (string-ascii 50))`
**Authorization:** Contract owner or treasury manager
**Description:** Approves a project to receive carbon credit allocations.
**Returns:** `(ok true)` on success

#### `deactivate-project`
**Parameters:** `(project principal)`
**Authorization:** Contract owner or treasury manager
**Description:** Deactivates an approved project, preventing new allocations.
**Returns:** `(ok true)` on success

#### `create-allocation`
**Parameters:** `(recipient principal) (amount uint) (purpose (string-ascii 100)) (expiry-blocks uint)`
**Authorization:** Contract owner or treasury manager
**Description:** Creates a time-bound allocation for an approved project.
**Returns:** `(ok allocation-id)` on success
**Requirements:**
- Recipient must be an active approved project
- Amount must not exceed available credits
- Expiry blocks must be greater than 0

#### `claim-allocation`
**Parameters:** `(allocation-id uint)`
**Authorization:** Allocation recipient only
**Description:** Claims an allocation, transferring credits to the recipient's balance.
**Returns:** `(ok amount)` on success
**Requirements:**
- Caller must be the allocation recipient
- Allocation must not be already claimed
- Current block height must be within the expiry period

#### `cancel-allocation`
**Parameters:** `(allocation-id uint)`
**Authorization:** Contract owner or treasury manager
**Description:** Cancels an unclaimed allocation, freeing up the credits.
**Returns:** `(ok true)` on success
**Requirements:**
- Allocation must not be claimed

#### `transfer-credits`
**Parameters:** `(amount uint) (recipient principal)`
**Authorization:** Any credit holder
**Description:** Transfers carbon credits from sender to recipient.
**Returns:** `(ok amount)` on success
**Requirements:**
- Sender must have sufficient balance

### Read-Only Functions

#### `get-total-credits`
**Returns:** Total carbon credits in the treasury

#### `get-total-allocated`
**Returns:** Total credits currently allocated but not distributed

#### `get-total-distributed`
**Returns:** Total credits that have been claimed and distributed

#### `get-available-credits`
**Returns:** Available credits (total - allocated)

#### `get-allocation`
**Parameters:** `(allocation-id uint)`
**Returns:** Allocation details including recipient, amount, purpose, timestamps, and claim status

#### `get-project`
**Parameters:** `(project principal)`
**Returns:** Project details including name, approval timestamp, and active status

#### `get-balance`
**Parameters:** `(holder principal)`
**Returns:** Carbon credit balance for the specified holder

#### `is-treasury-manager`
**Parameters:** `(address principal)`
**Returns:** Boolean indicating if the address has treasury manager permissions

#### `get-treasury-stats`
**Returns:** Comprehensive statistics including total credits, allocated credits, distributed credits, available credits, and allocation count

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Important:** Thoroughly test on devnet and testnet before mainnet deployment.

## Security Notes

### Access Control
- **Contract Owner**: The deploying address has exclusive rights to add/remove treasury managers
- **Treasury Managers**: Can approve/deactivate projects and create/cancel allocations
- **Recipients**: Can only claim allocations designated to them
- **Credit Holders**: Can transfer their own claimed credits

### Security Considerations

1. **Owner Key Security**: The contract owner address has privileged access. Secure the private key appropriately.

2. **Treasury Manager Selection**: Only add trusted addresses as treasury managers, as they can create allocations and approve projects.

3. **Allocation Expiry**: Allocations have time-bound validity. Unclaimed allocations can be cancelled by managers to free up credits.

4. **Project Approval**: Only approved and active projects can receive new allocations. Regularly review and deactivate inactive projects.

5. **No Built-in Credit Creation**: The contract does not mint credits. All credits must be deposited via `deposit-credits`.

6. **Immutable Allocations**: Once created, allocation parameters cannot be modified. Use cancellation and recreation if changes are needed.

7. **Balance Tracking**: Credit balances are tracked separately from allocations. Claims transfer from allocation to balance.

8. **No Emergency Withdrawal**: There is no emergency withdrawal function. Ensure proper governance before depositing significant credits.

### Best Practices

- Implement multi-signature control for the owner address
- Regularly audit approved projects and treasury managers
- Monitor allocation claims and expiries
- Set reasonable expiry periods for allocations
- Document allocation purposes clearly
- Maintain off-chain records of carbon credit provenance
- Implement comprehensive testing before production use
- Consider implementing a timelock for critical operations

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires contract owner privileges |
| u101 | err-not-authorized | Caller lacks required authorization |
| u102 | err-insufficient-balance | Insufficient credit balance for operation |
| u103 | err-invalid-amount | Invalid amount (must be greater than 0) |
| u104 | err-allocation-not-found | Allocation ID does not exist |
| u105 | err-allocation-already-exists | Allocation already exists (unused in current version) |
| u106 | err-allocation-expired | Allocation has expired and cannot be claimed |
| u107 | err-allocation-already-claimed | Allocation has already been claimed |
| u108 | err-project-not-approved | Project is not approved or is inactive |
| u109 | err-invalid-expiry | Invalid expiry period (must be greater than 0) |

## Events

The contract emits the following events for off-chain monitoring:

- `credits-deposited`: When credits are deposited to the treasury
- `allocation-created`: When a new allocation is created
- `allocation-claimed`: When an allocation is claimed
- `allocation-cancelled`: When an allocation is cancelled
- `credits-transferred`: When credits are transferred between holders

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please submit issues and pull requests through the repository's standard workflow.

## Support

For questions, issues, or contributions, please open an issue in the project repository.
