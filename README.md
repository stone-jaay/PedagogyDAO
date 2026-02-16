# PedagogyDAO

Institutional learning governance contract for academic structure voting and pedagogical methodology approval through educator participation and transparent educational policy decision-making on the Stacks blockchain.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions Reference](#contract-functions-reference)
  - [Public Functions](#public-functions)
  - [Read-Only Functions](#read-only-functions)
- [Proposal Categories](#proposal-categories)
- [Error Codes](#error-codes)
- [Deployment Guide](#deployment-guide)
- [Testing](#testing)
- [Security Notes](#security-notes)
- [License](#license)

---

## Overview

PedagogyDAO is a decentralized autonomous organization (DAO) smart contract built in Clarity for the Stacks blockchain. It enables educational institutions to govern academic policies, curriculum changes, teaching methodologies, and assessment strategies through a transparent, on-chain voting system.

The contract implements a permissioned governance model where a contract owner registers verified educators, who can then create proposals and vote on institutional changes. Proposals follow a structured lifecycle -- creation, voting, and finalization -- with built-in quorum requirements to ensure meaningful participation before any decision is ratified.

---

## Features

- **Educator Registry** -- On-chain registration system for verified educators with name, department, and active status tracking. The contract owner manages educator enrollment, revocation, and reinstatement.

- **Categorized Proposals** -- Proposals are organized into five distinct categories: Curriculum, Methodology, Assessment, Policy, and Governance. Each proposal includes a title (up to 200 characters) and description (up to 1,000 characters).

- **Time-Bounded Voting** -- Voting windows are defined in Stacks blocks with configurable durations between approximately 1 day (144 blocks) and 30 days (4,320 blocks).

- **Three-Option Voting** -- Voters may cast votes for, against, or abstain on any active proposal, giving nuanced expression of educator sentiment.

- **Quorum Enforcement** -- A minimum of 20% of registered educators must participate in a vote before a proposal can be approved. Proposals that fail to reach quorum are automatically rejected upon finalization.

- **Permissionless Finalization** -- After the voting period ends, anyone can trigger proposal finalization. This prevents proposals from being left in limbo by any single party.

- **On-Chain Event Logging** -- All key actions (registration, voting, finalization) emit structured print events for off-chain indexing and auditability.

- **One-Educator-One-Vote** -- Each registered educator may cast exactly one vote per proposal, preventing vote manipulation.

---

## Technical Specifications

| Property              | Value                                      |
|-----------------------|--------------------------------------------|
| Blockchain            | Stacks                                     |
| Language              | Clarity (version 3)                        |
| Epoch                 | Latest                                     |
| Toolchain             | Clarinet SDK v3.6.0+                       |
| Test Framework        | Vitest with clarinet-js-sdk                |
| Quorum Threshold      | 20% (2,000 basis points)                   |
| Min Voting Duration   | 144 blocks (~1 day)                        |
| Max Voting Duration   | 4,320 blocks (~30 days)                    |
| Proposal Title Limit  | 200 UTF-8 characters                       |
| Proposal Desc Limit   | 1,000 UTF-8 characters                     |
| Educator Name Limit   | 100 UTF-8 characters                       |
| Department Limit      | 100 UTF-8 characters                       |

---

## Architecture

```
PedagogyDAO/
|-- README.md
|-- PedagogyDAO_contract/
    |-- Clarinet.toml              # Project configuration
    |-- package.json               # Node.js test dependencies
    |-- tsconfig.json              # TypeScript configuration
    |-- vitest.config.js           # Test runner configuration
    |-- contracts/
    |   |-- PedagogyDAO.clar       # Main smart contract
    |-- tests/
    |   |-- PedagogyDAO.test.ts    # Test suite
    |-- settings/
        |-- Devnet.toml            # Local devnet configuration
        |-- Testnet.toml           # Stacks testnet configuration
        |-- Mainnet.toml           # Stacks mainnet configuration
```

### Data Model

The contract uses three primary data maps:

- **educators** -- Maps a principal to an educator profile containing name, department, registration block height, and active status.
- **proposals** -- Maps an auto-incrementing proposal ID to a proposal record containing the proposer, title, description, category, vote tallies, block range, status, and finalization flag.
- **votes** -- Maps a composite key of (proposal-id, voter) to a vote record containing the vote choice and the block at which the vote was cast.

---

## Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) (latest version recommended)
- [Node.js](https://nodejs.org/) (v18 or later)
- npm (bundled with Node.js)

---

## Installation

1. Clone the repository:

```bash
git clone <repository-url>
cd PedagogyDAO
```

2. Install test dependencies:

```bash
cd PedagogyDAO_contract
npm install
```

3. Verify the Clarinet project configuration:

```bash
clarinet check
```

This command performs static analysis on the contract and reports any type errors or warnings.

---

## Usage Examples

The following examples use `clarinet console` for interactive contract calls. All principals shown are from the default Devnet configuration.

### Register an Educator

Only the contract deployer can register educators:

```clarity
;; Called by the deployer
(contract-call? .PedagogyDAO register-educator
  'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
  u"Dr. Alice Thompson"
  u"Computer Science"
)
;; Returns: (ok true)
```

### Create a Proposal

Registered, active educators can create proposals:

```clarity
;; Called by a registered educator
(contract-call? .PedagogyDAO create-proposal
  u"Integrate Project-Based Learning in STEM Courses"
  u"This proposal advocates for adopting project-based learning across all STEM departments to improve student engagement and practical skill development."
  u2   ;; CATEGORY-METHODOLOGY
  u720 ;; ~5 days in blocks
)
;; Returns: (ok u1) -- the proposal ID
```

### Cast a Vote

Active educators can vote on open proposals:

```clarity
;; Vote in favor (u1 = for, u2 = against, u3 = abstain)
(contract-call? .PedagogyDAO cast-vote u1 u1)
;; Returns: (ok true)
```

### Finalize a Proposal

After the voting period ends, anyone can finalize:

```clarity
(contract-call? .PedagogyDAO finalize-proposal u1)
;; Returns: (ok u2) if approved, (ok u3) if rejected
```

### Query Proposal Status

```clarity
(contract-call? .PedagogyDAO get-proposal-status u1)
;; Returns: (ok { status: u1, is-finalized: false, blocks-remaining: u500 })
```

### Check Vote Tally

```clarity
(contract-call? .PedagogyDAO get-vote-tally u1)
;; Returns: (ok { votes-for: u5, votes-against: u2, votes-abstain: u1, total: u8 })
```

---

## Contract Functions Reference

### Public Functions

#### `register-educator`

```clarity
(register-educator (educator principal) (name (string-utf8 100)) (department (string-utf8 100)))
```

Registers a new educator in the DAO. Restricted to the contract owner. The educator must not already be registered. Increments the total educator count and emits an `educator-registered` event.

**Parameters:**
- `educator` -- The principal address of the educator to register.
- `name` -- Full name of the educator (max 100 UTF-8 characters).
- `department` -- Academic department affiliation (max 100 UTF-8 characters).

**Returns:** `(ok true)` on success.

---

#### `revoke-educator`

```clarity
(revoke-educator (educator principal))
```

Deactivates a registered educator. Restricted to the contract owner. The educator must be currently active. Decrements the total educator count. A revoked educator cannot create proposals or vote until reinstated.

**Parameters:**
- `educator` -- The principal address of the educator to revoke.

**Returns:** `(ok true)` on success.

---

#### `reinstate-educator`

```clarity
(reinstate-educator (educator principal))
```

Reactivates a previously revoked educator. Restricted to the contract owner. The educator must be currently inactive. Increments the total educator count.

**Parameters:**
- `educator` -- The principal address of the educator to reinstate.

**Returns:** `(ok true)` on success.

---

#### `create-proposal`

```clarity
(create-proposal (title (string-utf8 200)) (description (string-utf8 1000)) (category uint) (duration uint))
```

Creates a new governance proposal. Restricted to active educators. Validates all inputs including title length, description length, category range, and voting duration bounds. The voting window begins at the current block height and ends after the specified duration.

**Parameters:**
- `title` -- Proposal title (1--200 UTF-8 characters).
- `description` -- Detailed proposal description (1--1,000 UTF-8 characters).
- `category` -- Proposal category (u1 through u5, see [Proposal Categories](#proposal-categories)).
- `duration` -- Voting duration in Stacks blocks (144--4,320).

**Returns:** `(ok <proposal-id>)` with the new proposal's numeric ID.

---

#### `cast-vote`

```clarity
(cast-vote (proposal-id uint) (vote uint))
```

Casts a vote on an active proposal. Restricted to active educators who have not already voted on this proposal. The voting period must still be open and the proposal must not be finalized.

**Parameters:**
- `proposal-id` -- The numeric ID of the proposal.
- `vote` -- Vote choice: `u1` (for), `u2` (against), or `u3` (abstain).

**Returns:** `(ok true)` on success.

---

#### `finalize-proposal`

```clarity
(finalize-proposal (proposal-id uint))
```

Finalizes a proposal after its voting period has ended. Can be called by anyone. A proposal is approved only if quorum is met (at least 20% of registered educators voted) and votes-for exceeds votes-against. Otherwise, the proposal is rejected. Sets the `is-finalized` flag to prevent re-finalization.

**Parameters:**
- `proposal-id` -- The numeric ID of the proposal to finalize.

**Returns:** `(ok u2)` if approved, `(ok u3)` if rejected.

---

### Read-Only Functions

| Function | Signature | Description |
|---|---|---|
| `get-proposal` | `(get-proposal (proposal-id uint))` | Returns the full proposal record or `none` if not found. |
| `get-educator` | `(get-educator (who principal))` | Returns the educator profile or `none` if not registered. |
| `is-educator` | `(is-educator (who principal))` | Returns `(ok true)` if the principal is an active educator, `(ok false)` otherwise. |
| `get-vote` | `(get-vote (proposal-id uint) (voter principal))` | Returns the vote record for a specific voter on a specific proposal, or `none`. |
| `get-proposal-count` | `(get-proposal-count)` | Returns `(ok <count>)` with the total number of proposals created. |
| `get-total-educators` | `(get-total-educators)` | Returns `(ok <count>)` with the number of currently active educators. |
| `get-vote-tally` | `(get-vote-tally (proposal-id uint))` | Returns the breakdown of votes-for, votes-against, votes-abstain, and total vote count. |
| `has-voted` | `(has-voted (proposal-id uint) (voter principal))` | Returns `(ok true)` if the voter has already voted on the proposal. |
| `get-proposal-status` | `(get-proposal-status (proposal-id uint))` | Returns the proposal status code, finalization flag, and remaining blocks in the voting period. |

---

## Proposal Categories

| Code | Constant | Description |
|------|----------|-------------|
| `u1` | `CATEGORY-CURRICULUM` | Changes to course content, program structure, or learning outcomes. |
| `u2` | `CATEGORY-METHODOLOGY` | Teaching methods, pedagogical approaches, and instructional strategies. |
| `u3` | `CATEGORY-ASSESSMENT` | Examination formats, grading policies, and evaluation criteria. |
| `u4` | `CATEGORY-POLICY` | Institutional policies affecting academic operations. |
| `u5` | `CATEGORY-GOVERNANCE` | Changes to the governance structure or DAO operating rules. |

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u1001` | `ERR-NOT-AUTHORIZED` | Caller lacks permission for this action. |
| `u1002` | `ERR-ALREADY-REGISTERED` | Educator is already registered (or already active when reinstating). |
| `u1003` | `ERR-NOT-REGISTERED` | Educator principal is not found in the registry. |
| `u1004` | `ERR-PROPOSAL-NOT-FOUND` | No proposal exists with the given ID. |
| `u1005` | `ERR-ALREADY-VOTED` | The caller has already voted on this proposal. |
| `u1006` | `ERR-VOTING-CLOSED` | The voting period for this proposal has ended. |
| `u1007` | `ERR-VOTING-STILL-OPEN` | Cannot finalize; the voting period has not yet ended. |
| `u1008` | `ERR-INVALID-TITLE` | Proposal title is empty. |
| `u1009` | `ERR-INVALID-DESCRIPTION` | Proposal description is empty. |
| `u1010` | `ERR-INVALID-DURATION` | Duration is outside the allowed range (144--4,320 blocks). |
| `u1011` | `ERR-PROPOSAL-ALREADY-FINALIZED` | The proposal has already been finalized. |
| `u1012` | `ERR-INVALID-CATEGORY` | Category value is not between u1 and u5. |
| `u1013` | `ERR-ALREADY-REVOKED` | Educator is already in a revoked/inactive state. |

---

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:

```bash
cd PedagogyDAO_contract
clarinet console
```

2. The deployer account (`ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM`) is automatically set as the contract owner. You can begin calling functions immediately.

3. To spin up a full local devnet environment with a Stacks node:

```bash
clarinet devnet start
```

### Testnet Deployment

1. Configure `settings/Testnet.toml` with your testnet deployer mnemonic.

2. Ensure the deployer account has sufficient STX for deployment fees.

3. Generate and broadcast the deployment transaction:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Open `settings/Mainnet.toml` and replace the placeholder mnemonic with your mainnet deployer mnemonic:

```toml
[accounts.deployer]
mnemonic = "<YOUR PRIVATE MAINNET MNEMONIC HERE>"
```

2. The Mainnet configuration points to the Hiro API (`https://api.hiro.so`) by default.

3. Generate and apply the deployment:

```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

**Important:** The principal that deploys the contract becomes the permanent `CONTRACT-OWNER`. This address will be the only one authorized to register, revoke, and reinstate educators. Choose this address carefully as it cannot be changed after deployment.

---

## Testing

The project uses Vitest with the Clarinet JS SDK for unit testing.

### Run the Test Suite

```bash
cd PedagogyDAO_contract
npm test
```

### Run Tests in Watch Mode

```bash
npm run test:watch
```

### Run Tests with Coverage

```bash
npm run test:report
```

The test file is located at `tests/PedagogyDAO.test.ts`. The current suite includes a basic simnet initialization check. Extend it by using the Clarinet simnet API:

```typescript
import { describe, expect, it } from "vitest";

const accounts = simnet.getAccounts();
const deployer = accounts.get("deployer")!;
const wallet1 = accounts.get("wallet_1")!;

describe("PedagogyDAO", () => {
  it("can register an educator", () => {
    const { result } = simnet.callPublicFn(
      "PedagogyDAO",
      "register-educator",
      [
        Cl.standardPrincipal(wallet1),
        Cl.stringUtf8("Dr. Alice Thompson"),
        Cl.stringUtf8("Computer Science"),
      ],
      deployer
    );
    expect(result).toBeOk(Cl.bool(true));
  });

  it("can create a proposal", () => {
    // First register the educator
    simnet.callPublicFn(
      "PedagogyDAO",
      "register-educator",
      [
        Cl.standardPrincipal(wallet1),
        Cl.stringUtf8("Dr. Alice Thompson"),
        Cl.stringUtf8("Computer Science"),
      ],
      deployer
    );
    // Then create a proposal as that educator
    const { result } = simnet.callPublicFn(
      "PedagogyDAO",
      "create-proposal",
      [
        Cl.stringUtf8("Adopt Project-Based Learning"),
        Cl.stringUtf8("Implement PBL across STEM departments."),
        Cl.uint(2),   // CATEGORY-METHODOLOGY
        Cl.uint(720), // ~5 days
      ],
      wallet1
    );
    expect(result).toBeOk(Cl.uint(1));
  });
});
```

---

## Security Notes

- **Immutable Owner:** The `CONTRACT-OWNER` is set to `tx-sender` at deployment time and cannot be transferred or updated. If the owner key is compromised or lost, educator management functions become permanently inaccessible. Consider operational security practices for the deployer key.

- **Permissioned Registration:** Only the contract owner can register, revoke, or reinstate educators. This design centralizes membership control and is appropriate for institutional use cases where identity verification occurs off-chain.

- **Single Vote Enforcement:** The contract prevents double voting by checking the votes map before recording a vote. Once cast, a vote cannot be changed or withdrawn.

- **Voting Period Integrity:** Votes can only be cast while `stacks-block-height` is less than or equal to the proposal's `end-block`. After the voting period, the proposal must be explicitly finalized; it does not auto-execute.

- **Quorum Protection:** Proposals require at least 20% of registered active educators to vote before approval is possible. Proposals that do not meet quorum are rejected regardless of the vote ratio. This prevents low-participation decisions from being enacted.

- **No Token Transfers:** This contract does not hold, transfer, or manage any fungible or non-fungible tokens. It is purely a governance coordination mechanism, which reduces the attack surface significantly.

- **Finalization Access:** The `finalize-proposal` function is callable by any principal, not just educators or the owner. This is intentional -- it ensures proposals cannot be blocked from finalization by a single party. Since finalization logic is deterministic (based on vote tallies and quorum), this poses no security risk.

- **Block-Based Timing:** Voting durations are measured in Stacks blocks, not wall-clock time. Block production rates can vary, so the actual calendar duration of a voting period may differ from the approximation. Plan voting windows accordingly.

- **Input Validation:** All public functions validate their inputs. Proposal titles and descriptions must be non-empty. Categories must fall within the defined range (u1--u5). Voting durations must fall within the configured bounds (144--4,320 blocks).

- **No Upgradeability:** The contract has no upgrade mechanism. Once deployed, the logic is immutable. Thoroughly audit and test the contract before mainnet deployment.

---

## License

ISC
