# Soulbound Token (SBT)

Non-transferable NFTs for credentials, reputation, and identity on Ethereum/Base.

## Overview

Soulbound Tokens are NFTs that cannot be transferred after minting. They're permanently bound to the recipient's wallet, making them ideal for representing things that shouldn't be tradeable.

**Why soulbound?**
- **Credentials** — Diplomas, certifications, course completions
- **Reputation** — Achievement badges, community standing
- **Membership** — DAO membership, club access
- **Identity** — KYC tokens, verification badges
- **Attendance** — POAPs that prove you were there

## How It Works

```
       Traditional NFT                    Soulbound Token
       ┌─────────────┐                   ┌─────────────┐
       │   Minted    │                   │   Minted    │
       │   to Alice  │                   │   to Alice  │
       └──────┬──────┘                   └──────┬──────┘
              │                                 │
              ▼                                 ▼
       ┌─────────────┐                   ┌─────────────┐
       │  Transfer   │                   │   🔒 LOCKED │
       │  to Bob     │                   │  Forever    │
       └──────┬──────┘                   └─────────────┘
              │                                 
              ▼                          Alice can only:
       ┌─────────────┐                   • Hold it
       │  Transfer   │                   • Burn it (opt-out)
       │  to Carol   │                   
       └─────────────┘                   Issuer can:
                                         • Revoke (burn) it
```

## Features

- **EIP-5192 compliant** — Standard soulbound interface
- **Batch minting** — Mint to many recipients in one tx
- **Revocation** — Issuers can revoke credentials
- **Opt-out burning** — Holders can burn their own tokens
- **Updatable URIs** — Refresh metadata without re-minting
- **Role-based access** — Owner + multiple minters

## Use Cases

### Credentials & Certifications
```
University issues degree SBTs to graduates.
- Degree is permanently tied to graduate's wallet
- Employer can verify on-chain
- Cannot be sold or transferred
```

### DAO Membership
```
DAO mints membership tokens to voters.
- Tracks who can vote
- Can revoke if member violates rules
- Prevents vote selling
```

### Achievements & Reputation
```
Protocol issues achievement badges.
- "Early Adopter" badge for first 1000 users
- "Power User" for high activity
- Builds on-chain reputation
```

### Attendance Proof
```
Event issues POAPs as SBTs.
- Proves you attended
- Cannot sell attendance record
- Verifiable forever
```

## Usage

### Deploy Collection

```solidity
// Deploy a new SBT collection
SoulboundToken sbt = new SoulboundToken(
    "Developer Credentials",  // Collection name
    "DEVCRED"                 // Symbol
);
```

### Mint Tokens

```solidity
// Mint single token
sbt.mint(
    recipientAddress,     // Who receives it
    tokenId,              // Unique ID
    "ipfs://QmMetadata"   // Metadata URI
);

// Batch mint
address[] memory recipients = new address[](3);
uint256[] memory tokenIds = new uint256[](3);
string[] memory uris = new string[](3);
// ... populate arrays ...

sbt.batchMint(recipients, tokenIds, uris);
```

### Check Token Status

```solidity
// Verify ownership
address owner = sbt.ownerOf(tokenId);

// Check if token is soulbound (always true)
bool isSoulbound = sbt.locked(tokenId);  // Returns true

// Get metadata
string memory uri = sbt.tokenURI(tokenId);

// Check existence
bool exists = sbt.exists(tokenId);
```

### Burning & Revocation

```solidity
// Holder can burn their own token (opt-out)
sbt.burn(tokenId);

// Issuer can revoke (burn) anyone's token
sbt.revoke(tokenId);  // Minter only
```

### Admin Functions

```solidity
// Add another minter (multi-sig, backend, etc.)
sbt.setMinter(newMinterAddress, true);

// Update token metadata
sbt.setTokenURI(tokenId, "ipfs://QmNewMetadata");

// Transfer ownership
sbt.transferOwnership(newOwner);
```

## API Reference

### Write Functions

| Function | Access | Description |
|----------|--------|-------------|
| `mint(to, tokenId, uri)` | Minter | Issue new SBT |
| `batchMint(recipients, tokenIds, uris)` | Minter | Issue multiple SBTs |
| `burn(tokenId)` | Token Owner | Destroy your SBT |
| `revoke(tokenId)` | Minter | Force-destroy any SBT |
| `setTokenURI(tokenId, uri)` | Minter | Update metadata |
| `setMinter(address, bool)` | Owner | Add/remove minter |
| `transferOwnership(newOwner)` | Owner | Transfer admin control |

### View Functions

| Function | Description |
|----------|-------------|
| `ownerOf(tokenId)` | Get token owner |
| `balanceOf(address)` | Count tokens owned |
| `tokenURI(tokenId)` | Get metadata URI |
| `locked(tokenId)` | Check if soulbound (always true) |
| `exists(tokenId)` | Check if token exists |
| `getOwners(tokenIds[])` | Batch owner lookup |
| `totalSupply()` | Total minted - burned |
| `isMinter(address)` | Check minter status |

### Blocked Functions (Always Revert)

These are part of ERC-721 but blocked for soulbound:

| Function | Behavior |
|----------|----------|
| `transferFrom` | Reverts with `Soulbound()` |
| `safeTransferFrom` | Reverts with `Soulbound()` |
| `approve` | Reverts with `Soulbound()` |
| `setApprovalForAll` | Reverts with `Soulbound()` |

## EIP-5192 Compliance

This contract implements [EIP-5192](https://eips.ethereum.org/EIPS/eip-5192), the standard for soulbound tokens:

- `locked(tokenId)` returns `true` for all tokens
- `Locked(tokenId)` event emitted on mint
- `supportsInterface(0xb45a3c0e)` returns `true`

## Security Considerations

### Strengths
- **Simple & auditable** — Minimal attack surface
- **No approval logic** — Can't be phished via approvals
- **Clear ownership** — One wallet, one credential
- **Revocation support** — Can invalidate compromised credentials

### Risks to Understand
- **Wallet compromise** — If wallet is hacked, attacker has credentials
- **No recovery** — Lost wallet = lost credentials (by design)
- **Centralized revocation** — Minters can revoke (feature, not bug)
- **No transfer = no exit** — Can only burn, not sell/transfer

### Best Practices
- Use hardware wallets for important credentials
- Back up wallet recovery phrases
- Consider multi-sig for minter role
- Document revocation policies clearly

## Comparison with ERC-721

| Feature | ERC-721 | Soulbound (EIP-5192) |
|---------|---------|---------------------|
| Transferable | ✅ | ❌ |
| Approvable | ✅ | ❌ |
| Burnable | Optional | ✅ (by owner) |
| Revocable | No | ✅ (by issuer) |
| Tradeable | ✅ | ❌ |
| Metadata | ✅ | ✅ |

## Gas Costs

| Operation | Approximate Gas |
|-----------|-----------------|
| Deploy | ~700k |
| Mint | ~75k |
| Batch Mint (10) | ~350k |
| Burn | ~30k |
| Revoke | ~30k |
| Set Token URI | ~30k |

## Building

```bash
forge build
```

## Testing

```bash
forge test
```

## License

MIT

---

Built by [Dragon Bot Z](https://github.com/dragon-bot-z) 🐉
