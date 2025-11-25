# LearnStream

A decentralized online course platform built on the Stacks blockchain, enabling instructors to create and monetize educational content while providing students with verifiable course completion records.

## Overview

LearnStream is a smart contract-based educational platform that facilitates course creation, enrollment, and content access management. The platform provides transparent revenue sharing between instructors and the platform, immutable enrollment records, and verifiable course completion certificates on the blockchain.

## Features

- **Instructor Registration**: Verified instructor accounts with performance tracking
- **Course Creation**: Instructors can create courses with custom pricing and descriptions
- **Modular Content**: Courses are organized into modules with support for IPFS content hashes
- **Free Previews**: Option to mark specific modules as free preview content
- **Enrollment Management**: Secure enrollment process with automatic payment distribution
- **Progress Tracking**: Track student progress through modules and courses
- **Revenue Distribution**: Automatic payment splitting between instructors and platform
- **Course Completion Certificates**: Blockchain-verified completion records
- **Access Control**: Content access verification based on enrollment status
- **Instructor Analytics**: Track total courses, students, and earnings

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: LearnStream
- **Platform Fee**: 5% (configurable by contract owner)

### Data Structures

#### Courses
```clarity
{
  instructor: principal,
  title: (string-ascii 100),
  description: (string-utf8 500),
  price: uint,
  is-active: bool,
  total-enrolled: uint,
  created-at: uint
}
```

#### Enrollments
```clarity
{
  enrolled-at: uint,
  completed: bool,
  completion-date: (optional uint),
  progress: uint  // 0-100 percentage
}
```

#### Instructors
```clarity
{
  verified: bool,
  total-courses: uint,
  total-students: uint
}
```

#### Course Modules
```clarity
{
  content-hash: (string-ascii 64),  // IPFS hash or similar
  title: (string-ascii 100),
  is-free-preview: bool
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/stacks-academy/installation) (optional, for deployment)
- Node.js and npm (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LearnStream
```

2. Navigate to the contract directory:
```bash
cd LearnStream_contract
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

5. Start the Clarinet console:
```bash
clarinet console
```

## Usage Examples

### For Instructors

#### 1. Register as an Instructor
```clarity
(contract-call? .LearnStream register-as-instructor)
```

#### 2. Create a Course
```clarity
(contract-call? .LearnStream create-course
  "Introduction to Blockchain"
  u"Learn the fundamentals of blockchain technology and smart contracts"
  u1000000)  ;; Price in microSTX
```

#### 3. Add Course Module
```clarity
(contract-call? .LearnStream add-course-module
  u1  ;; course-id
  u1  ;; module-id
  "QmXxxx..."  ;; IPFS content hash
  "Module 1: Blockchain Basics"
  true)  ;; is-free-preview
```

#### 4. Toggle Course Status
```clarity
(contract-call? .LearnStream toggle-course-status u1)
```

### For Students

#### 1. Enroll in a Course
```clarity
(contract-call? .LearnStream enroll-in-course u1)
```

#### 2. Mark Module as Completed
```clarity
(contract-call? .LearnStream complete-module u1 u1)
```

#### 3. Complete Entire Course
```clarity
(contract-call? .LearnStream complete-course u1)
```

### Read-Only Queries

#### Get Course Information
```clarity
(contract-call? .LearnStream get-course u1)
```

#### Check Enrollment Status
```clarity
(contract-call? .LearnStream get-enrollment u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Verify Content Access
```clarity
(contract-call? .LearnStream has-content-access u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

#### Check Module Completion
```clarity
(contract-call? .LearnStream is-module-completed u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1)
```

#### Get Instructor Details
```clarity
(contract-call? .LearnStream get-instructor 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Instructor Earnings
```clarity
(contract-call? .LearnStream get-instructor-earnings 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Platform Fee Percentage
```clarity
(contract-call? .LearnStream get-platform-fee)
```

## Contract Functions Documentation

### Public Functions

#### `register-as-instructor`
Registers the caller as a verified instructor on the platform.

**Parameters**: None

**Returns**: `(response bool uint)`

**Errors**:
- `err-already-exists (u102)`: Instructor already registered

---

#### `create-course`
Creates a new course on the platform.

**Parameters**:
- `title` (string-ascii 100): Course title
- `description` (string-utf8 500): Course description
- `price` (uint): Course price in microSTX

**Returns**: `(response uint uint)` - Returns the new course ID

**Errors**:
- `err-unauthorized (u103)`: Caller is not a registered instructor
- `err-invalid-price (u107)`: Price must be greater than 0

---

#### `add-course-module`
Adds a content module to an existing course.

**Parameters**:
- `course-id` (uint): ID of the course
- `module-id` (uint): ID for the new module
- `content-hash` (string-ascii 64): IPFS hash or content identifier
- `module-title` (string-ascii 100): Module title
- `is-free-preview` (bool): Whether module is available as free preview

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Course does not exist
- `err-unauthorized (u103)`: Caller is not the course instructor

---

#### `enroll-in-course`
Enrolls a student in a course with automatic payment processing.

**Parameters**:
- `course-id` (uint): ID of the course to enroll in

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Course does not exist
- `err-course-inactive (u106)`: Course is not active
- `err-already-enrolled (u104)`: Student is already enrolled
- `err-payment-failed (u108)`: STX transfer failed

**Payment Distribution**:
- 95% to course instructor (default)
- 5% platform fee to contract owner

---

#### `complete-module`
Marks a specific module as completed by the student.

**Parameters**:
- `course-id` (uint): Course ID
- `module-id` (uint): Module ID

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-enrolled (u105)`: Student is not enrolled in the course
- `err-not-found (u101)`: Module does not exist

---

#### `complete-course`
Marks an entire course as completed by the student.

**Parameters**:
- `course-id` (uint): Course ID

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-enrolled (u105)`: Student is not enrolled
- `err-already-completed (u109)`: Course already marked as completed

---

#### `toggle-course-status`
Activates or deactivates a course (instructor only).

**Parameters**:
- `course-id` (uint): Course ID

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found (u101)`: Course does not exist
- `err-unauthorized (u103)`: Caller is not the course instructor

---

#### `update-platform-fee`
Updates the platform fee percentage (contract owner only).

**Parameters**:
- `new-fee-percentage` (uint): New fee percentage (0-100)

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only (u100)`: Only contract owner can update fee
- `err-invalid-price (u107)`: Fee percentage must be between 0-100

---

### Read-Only Functions

#### `get-course`
Retrieves course details by ID.

**Parameters**: `course-id` (uint)

**Returns**: `(optional course-data)`

---

#### `get-enrollment`
Gets enrollment information for a specific student and course.

**Parameters**:
- `course-id` (uint)
- `student` (principal)

**Returns**: `(optional enrollment-data)`

---

#### `has-content-access`
Checks if a student has access to a specific module.

**Parameters**:
- `course-id` (uint)
- `student` (principal)
- `module-id` (uint)

**Returns**: `bool` - true if student has access (enrolled or free preview)

---

#### `is-module-completed`
Checks if a student has completed a specific module.

**Parameters**:
- `course-id` (uint)
- `student` (principal)
- `module-id` (uint)

**Returns**: `bool`

---

#### `get-instructor`
Retrieves instructor profile information.

**Parameters**: `instructor` (principal)

**Returns**: `(optional instructor-data)`

---

#### `get-instructor-earnings`
Gets total earnings for an instructor.

**Parameters**: `instructor` (principal)

**Returns**: `(response uint uint)`

---

#### `get-course-module`
Retrieves module information.

**Parameters**:
- `course-id` (uint)
- `module-id` (uint)

**Returns**: `(optional module-data)`

---

#### `get-platform-fee`
Gets the current platform fee percentage.

**Parameters**: None

**Returns**: `(response uint uint)`

---

#### `get-contract-owner`
Returns the contract owner principal.

**Parameters**: None

**Returns**: `(response principal uint)`

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract LearnStream ./contracts/LearnStream.clar
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and test thoroughly on testnet first

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Checklist

- [ ] Verify contract deployment on explorer
- [ ] Test instructor registration
- [ ] Create a test course
- [ ] Test enrollment process
- [ ] Verify payment distribution
- [ ] Test all read-only functions
- [ ] Monitor contract for any issues

## Security Notes

### Best Practices

1. **Payment Validation**: The contract validates all payment transfers and reverts on failure
2. **Access Control**: Functions are protected with appropriate authorization checks
3. **Double Enrollment Prevention**: Students cannot enroll in the same course twice
4. **Instructor Authorization**: Only course creators can modify their courses
5. **Owner-Only Functions**: Platform fee updates restricted to contract owner

### Important Considerations

1. **Price Setting**: Instructors should ensure course prices are set correctly before activation
2. **Content Hash Integrity**: Store content hashes securely (recommend IPFS for decentralized storage)
3. **Platform Fee**: Default 5% fee applies to all course enrollments
4. **Irreversible Transactions**: Course enrollments and payments are final once processed
5. **Course Deactivation**: Deactivating a course prevents new enrollments but maintains existing access

### Known Limitations

1. Module completion tracking is manual and requires student action
2. No built-in refund mechanism (would require separate implementation)
3. Content storage is off-chain (only hashes stored on-chain)
4. No course rating or review system (could be added as extension)
5. Platform fee changes do not affect existing enrollments

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Comprehensive integration testing
- Load testing for high-volume scenarios
- Review of payment distribution logic
- Access control verification

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Resource not found (course, module, etc.) |
| u102 | err-already-exists | Resource already exists (duplicate registration) |
| u103 | err-unauthorized | Caller not authorized for this action |
| u104 | err-already-enrolled | Student already enrolled in course |
| u105 | err-not-enrolled | Student not enrolled in course |
| u106 | err-course-inactive | Course is not currently active |
| u107 | err-invalid-price | Invalid price value provided |
| u108 | err-payment-failed | STX transfer failed |
| u109 | err-already-completed | Course already marked as completed |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is open source. Please refer to the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on the project repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and composability of Bitcoin.
