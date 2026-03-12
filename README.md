## Overview

BudgetNet is a decentralized system for tracking public fund expenditures, providing complete transparency and accountability for government and organizational budgets. Citizens and stakeholders can view, monitor, and audit how public funds are being allocated and spent in real-time.

## Features

### Core Functionality
- **Budget Creation**: Government entities can create new budget allocations with specific categories and amounts
- **Expenditure Tracking**: Real-time tracking of fund disbursements with detailed metadata
- **Transparency Dashboard**: Public access to all budget and expenditure data
- **Category Management**: Organize expenditures by categories (healthcare, education, infrastructure, etc.)
- **Approval Workflow**: Multi-level approval system for large expenditures
- **Audit Trail**: Immutable record of all financial transactions and modifications

### Key Benefits
- **Complete Transparency**: All budget data is publicly accessible on the blockchain
- **Immutable Records**: Cannot be altered or deleted once recorded
- **Real-time Updates**: Immediate visibility into fund usage
- **Accountability**: Clear trail of who approved and authorized expenditures
- **Citizen Engagement**: Public can monitor and engage with budget processes

## Smart Contract Architecture

### Main Contract: `budget-tracker.clar`
The core contract handles:
- Budget allocation management
- Expenditure recording and tracking  
- User permission management
- Data retrieval functions
- Approval workflows

### Data Structures
- **Budgets**: Contains allocation amounts, categories, and status
- **Expenditures**: Individual spending records with metadata
- **Users**: Permission levels (admin, auditor, viewer)
- **Categories**: Spending classification system

## Getting Started

### Prerequisites
- Clarinet CLI tool
- Stacks wallet for interaction
- Node.js for testing

### Installation
1. Clone the repository
2. Navigate to project directory
3. Run `clarinet check` to validate contracts
4. Run `clarinet test` to execute test suite

### Usage
Deploy the contract to Stacks blockchain and interact through:
- Web3 applications
- Stacks CLI
- Custom frontend applications

## Contract Functions

### Administrative Functions
- `create-budget`: Create new budget allocation
- `add-authorized-user`: Manage user permissions
- `update-budget-status`: Modify budget status

### Expenditure Functions  
- `record-expenditure`: Log new spending
- `approve-expenditure`: Multi-level approval system
- `update-expenditure-status`: Modify expenditure records

### Query Functions
- `get-budget`: Retrieve budget information
- `get-expenditure`: Get expenditure details
- `get-total-spent`: Calculate category totals
- `get-user-permissions`: Check user access levels

## Security Features
- Multi-signature approvals for large amounts
- Role-based access control
- Immutable audit trails
- Input validation and error handling

## Testing
Comprehensive test suite covers:
- Budget creation and management
- Expenditure recording and approval
- Permission system validation
- Error handling scenarios
- Edge cases and security tests

## Contributing
This is an open-source project aimed at improving government transparency worldwide. Contributions are welcome following standard GitHub workflow.

## License
MIT License - see LICENSE file for details

## Support
For questions or support, please open an issue in the GitHub repository.