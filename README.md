# Academic Credential Verification

A comprehensive blockchain-based system for verifying and managing academic credentials using Stacks smart contracts. This system enables educational institutions to issue tamper-proof digital credentials while allowing employers and other verifiers to instantly validate the authenticity of academic achievements.

## System Architecture

This project consists of two primary smart contracts:

### 1. Credential Registry
The credential registry serves as the core storage and management layer for all academic credentials. It maintains a comprehensive database of issued credentials, their metadata, and institutional information. The contract handles credential issuance, updates, and maintains immutable records of all academic achievements on the blockchain.

### 2. Verification System  
The verification system provides streamlined validation mechanisms for checking credential authenticity. It interfaces with the credential registry to perform real-time verification queries, enabling instant validation of academic credentials without compromising student privacy or security.

## Key Features

- **Immutable Record Keeping**: All credentials are stored permanently on the Stacks blockchain
- **Privacy-Preserving**: Students control access to their credential data
- **Instant Verification**: Real-time validation through blockchain queries
- **Multi-Institution Support**: Supports credentials from multiple educational institutions
- **Fraud Prevention**: Cryptographically secure credential issuance and verification
- **Standardized Format**: Common credential format across institutions

## Smart Contract Functionality

### Credential Registry Contract
- Issue new academic credentials with complete metadata
- Update credential status (active, revoked, suspended)
- Manage institutional authority and permissions
- Track credential issuance history and statistics
- Handle bulk credential operations for institutions

### Verification System Contract
- Perform instant credential authenticity checks
- Validate credential issuer authority
- Check credential status and validity periods  
- Generate verification reports and audit trails
- Support batch verification operations

## Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v16 or higher)
- Git

### Installation
```bash
git clone https://github.com/samadeoti526/academic-credential-verification.git
cd academic-credential-verification
npm install
```

### Build and Test
```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Deploy to local environment
clarinet deployments apply -d
```

### Testing Commands
```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/credential-registry_test.ts
clarinet test tests/verification-system_test.ts

# Interactive console testing
clarinet console
```

## Usage Examples

### Issue a Credential
```clarity
(contract-call? .credential-registry issue-credential 
  student-principal 
  institution-id 
  degree-data 
  completion-date)
```

### Verify a Credential  
```clarity
(contract-call? .verification-system verify-credential 
  credential-id 
  requester-principal)
```

## Security Considerations

This system implements multiple security layers including cryptographic hashing, digital signatures, and access control mechanisms. All credential data is validated before storage, and the verification process includes comprehensive authenticity checks.

## Contributing

Please read our contributing guidelines and submit pull requests for improvements and bug fixes. All contributions must include appropriate tests and documentation.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
