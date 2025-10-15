# Irrigato 💧🌾

## Overview

Irrigato is a community-based irrigation rights management system built on the Stacks blockchain. It enables equitable water sharing among farmers and agricultural communities through transparent allocation, usage tracking, and automated enforcement of water rights.

## Mission

To democratize water resource management by creating a transparent, fair, and efficient system for allocating and tracking irrigation rights, ensuring sustainable agricultural practices and equitable access to water resources.

## System Architecture

The Irrigato system consists of two main smart contracts:

### 1. Water Rights Management Contract (`water-rights.clar`)
- **Rights Registration**: Register and manage irrigation water rights
- **Allocation Management**: Distribute water allocations based on rights and availability
- **Transfer System**: Enable trading and transfer of water rights between users
- **Season Management**: Handle seasonal water allocations and renewals
- **Priority System**: Manage water distribution priorities during scarcity

### 2. Usage Tracking Contract (`usage-tracker.clar`)
- **Usage Monitoring**: Track real-time water consumption by users
- **Compliance Enforcement**: Monitor adherence to allocated water limits
- **Reporting System**: Generate usage reports and analytics
- **Penalty Management**: Handle violations and penalty assessments
- **Conservation Incentives**: Reward water conservation efforts

## Key Features

### 💧 **Equitable Water Distribution**
- Fair allocation based on registered rights and land size
- Priority system for essential vs. non-essential usage
- Seasonal adjustments based on water availability
- Emergency allocation protocols during drought conditions

### 📊 **Transparent Usage Tracking**
- Real-time monitoring of water consumption
- Public visibility of usage vs. allocation
- Historical usage data and trends
- Automated compliance checking

### 🔄 **Flexible Rights Management**
- Transfer and trading of water rights
- Temporary allocation sharing during emergencies
- Seasonal and permanent rights categories
- Community governance for allocation policies

### 🏆 **Conservation Incentives**
- Reward system for under-usage of allocations
- Penalties for excessive water consumption
- Conservation challenges and competitions
- Efficiency rating system for users

### 🤝 **Community Governance**
- Democratic decision-making on allocation policies
- Dispute resolution mechanisms
- Community emergency response protocols
- Transparent penalty and reward systems

## Contract Functions

### Water Rights Management Contract
- `register-rights`: Register new irrigation rights
- `allocate-water`: Distribute seasonal water allocations
- `transfer-rights`: Transfer rights between users
- `update-allocation`: Modify allocations based on availability
- `set-priority`: Establish usage priorities
- `get-rights-info`: Retrieve user's water rights details

### Usage Tracking Contract
- `record-usage`: Log water consumption
- `check-compliance`: Verify usage against allocation
- `report-violation`: Report usage violations
- `distribute-rewards`: Award conservation incentives
- `generate-report`: Create usage analytics
- `get-usage-data`: Retrieve user consumption history

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Irrigato
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage Example

#### Registering Water Rights
```clarity
(contract-call? .water-rights register-rights 
  u100   ;; Land area in acres
  u5000  ;; Annual water allocation in gallons
  "Farm-001" ;; Property identifier
  "Agricultural") ;; Usage type
```

#### Recording Water Usage
```clarity
(contract-call? .usage-tracker record-usage 
  u250   ;; Water used in gallons
  "Irrigation") ;; Usage category
```

#### Transferring Water Rights
```clarity
(contract-call? .water-rights transfer-rights 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; Recipient
  u1000  ;; Amount to transfer
  u30)   ;; Duration in days
```

## Project Structure

```
Irrigato/
├── contracts/
│   ├── water-rights.clar       # Water rights management
│   └── usage-tracker.clar      # Usage monitoring & enforcement
├── tests/
│   ├── water-rights_test.ts    # Water rights contract tests
│   └── usage-tracker_test.ts   # Usage tracking contract tests
├── settings/
│   ├── Devnet.toml            # Development network settings
│   ├── Testnet.toml           # Testnet settings
│   └── Mainnet.toml           # Mainnet settings
├── Clarinet.toml              # Project configuration
├── package.json               # Node.js dependencies
└── README.md                  # This file
```

## Water Management Categories

### Usage Types
- **🌾 Agricultural**: Primary farming irrigation
- **🏡 Residential**: Home garden and landscaping
- **🏭 Industrial**: Commercial agricultural operations
- **🌳 Conservation**: Environmental protection usage
- **🚨 Emergency**: Drought and emergency allocation

### Priority Levels
1. **Critical**: Essential crop irrigation during growing season
2. **High**: Regular agricultural maintenance
3. **Medium**: Secondary crops and landscaping
4. **Low**: Non-essential irrigation and recreational use

### Allocation Periods
- **Spring**: March-May allocation cycle
- **Summer**: June-August peak usage period  
- **Fall**: September-November harvest irrigation
- **Winter**: December-February minimal allocation

## Governance Model

### Decision Making
- **Community Vote**: Major policy changes require 60% approval
- **Emergency Powers**: Quick response during water shortages
- **Appeals Process**: Fair resolution of disputes and penalties
- **Transparency**: All allocations and usage data publicly available

### Penalty Structure
- **Warning**: First offense - educational notice
- **Fine**: 10% penalty on next season's allocation
- **Restriction**: Temporary reduction in water rights
- **Suspension**: Severe violations result in rights suspension

## Conservation Features

### Efficiency Metrics
- **Usage Ratio**: Actual usage vs. allocated amount
- **Seasonal Efficiency**: Performance across different seasons  
- **Conservation Score**: Overall water stewardship rating
- **Community Ranking**: Comparison with peer users

### Reward System
- **Conservation Tokens**: Earned for under-usage of allocations
- **Priority Credits**: Enhanced priority during shortages
- **Fee Reductions**: Lower costs for efficient users
- **Recognition**: Community acknowledgment of conservation leaders

## Technical Specifications

### Data Storage
- **Water Rights**: Registered allocations and ownership
- **Usage Records**: Time-stamped consumption data
- **Transfer History**: Complete audit trail of rights transfers
- **Compliance Data**: Violation and penalty records

### Security Features
- **Multi-signature**: Important operations require multiple approvals
- **Time-locks**: Prevent rapid manipulation of allocations
- **Rate Limiting**: Prevent spam and abuse of system functions
- **Access Control**: Role-based permissions for different user types

## Environmental Impact

### Sustainability Goals
- **Water Conservation**: Reduce overall agricultural water consumption
- **Efficiency Improvement**: Promote modern irrigation techniques
- **Data-Driven Decisions**: Use analytics to optimize water usage
- **Community Education**: Raise awareness about water stewardship

### Monitoring Metrics
- **Total Water Saved**: Cumulative conservation achievements
- **Efficiency Trends**: Improvement in usage patterns over time
- **Violation Rates**: Compliance levels across the community
- **Emergency Response**: Effectiveness during water shortage events

## Roadmap

### Phase 1 (Current)
- ✅ Core water rights management
- ✅ Basic usage tracking and compliance
- ✅ Transfer and allocation system

### Phase 2 (Planned)
- 🔄 IoT sensor integration for automated tracking
- 🔄 Mobile app for farmers and community members
- 🔄 Advanced analytics and predictive modeling

### Phase 3 (Future)
- 📋 Multi-region water sharing networks
- 📋 Climate data integration for dynamic allocation
- 📋 Integration with agricultural insurance systems

## Contributing

We welcome contributions from water management experts, farmers, and developers! Please see our contributing guidelines for more information.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue in this repository  
- Join our community Discord
- Contact the Irrigato team: support@irrigato.org

---

*Equitable water for sustainable agriculture.* 💧🌱