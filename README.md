# Athletic Scholarship Fund Smart Contract

A comprehensive Clarity smart contract for managing athletic scholarship applications, fund distribution, and athlete verification on the Stacks blockchain.

## Overview

This contract enables transparent and decentralized management of athletic scholarships, allowing athletes to apply for funding, contributors to donate, and administrators to approve and disburse scholarships based on merit and verification.

## Features

### 🎓 Athlete Management
- **Registration**: Athletes register with name, sport, and GPA
- **Profile Updates**: Modify personal information as needed
- **Verification**: Authorized approvers verify athlete eligibility
- **History Tracking**: Complete record of scholarships received

### 💰 Fund Management
- **Public Contributions**: Anyone can contribute STX to the scholarship fund
- **Balance Tracking**: Real-time fund balance monitoring
- **Minimum Amounts**: Configurable minimum scholarship thresholds
- **Contributor Records**: Track all donations and donors

### 📝 Scholarship Workflow
1. **Application**: Verified athletes apply with sport, amount, and academic year
2. **Approval**: Authorized approvers review and approve applications
3. **Disbursement**: Approved scholarships are transferred to athletes
4. **Audit Trail**: Complete history with approver identification

### 🔐 Security & Authorization
- **Owner Controls**: Contract owner has ultimate authority
- **Authorized Approvers**: Delegate approval rights to trusted parties
- **Role Validation**: All sensitive operations require proper authorization
- **Balance Checks**: Prevents over-disbursement of funds

## Contract Functions

### Public Functions

#### Athlete Functions
- `register-athlete(name, sport, gpa)` - Register as a new athlete
- `update-athlete-profile(name, sport, gpa)` - Update profile information
- `apply-for-scholarship(sport, amount, academic-year)` - Submit scholarship application

#### Fund Functions
- `contribute-funds(amount)` - Donate STX to the scholarship fund

#### Admin Functions (Owner/Approvers Only)
- `verify-athlete(athlete)` - Verify athlete eligibility
- `approve-scholarship(scholarship-id)` - Approve a scholarship application
- `reject-scholarship(scholarship-id)` - Reject a scholarship application
- `disburse-scholarship(scholarship-id)` - Transfer funds to approved athlete
- `add-approver(approver)` - Grant approval rights (owner only)
- `remove-approver(approver)` - Revoke approval rights (owner only)
- `withdraw-unused-funds(amount)` - Withdraw excess funds (owner only)
- `set-min-scholarship-amount(amount)` - Set minimum scholarship threshold (owner only)

### Read-Only Functions
- `get-scholarship(scholarship-id)` - Retrieve scholarship details
- `get-athlete-profile(athlete)` - View athlete information
- `get-contributor-info(contributor)` - View contributor statistics
- `get-total-fund-balance()` - Check current fund balance
- `get-scholarship-counter()` - Get total scholarships created
- `get-min-scholarship-amount()` - View minimum scholarship amount

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner-only operation |
| u101 | Record not found |
| u102 | Record already exists |
| u103 | Insufficient funds |
| u104 | Invalid amount |
| u105 | Scholarship not approved |
| u106 | Already disbursed |
| u107 | Deadline passed |
| u108 | Invalid status |

## Usage Example

### 1. Contributing to the Fund
```clarity
(contract-call? .athletic-scholarship contribute-funds u5000000) ;; 5 STX
```

### 2. Registering as an Athlete
```clarity
(contract-call? .athletic-scholarship register-athlete 
    "John Doe" 
    "Basketball" 
    u375) ;; 3.75 GPA
```

### 3. Applying for Scholarship
```clarity
(contract-call? .athletic-scholarship apply-for-scholarship 
    "Basketball" 
    u2000000 ;; 2 STX
    "2025-2026")
```

### 4. Approving and Disbursing (Admin)
```clarity
;; Verify athlete first
(contract-call? .athletic-scholarship verify-athlete 'ST1ATHLETE...)

;; Approve application
(contract-call? .athletic-scholarship approve-scholarship u1)

;; Disburse funds
(contract-call? .athletic-scholarship disburse-scholarship u1)
```

## Data Structures

### Scholarship Record
- `athlete`: Principal address of applicant
- `sport`: Athletic discipline
- `amount`: Scholarship amount in microSTX
- `academic-year`: Year of study
- `approved`: Approval status
- `disbursed`: Disbursement status
- `application-date`: Block height of application
- `approver`: Principal who approved (optional)

### Athlete Profile
- `name`: Full name
- `sport`: Primary sport
- `gpa`: Grade point average (×100)
- `verified`: Verification status
- `total-received`: Cumulative scholarships received
- `active-scholarships`: Number of active scholarships

### Contributor Record
- `total-contributed`: Cumulative donation amount
- `contribution-count`: Number of donations
- `last-contribution`: Block height of last donation

## Best Practices

1. **Verify Athletes**: Always verify athletes before approving scholarships
2. **Fund Balance**: Ensure sufficient funds before approving large scholarships
3. **Multiple Approvers**: Add multiple trusted approvers for decentralization
4. **Regular Audits**: Monitor fund balance and disbursements regularly
5. **Minimum Amounts**: Set appropriate minimum scholarship amounts

## Security Considerations

- Only verified athletes can apply for scholarships
- All disbursements require prior approval
- Balance checks prevent over-disbursement
- Authorization checks on all admin functions
- Immutable audit trail for transparency

## Deployment

Deploy using Clarinet or Stacks CLI:
```bash
clarinet deploy --network testnet
```

## Testing

Test all functions thoroughly before mainnet deployment:
```bash
clarinet test
```
