## Overview

CourseProof is a decentralized course completion verification system built on the Stacks blockchain using Clarity smart contracts. It provides an immutable, trustless oracle for verifying and storing educational achievements and course certifications.

## Features

- **Certificate Registration**: Institutions can register and issue verifiable course completion certificates
- **Multi-Level Verification**: Support for different verification levels (basic, verified, premium)
- **Certificate Validation**: Anyone can verify the authenticity of a certificate on-chain
- **Revocation Management**: Institutions can revoke certificates if needed (e.g., fraud detection)
- **Institution Management**: Track authorized educational institutions and their credentials
- **Student Records**: Maintain immutable student achievement records
- **Batch Operations**: Support for bulk certificate issuance
- **Expiration Handling**: Optional certificate expiration dates
- **Query Functions**: Rich set of read-only functions for certificate lookup

## Architecture

The smart contract manages:
- Institution registry with approval status
- Course catalog with metadata
- Certificate issuance and tracking
- Verification levels and timestamps
- Student achievement history
- Revocation management

## Data Structures

### Institutions
- Institution ID
- Name
- Admin principal
- Approval status
- Registration timestamp

### Courses
- Course ID
- Course name
- Institution ID
- Credit hours
- Course category

### Certificates
- Certificate ID
- Student principal
- Course ID
- Institution ID
- Issue date
- Verification level
- Expiration date
- Revocation status

## Usage

### For Institutions

1. Register institution
2. Add courses to the catalog
3. Issue certificates to students
4. Manage certificate lifecycle (revoke if necessary)

### For Students

1. Receive certificates from institutions
2. Share certificate ID for verification
3. View own achievement history

### For Verifiers

1. Check certificate validity using certificate ID
2. View certificate details
3. Verify institution authenticity

## Security Features

- Only authorized institutions can issue certificates
- Students cannot self-issue certificates
- Immutable record keeping
- Time-stamped verifications
- Admin controls for institution approval

## Technical Requirements

- Stacks blockchain
- Clarinet CLI for development and testing
- Clarity smart contract language

## Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet integrate
```

## License

MIT License
