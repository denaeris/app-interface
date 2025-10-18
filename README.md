# App Interface

A decentralized IP registry smart contract for mobile app user interface design and interaction patents on the Stacks blockchain.

## Description

App Interface is a Clarity smart contract that enables developers and designers to register, manage, and transfer intellectual property rights for mobile application user interface designs and interaction patterns. The contract provides a transparent, immutable registry for UI/UX patents with built-in ownership management, transfer history tracking, and expiration handling.

## Features

- **Patent Registration**: Register UI/UX design patents with title, description, and cryptographic hash verification
- **Ownership Management**: Track patent ownership with automatic counting and verification
- **Patent Transfer**: Transfer patents between principals with complete audit trail
- **Expiration Handling**: Time-based patent validity with block-height tracking
- **Status Control**: Activate/deactivate patents as needed
- **Patent Extension**: Extend patent validity periods
- **Transfer History**: Complete historical record of all patent transfers
- **Ownership Verification**: Query functions to verify patent ownership and status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 2)
- **Epoch**: 2.5
- **Contract Name**: app-interface

### Data Structures

#### Patents Map
Stores patent details including:
- Owner (principal)
- Title (string-ascii 100)
- Description (string-utf8 500)
- Patent hash (buff 32)
- Registration date (uint - block height)
- Expiration date (uint - block height)
- Active status (bool)

#### Supporting Maps
- **owner-patents**: Links owners to their patent IDs
- **owner-patent-count**: Tracks number of patents per owner
- **transfer-history**: Records all patent transfers
- **patent-transfer-count**: Counts transfers per patent

### Error Codes

- `u100`: Owner-only operation
- `u101`: Patent not found
- `u102`: Patent already exists
- `u103`: Not authorized
- `u104`: Invalid patent data
- `u105`: Patent expired

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (Stacks smart contract development tool)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd app-interface
```

2. Navigate to the contract directory:
```bash
cd app-interface_contract
```

3. Verify the contract setup:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register a New Patent

```clarity
(contract-call? .app-interface register-patent
  "Swipe Navigation Pattern"
  "A novel swipe-based navigation system for mobile applications with gesture recognition"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  u52560  ;; Valid for ~1 year (assuming 10 min blocks)
)
```

### Transfer Patent Ownership

```clarity
(contract-call? .app-interface transfer-patent
  u1  ;; patent-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; new owner
)
```

### Check Patent Details

```clarity
(contract-call? .app-interface get-patent u1)
```

### Verify Patent Validity

```clarity
(contract-call? .app-interface is-patent-valid u1)
```

### Deactivate a Patent

```clarity
(contract-call? .app-interface deactivate-patent u1)
```

### Reactivate a Patent

```clarity
(contract-call? .app-interface reactivate-patent u1)
```

### Extend Patent Duration

```clarity
(contract-call? .app-interface extend-patent
  u1  ;; patent-id
  u26280  ;; additional blocks (~6 months)
)
```

### Check Ownership

```clarity
(contract-call? .app-interface is-patent-owner
  u1  ;; patent-id
  tx-sender  ;; owner to check
)
```

### Get Transfer History

```clarity
(contract-call? .app-interface get-transfer-record
  u1  ;; patent-id
  u1  ;; transfer-id
)
```

## Contract Functions Documentation

### Public Functions

#### register-patent
Registers a new UI/UX patent in the registry.

**Parameters:**
- `title` (string-ascii 100): Patent title
- `description` (string-utf8 500): Detailed description
- `patent-hash` (buff 32): Cryptographic hash of the design
- `validity-period` (uint): Number of blocks until expiration

**Returns:** `(ok uint)` - The new patent ID

**Validations:**
- Title must not be empty
- Description must not be empty
- Validity period must be greater than 0

---

#### transfer-patent
Transfers patent ownership to a new principal.

**Parameters:**
- `patent-id` (uint): ID of the patent to transfer
- `new-owner` (principal): Address of the new owner

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be current owner
- Patent must be active
- Patent must not be expired

---

#### deactivate-patent
Deactivates a patent (owner only).

**Parameters:**
- `patent-id` (uint): ID of the patent to deactivate

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the patent owner

---

#### reactivate-patent
Reactivates a previously deactivated patent (owner only).

**Parameters:**
- `patent-id` (uint): ID of the patent to reactivate

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be the patent owner
- Patent must not be expired

---

#### extend-patent
Extends the expiration date of a patent.

**Parameters:**
- `patent-id` (uint): ID of the patent to extend
- `additional-blocks` (uint): Number of blocks to add to expiration

**Returns:** `(ok uint)` - The new expiration block height

**Validations:**
- Caller must be the patent owner
- Additional blocks must be greater than 0

---

### Read-Only Functions

#### get-patent
Retrieves complete patent information.

**Parameters:**
- `patent-id` (uint): ID of the patent

**Returns:** `(ok (optional {...}))` - Patent details or none

---

#### get-patent-nonce
Gets the current patent ID counter.

**Returns:** `(ok uint)` - Current nonce value

---

#### is-patent-owner
Checks if a principal owns a specific patent.

**Parameters:**
- `patent-id` (uint): ID of the patent
- `owner` (principal): Address to check

**Returns:** `(ok bool)` - True if owner matches

---

#### get-owner-patent-count
Gets the number of patents owned by a principal.

**Parameters:**
- `owner` (principal): Address to check

**Returns:** `uint` - Number of patents owned

---

#### has-patent
Checks if an owner has a specific patent.

**Parameters:**
- `owner` (principal): Owner address
- `patent-id` (uint): Patent ID

**Returns:** `bool` - True if owner has the patent

---

#### get-patent-transfer-count
Gets the number of times a patent has been transferred.

**Parameters:**
- `patent-id` (uint): ID of the patent

**Returns:** `uint` - Transfer count

---

#### get-transfer-record
Retrieves a specific transfer record.

**Parameters:**
- `patent-id` (uint): ID of the patent
- `transfer-id` (uint): ID of the transfer

**Returns:** `(ok (optional {...}))` - Transfer details or none

---

#### is-patent-valid
Checks if a patent is both active and not expired.

**Parameters:**
- `patent-id` (uint): ID of the patent

**Returns:** `(ok bool)` - True if valid

---

#### get-contract-owner
Returns the contract deployer address.

**Returns:** `(ok principal)` - Contract owner address

---

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .app-interface ...)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and test thoroughly on testnet first

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the deployment:
```bash
clarinet deployments check --mainnet
```

## Security Notes

### Important Considerations

1. **Immutability**: Once registered, patent hashes cannot be modified. Ensure accuracy before registration.

2. **Owner Authentication**: All ownership-sensitive operations verify that `tx-sender` matches the current owner.

3. **Expiration Checks**: Transfer operations automatically verify patents haven't expired.

4. **No Admin Override**: The contract owner has no special privileges over individual patents - only patent owners can manage their patents.

5. **Transfer History**: All transfers are permanently recorded and publicly queryable.

6. **Hash Verification**: Store patent hashes off-chain securely. The 32-byte buffer is suitable for SHA-256 hashes.

### Best Practices

- Always verify patent details before registration
- Keep track of patent IDs and expiration dates
- Store original design files and documentation off-chain
- Use strong cryptographic hashes (SHA-256 recommended) for patent-hash
- Monitor block height to manage patent expirations proactively
- Consider legal consultation for patent validity and enforcement

### Limitations

- The contract does not validate the uniqueness of patent hashes (duplicate hashes are allowed)
- No built-in dispute resolution mechanism
- Patent validity is based solely on block height, not calendar time
- No automatic expiration notification system
- Transfer history is append-only and cannot be removed

## License

[Specify your license here]

## Contributing

[Add contribution guidelines here]

## Support

[Add support contact information here]

## Version

1.0.0
