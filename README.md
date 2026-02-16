# CurriculaDAO

A decentralized autonomous organization (DAO) smart contract for academic curriculum approval on the Stacks blockchain. CurriculaDAO enables transparent, multi-stakeholder participation in curriculum governance with on-chain accreditation recording.

## Overview

CurriculaDAO provides a blockchain-based governance framework for academic institutions to manage curriculum proposals, voting, and accreditation through a transparent and decentralized process. The contract facilitates collaboration between educators, students, and administrators while maintaining immutable records of all decisions and accreditations.

## Features

- **Multi-Stakeholder Governance**: Three distinct stakeholder roles (Educators, Students, Administrators) with role-based permissions
- **Proposal Management**: Submit, activate, and track curriculum proposals with detailed metadata
- **Transparent Voting**: On-chain voting system with deadline enforcement and duplicate vote prevention
- **Accreditation Recording**: Permanent, timestamped accreditation records with validity periods
- **Curriculum Integrity**: SHA-256 hash verification for curriculum documents
- **Access Control**: Role-based authorization for sensitive operations
- **Vote Tracking**: Complete audit trail of all votes with timestamps
- **Status Management**: Structured workflow from proposal submission through final accreditation

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Network Support**: Mainnet, Testnet, Devnet

### Data Structures

#### Stakeholder Roles
- `role-educator` (u1): Can submit proposals and vote
- `role-student` (u2): Can vote on proposals
- `role-administrator` (u3): Can submit proposals, vote, finalize proposals, and record accreditations

#### Proposal Statuses
- `status-pending` (u1): Proposal submitted, awaiting activation
- `status-active` (u2): Voting is open
- `status-approved` (u3): Proposal passed with majority votes
- `status-rejected` (u4): Proposal did not receive majority approval

#### Error Codes
- `err-owner-only` (u100): Operation restricted to contract owner
- `err-not-authorized` (u101): Caller lacks required permissions
- `err-not-found` (u102): Resource does not exist
- `err-already-exists` (u103): Resource already registered
- `err-invalid-status` (u104): Invalid proposal status for operation
- `err-already-voted` (u105): Stakeholder has already voted
- `err-voting-closed` (u106): Voting period has ended
- `err-invalid-role` (u107): Invalid stakeholder role specified

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CurriculaDAO
```

2. Navigate to the contract directory:
```bash
cd CurriculaDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register Stakeholders

Only the contract owner can register stakeholders:

```clarity
;; Register an educator
(contract-call? .CurriculaDAO register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)

;; Register a student
(contract-call? .CurriculaDAO register-stakeholder 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u2)

;; Register an administrator
(contract-call? .CurriculaDAO register-stakeholder 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u3)
```

### Submit a Curriculum Proposal

Educators and administrators can submit proposals:

```clarity
(contract-call? .CurriculaDAO submit-proposal
  "Introduction to Blockchain Technology"
  u"A comprehensive course covering blockchain fundamentals, consensus mechanisms, and smart contracts."
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  u1000) ;; voting duration in blocks
```

### Activate Proposal

Contract owner activates proposals to begin voting:

```clarity
(contract-call? .CurriculaDAO activate-proposal u1)
```

### Vote on Proposal

All registered stakeholders can vote:

```clarity
;; Vote in favor
(contract-call? .CurriculaDAO vote-on-proposal u1 true)

;; Vote against
(contract-call? .CurriculaDAO vote-on-proposal u1 false)
```

### Finalize Proposal

Administrators finalize proposals after voting deadline:

```clarity
(contract-call? .CurriculaDAO finalize-proposal u1)
```

### Record Accreditation

Administrators record accreditation for approved proposals:

```clarity
(contract-call? .CurriculaDAO record-accreditation
  u1
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
  u52560) ;; validity duration in blocks (~1 year)
```

### Query Functions

Read proposal information:

```clarity
;; Get proposal details
(contract-call? .CurriculaDAO get-proposal u1)

;; Check voting status
(contract-call? .CurriculaDAO get-voting-status u1)

;; Check if proposal is approved
(contract-call? .CurriculaDAO is-proposal-approved u1)

;; Get stakeholder information
(contract-call? .CurriculaDAO get-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote record
(contract-call? .CurriculaDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get accreditation record
(contract-call? .CurriculaDAO get-accreditation u1)

;; Get total proposal count
(contract-call? .CurriculaDAO get-proposal-count)
```

## Contract Functions Documentation

### Public Functions

#### register-stakeholder
```clarity
(register-stakeholder (address principal) (role uint))
```
Registers a new stakeholder with specified role. Only callable by contract owner.

**Parameters:**
- `address`: Principal address of stakeholder
- `role`: Stakeholder role (u1=educator, u2=student, u3=administrator)

**Returns:** `(response bool uint)`

#### update-stakeholder-status
```clarity
(update-stakeholder-status (address principal) (active bool))
```
Updates stakeholder active status. Only callable by contract owner.

**Parameters:**
- `address`: Principal address of stakeholder
- `active`: Active status (true/false)

**Returns:** `(response bool uint)`

#### submit-proposal
```clarity
(submit-proposal (title (string-ascii 256)) (description (string-utf8 1024))
                 (curriculum-hash (buff 32)) (voting-duration uint))
```
Submits a new curriculum proposal. Only educators and administrators can submit.

**Parameters:**
- `title`: Proposal title (max 256 ASCII characters)
- `description`: Detailed description (max 1024 UTF-8 characters)
- `curriculum-hash`: SHA-256 hash of curriculum document
- `voting-duration`: Duration in blocks for voting period

**Returns:** `(response uint uint)` - Proposal ID on success

#### activate-proposal
```clarity
(activate-proposal (proposal-id uint))
```
Activates a pending proposal to begin voting. Only callable by contract owner.

**Parameters:**
- `proposal-id`: ID of proposal to activate

**Returns:** `(response bool uint)`

#### vote-on-proposal
```clarity
(vote-on-proposal (proposal-id uint) (vote-for bool))
```
Records a vote on an active proposal. All registered stakeholders can vote once.

**Parameters:**
- `proposal-id`: ID of proposal to vote on
- `vote-for`: Vote direction (true=for, false=against)

**Returns:** `(response bool uint)`

#### finalize-proposal
```clarity
(finalize-proposal (proposal-id uint))
```
Finalizes proposal after voting deadline, determining approval status. Only administrators can finalize.

**Parameters:**
- `proposal-id`: ID of proposal to finalize

**Returns:** `(response bool uint)`

#### record-accreditation
```clarity
(record-accreditation (proposal-id uint) (accreditation-hash (buff 32))
                       (valid-duration uint))
```
Records accreditation for approved proposals. Only administrators can record accreditation.

**Parameters:**
- `proposal-id`: ID of approved proposal
- `accreditation-hash`: SHA-256 hash of accreditation document
- `valid-duration`: Validity period in blocks

**Returns:** `(response uint uint)` - Accreditation ID on success

### Read-Only Functions

#### get-stakeholder
```clarity
(get-stakeholder (address principal))
```
Returns stakeholder information.

**Returns:** `(optional {role: uint, registered-at: uint, active: bool})`

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns complete proposal details.

**Returns:** Proposal record or none

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote record for specific proposal and voter.

**Returns:** `(optional {vote: bool, voted-at: uint})`

#### get-accreditation
```clarity
(get-accreditation (accreditation-id uint))
```
Returns accreditation record.

**Returns:** Accreditation record or none

#### get-proposal-count
```clarity
(get-proposal-count)
```
Returns total number of proposals submitted.

**Returns:** `(response uint uint)`

#### get-accreditation-count
```clarity
(get-accreditation-count)
```
Returns total number of accreditations recorded.

**Returns:** `(response uint uint)`

#### is-proposal-approved
```clarity
(is-proposal-approved (proposal-id uint))
```
Checks if proposal has been approved.

**Returns:** `(response bool uint)`

#### get-voting-status
```clarity
(get-voting-status (proposal-id uint))
```
Returns comprehensive voting status for proposal.

**Returns:** `(response {status: uint, votes-for: uint, votes-against: uint, is-open: bool, deadline: uint} uint)`

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy contract in Clarinet console:
```clarity
::deploy_contract CurriculaDAO contracts/CurriculaDAO.clar
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Audit contract thoroughly before mainnet deployment

3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Register initial stakeholders using contract owner account
2. Document contract address and transaction IDs
3. Set up monitoring for contract events
4. Establish governance procedures for proposal submission
5. Create documentation for stakeholders

## Security Considerations

### Access Control
- Contract owner has privileged access for stakeholder registration and proposal activation
- Role-based access control enforces separation of duties
- All state-changing operations verify caller permissions

### Voting Integrity
- Each stakeholder can vote only once per proposal
- Votes are immutable once recorded
- Voting deadlines are enforced at the block height level
- Vote counting uses simple majority rule (votes-for > votes-against)

### Data Integrity
- Curriculum documents referenced by SHA-256 hash
- Accreditation records are immutable once created
- All timestamps use block height for consistency
- Proposal status transitions follow strict workflow

### Best Practices

1. **Stakeholder Management**
   - Verify stakeholder identities before registration
   - Regularly audit active stakeholder list
   - Use multi-signature wallets for administrative roles

2. **Proposal Handling**
   - Store curriculum documents off-chain (IPFS recommended)
   - Include only hashes on-chain for verification
   - Set appropriate voting durations (consider block time)
   - Review proposals before activation

3. **Accreditation Recording**
   - Only record accreditation for thoroughly reviewed proposals
   - Set realistic validity periods
   - Maintain off-chain documentation linking to on-chain records

4. **Operational Security**
   - Protect contract owner private keys with hardware wallets
   - Implement governance procedures for owner key usage
   - Monitor contract for unusual activity
   - Plan for emergency response procedures

### Known Limitations

- No proposal modification after submission
- No vote changing after casting
- Contract owner is single point of control (consider multi-sig wrapper)
- Block time variations affect voting deadline precision
- No automatic proposal expiration or cleanup

## Development

### Running Tests

Create test files in `tests/` directory and run:

```bash
clarinet test
```

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Interact with contract:
```clarity
(contract-call? .CurriculaDAO get-proposal-count)
```

### Code Analysis

Run static analysis:
```bash
clarinet check
```

## License

This project is provided as-is for educational and development purposes. Please review and customize according to your institution's requirements before production deployment.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow Clarity best practices when submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Designed for educational institutions seeking transparent and decentralized curriculum governance solutions.
