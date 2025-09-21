# TokenIssuer

TokenIssuer is a decentralized address reputation system smart contract designed for assessing token project issuer credibility and success scoring on the Stacks blockchain. This contract provides a transparent and community-driven approach to evaluate the track record of token project creators, helping investors make informed decisions.

## Features

- **Issuer Registration**: Token project creators can register to build their reputation profile
- **Project Tracking**: Complete lifecycle management of token projects from creation to completion
- **Reputation Scoring**: Dynamic scoring system (0-100) based on project success rates and outcomes
- **Community Ratings**: Community-driven feedback system with 1-5 star ratings and comments
- **Verification System**: Admin-controlled verification for KYC, audits, and community endorsements
- **Success Rate Calculation**: Automated calculation of issuer success rates based on project outcomes
- **Transparent History**: Immutable record of all projects and their outcomes

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Key Components

- **Reputation Scores**: 0-100 scale with initial score of 50
- **Project Status**: Active, Successful, Failed, Cancelled
- **Community Ratings**: 1-5 star rating system
- **Verification Types**: KYC, Audit, Community verification
- **Time Tracking**: Block-height based timestamps for all activities

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) - For development dependencies
- [Git](https://git-scm.com/) - Version control

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TokenIssuer
```

2. Install dependencies:
```bash
cd TokenIssuer_contract
npm install
```

3. Verify contract compilation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as an Issuer

```clarity
;; Register yourself as a token project issuer
(contract-call? .TokenIssuer register-issuer)
```

### Add a New Project

```clarity
;; Add a new token project
(contract-call? .TokenIssuer add-project
  "MyAwesomeToken"
  u1000000 ;; target amount in microSTX
  u1440    ;; duration in blocks (~10 days)
)
```

### Update Project Status

```clarity
;; Mark project as successful with final raised amount
(contract-call? .TokenIssuer update-project-status
  u1           ;; project-id
  u800000      ;; final raised amount
  "successful" ;; status
)
```

### Submit Community Rating

```clarity
;; Rate an issuer (1-5 stars)
(contract-call? .TokenIssuer submit-rating
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM ;; issuer address
  u4                                            ;; 4-star rating
  "Great project delivery and communication"    ;; comment
)
```

### Query Issuer Reputation

```clarity
;; Get complete reputation data for an issuer
(contract-call? .TokenIssuer get-issuer-reputation
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

## Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `register-issuer` | Register as a new token project issuer | None |
| `add-project` | Create a new token project | `project-name`, `target-amount`, `duration-blocks` |
| `update-project-status` | Update project outcome and status | `project-id`, `final-raised-amount`, `status` |
| `submit-rating` | Submit community rating for an issuer | `issuer`, `rating`, `comment` |
| `verify-issuer` | Verify an issuer (admin only) | `issuer`, `verification-type`, `validity-blocks` |
| `update-admin` | Update contract administrator | `new-admin` |

### Read-Only Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `get-issuer-reputation` | Retrieve issuer reputation data | `issuer` |
| `get-project-details` | Get specific project information | `issuer`, `project-id` |
| `get-community-rating` | Get rating from specific community member | `issuer`, `rater` |
| `get-verification-record` | Get issuer verification details | `issuer` |
| `get-success-rate` | Calculate issuer success rate percentage | `issuer` |
| `get-total-issuers` | Get total number of registered issuers | None |
| `get-contract-admin` | Get current contract administrator | None |
| `is-issuer-verified` | Check if issuer verification is active | `issuer` |

### Data Structure

#### Issuer Reputation
```clarity
{
  reputation-score: uint,      ;; 0-100 score
  total-projects: uint,        ;; Total projects created
  successful-projects: uint,   ;; Successfully completed projects
  failed-projects: uint,       ;; Failed projects
  total-raised: uint,          ;; Total amount raised across all projects
  registration-block: uint,    ;; Block when issuer registered
  last-updated: uint,          ;; Last update block
  is-verified: bool           ;; Verification status
}
```

#### Project Data
```clarity
{
  project-name: (string-ascii 64),  ;; Project name
  target-amount: uint,              ;; Target fundraising amount
  raised-amount: uint,              ;; Actually raised amount
  status: (string-ascii 20),        ;; "active", "successful", "failed", "cancelled"
  created-block: uint,              ;; Creation block
  end-block: uint                   ;; Project end block
}
```

## Deployment

### Local Development (Devnet)

1. Start local Stacks node:
```bash
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control
- **Contract Admin**: Only the contract admin can verify issuers and update admin privileges
- **Self-Registration**: Anyone can register as an issuer
- **Project Management**: Only project creators can update their own project status
- **Community Ratings**: Users cannot rate themselves

### Data Integrity
- **Immutable Records**: All project outcomes and ratings are permanently stored on-chain
- **Score Bounds**: Reputation scores are automatically bounded between 0-100
- **Verification Expiry**: Verification records include expiry dates for time-limited validations

### Economic Considerations
- **No Token Requirements**: No STX or token payments required for basic functionality
- **Gas Costs**: Users pay transaction fees for all state-changing operations
- **Sybil Resistance**: Consider implementing stake requirements for enhanced sybil resistance

### Best Practices
- Verify issuer credentials through multiple verification types
- Consider multiple community ratings before making investment decisions
- Monitor project progress and update status promptly upon completion
- Regularly review and update verification records as needed

### Known Limitations
- No automatic project status updates - requires manual intervention
- Community ratings are not weighted by rater reputation
- No dispute resolution mechanism for contested project outcomes
- Verification system relies on trusted admin for initial implementations

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 400 | `ERR_INVALID_SCORE` | Invalid score value provided |
| 401 | `ERR_NOT_AUTHORIZED` | Insufficient permissions for operation |
| 404 | `ERR_ISSUER_NOT_FOUND` | Specified issuer not found |
| 409 | `ERR_ALREADY_EXISTS` | Issuer already registered |
| 422 | `ERR_INVALID_PARAMS` | Invalid parameters provided |

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass with `clarinet test`
6. Submit a pull request

## License

This project is open source. Please refer to the LICENSE file for details.