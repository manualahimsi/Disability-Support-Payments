# 🦾 Disability Support Payments Smart Contract

A comprehensive Clarity smart contract for managing disability support payments on the Stacks blockchain. This contract enables secure, transparent, and automated distribution of financial support to individuals with disabilities.

## 🚀 Features

- 👤 **Admin Management**: Secure admin controls for contract administration
- 📝 **Beneficiary Registration**: Register beneficiaries with disability level classification
- 💰 **Automated Payments**: Process regular monthly payments based on disability level
- 🚨 **Emergency Payments**: Admin-controlled emergency payment functionality
- 📊 **Payment History**: Complete audit trail of all payments
- ⏰ **Payment Scheduling**: Built-in payment interval controls (144 blocks ≈ 1 day)
- 🔒 **Status Management**: Active/Suspended/Terminated beneficiary status controls

## 💸 Payment Levels

| Disability Level | Monthly Payment | Description |
|------------------|----------------|-------------|
| 🟢 Mild (1) | 5 STX | Basic support level |
| 🟡 Moderate (2) | 10 STX | Moderate support level |
| 🔴 Severe (3) | 20 STX | Maximum support level |

## 📋 Contract Functions

### 👑 Admin Functions

#### `set-admin`
Transfer admin privileges to a new address.
```clarity
(set-admin 'SP1ABC...)
```

#### `register-beneficiary`
Register a new beneficiary with specified disability level.
```clarity
(register-beneficiary 'SP2DEF... u2) ;; Register with moderate disability level
```

#### `update-beneficiary-status`
Update beneficiary status (1=Active, 2=Suspended, 3=Terminated).
```clarity
(update-beneficiary-status u1 u2) ;; Suspend beneficiary ID 1
```

#### `emergency-payment`
Process emergency payment to beneficiary.
```clarity
(emergency-payment u1 u3000000) ;; Emergency payment of 3 STX
```

#### `withdraw-funds`
Withdraw excess funds from contract.
```clarity
(withdraw-funds u10000000) ;; Withdraw 10 STX
```

### 💰 Public Functions

#### `fund-contract`
Anyone can fund the contract to support payments.
```clarity
(fund-contract u50000000) ;; Fund contract with 50 STX
```

#### `process-payment`
Process regular payment for eligible beneficiary.
```clarity
(process-payment u1) ;; Process payment for beneficiary ID 1
```

### 📖 Read-Only Functions

#### `get-admin`
Get current admin address.
```clarity
(get-admin)
```

#### `get-contract-balance`
Get current contract balance.
```clarity
(get-contract-balance)
```

#### `get-total-beneficiaries`
Get total number of registered beneficiaries.
```clarity
(get-total-beneficiaries)
```

#### `get-beneficiary`
Get beneficiary details by ID.
```clarity
(get-beneficiary u1)
```

#### `get-beneficiary-by-wallet`
Get beneficiary details by wallet address.
```clarity
(get-beneficiary-by-wallet 'SP1ABC...)
```

#### `get-payment-details`
Get payment history details by payment ID.
```clarity
(get-payment-details u1)
```

#### `calculate-next-payment`
Check if payment is due and calculate amount.
```clarity
(calculate-next-payment u1)
```

## 🛠️ Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)

### Getting Started

1. **Clone the repository**
```bash
git clone <repository-url>
cd Disability-Support-Payments
```

2. **Check contract syntax**
```bash
clarinet check
```

3. **Run tests**
```bash
npm install
npm test
```

4. **Start console**
```bash
clarinet console
```

## 📊 Usage Example

### Basic Workflow

1. **Fund the contract**
```clarity
(contract-call? .Disability-Support-Payments fund-contract u100000000) ;; Fund with 100 STX
```

2. **Register a beneficiary** (Admin only)
```clarity
(contract-call? .Disability-Support-Payments register-beneficiary 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u3)
```

3. **Process regular payment**
```clarity
(contract-call? .Disability-Support-Payments process-payment u1)
```

4. **Check beneficiary status**
```clarity
(contract-call? .Disability-Support-Payments get-beneficiary u1)
```

## 🔐 Security Features

- ✅ **Admin Authorization**: All admin functions require proper authorization
- ✅ **Input Validation**: Comprehensive input validation for all parameters
- ✅ **Payment Controls**: Built-in payment interval and amount limits
- ✅ **Status Management**: Beneficiary status controls prevent unauthorized payments
- ✅ **Balance Checks**: Ensures sufficient contract balance before payments

## 📈 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller not authorized |
| u101 | ERR_INVALID_AMOUNT | Invalid payment amount |
| u102 | ERR_BENEFICIARY_NOT_FOUND | Beneficiary doesn't exist |
| u103 | ERR_BENEFICIARY_EXISTS | Beneficiary already registered |
| u104 | ERR_INSUFFICIENT_FUNDS | Not enough contract balance |
| u105 | ERR_PAYMENT_FAILED | Payment processing failed |
| u106 | ERR_INVALID_STATUS | Invalid beneficiary status |
| u107 | ERR_PAYMENT_NOT_DUE | Payment not yet due |
| u108 | ERR_INVALID_DISABILITY_LEVEL | Invalid disability level |

## 📝 Contract Constants

- **Payment Interval**: 144 blocks (~1 day)
- **Min Payment**: 1 STX
- **Max Payment**: 50 STX
- **Disability Levels**: 1 (Mild), 2 (Moderate), 3 (Severe)
- **Status Types**: 1 (Active), 2 (Suspended), 3 (Terminated)

## 🤝 Contributing

Contributions are welcome! Please ensure all tests pass and follow the existing code style.

## 📜 License

This project is open source and available under the MIT License.

---

*Built with ❤️ for accessibility and financial inclusion on Stacks blockchain* 🌟

# Disability Support Payments

