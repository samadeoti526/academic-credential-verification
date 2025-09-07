# Academic Credential Verification Smart Contracts

## Overview

This pull request introduces a comprehensive blockchain-based academic credential verification system built on Stacks. The system consists of two main smart contracts that work together to provide secure, tamper-proof academic credential management and verification services.

## Changes

### New Smart Contracts

#### 1. Credential Registry (`credential-registry.clar`)
- **Purpose**: Core storage and management system for academic credentials
- **Key Features**:
  - Institution registration and authorization management
  - Academic credential issuance with comprehensive metadata
  - Credential status tracking (active, suspended, revoked, pending)
  - Multi-degree type support (Bachelor, Master, Doctorate, Certificate, Diploma)
  - Student and institution credential mapping
  - Immutable credential records with cryptographic hashing

**Main Functions**:
- `register-institution`: Admin function to register new educational institutions
- `issue-credential`: Institution function to issue new academic credentials
- `update-credential-status`: Modify credential status (revoke, suspend, etc.)
- `get-credential`: Retrieve credential information
- `get-student-credentials`: Get all credentials for a specific student

#### 2. Verification System (`verification-system.clar`)
- **Purpose**: Provides verification services for stored academic credentials
- **Key Features**:
  - Multiple verification types (basic, detailed, audit)
  - Authorized verifier management
  - Verification request tracking and audit trails
  - Batch verification capabilities
  - Verification expiry management
  - Verifier performance statistics

**Main Functions**:
- `request-verification`: Create a new verification request
- `complete-verification`: Authorized verifiers complete verification
- `batch-verify`: Process multiple credentials simultaneously
- `authorize-verifier`: Admin function to authorize verification entities
- `audit-verification`: Create audit trails for verification requests

## Technical Implementation

### Data Structures
- Comprehensive mapping systems for credentials, institutions, and verifications
- Proper error handling with descriptive error constants
- Type-safe data validation and status management
- Efficient list management with size constraints

### Security Features
- Role-based access control (contract owner, institution admins, authorized verifiers)
- Input validation for all user-provided data
- Credential integrity through cryptographic hashing
- Authorization checks for all sensitive operations

## Testing

Run the following commands to test the contracts:

```bash
# Check contract syntax
clarinet check

# Run contract tests
clarinet test

# Interactive testing
clarinet console
```

## Verification Checklist

- [x] Smart contracts compile without errors
- [x] All functions have proper error handling
- [x] Access control implemented for sensitive operations
- [x] Data validation present for user inputs
- [x] Comprehensive documentation in code comments
- [x] No cross-contract calls or trait usage (as required)
- [x] Both contracts exceed 150 lines of code
- [x] Clean Clarity syntax throughout
- [x] Proper data type usage

## Usage Examples

### Registering an Institution
```clarity
(contract-call? .credential-registry register-institution 
  "Stanford University" 
  "USA" 
  'ST1UNIVERSITY_ADMIN_ADDRESS)
```

### Issuing a Credential
```clarity
(contract-call? .credential-registry issue-credential 
  'ST1STUDENT_ADDRESS 
  u1  ;; Bachelor degree
  "Computer Science" 
  u1234567890  ;; graduation date
  0x1234...  ;; credential hash
  (some u350)  ;; GPA (3.50)
  (some "Magna Cum Laude"))
```

### Requesting Verification
```clarity
(contract-call? .verification-system request-verification 
  u1  ;; credential ID
  u1  ;; basic verification
)
```

## License

This project is licensed under the MIT License.
