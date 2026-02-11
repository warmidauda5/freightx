
## 🚚 Overview

FreightX provides a transparent, decentralized platform for freight companies to:
- Register and manage their operations on-chain
- Track shipments and automatically calculate carbon emissions
- Purchase carbon offsets to neutralize their environmental footprint
- Maintain transparent carbon balance records

## 🌍 Key Features

### Company Management
- **Company Registration**: Freight companies can register on the platform with their name and details
- **Profile Management**: Track total emissions, offsets purchased, and registration status
- **Carbon Balance Tracking**: Real-time monitoring of net carbon impact

### Shipment Tracking
- **Multi-Transport Support**: Track emissions across truck, ship, rail, and air transport
- **Automatic Emission Calculation**: Built-in emission factors for different transport types
- **Route Management**: Track origin, destination, distance, and cargo weight
- **Completion Workflow**: Two-stage process for creating and completing shipments

### Carbon Offset Purchasing
- **Shipment-Specific Offsets**: Purchase offsets for individual completed shipments
- **General Offsets**: Buy carbon credits for overall footprint reduction
- **Transparent Pricing**: Fixed carbon credit pricing at 1 STX per kg CO2
- **Purchase History**: Complete audit trail of all offset purchases

### System Analytics
- **Platform Statistics**: Total companies, shipments, and offsets sold
- **Emission Factors**: Transparent emission calculation factors
- **Cost Calculator**: Preview offset costs before purchasing

## 📋 Smart Contract Functions

### Company Functions
```clarity
(register-company (name (string-ascii 50)))
(get-company-info (company principal))
(get-carbon-balance (company principal))
```

### Shipment Functions
```clarity
(create-shipment (origin) (destination) (distance) (transport-type) (cargo-weight))
(complete-shipment (shipment-id))
(get-shipment (shipment-id))
```

### Offset Functions
```clarity
(purchase-shipment-offset (shipment-id))
(purchase-general-offset (offset-amount))
(get-offset (offset-id))
```

### Query Functions
```clarity
(get-system-stats)
(calculate-offset-cost (offset-amount))
(get-emission-factors)
```

## 🏭 Emission Factors

FreightX uses industry-standard emission factors (kg CO2 per km):
- **Truck**: 0.25 kg CO2/km
- **Ship**: 0.15 kg CO2/km  
- **Rail**: 0.10 kg CO2/km
- **Air**: 0.50 kg CO2/km

Emissions are calculated based on transport type, distance, and cargo weight (with weight multipliers for heavy loads).

## 💰 Carbon Credit Pricing

- **Fixed Rate**: 1 STX per kg CO2
- **Transparent**: All pricing is on-chain and publicly verifiable
- **Immediate**: Offsets are applied instantly upon purchase

## 🔧 Usage Workflow

1. **Company Registration**: Register your freight company with `register-company`
2. **Create Shipment**: Log new shipment with origin, destination, distance, transport type, and weight
3. **Complete Shipment**: Mark shipment as completed to calculate emissions automatically
4. **Purchase Offsets**: Buy carbon credits either for specific shipments or general use
5. **Track Balance**: Monitor your carbon footprint and offset progress

## 📊 Transport Types

- `1` - Truck Transport
- `2` - Ship Transport  
- `3` - Rail Transport
- `4` - Air Transport

## 🔒 Security Features

- **Authorization**: Only registered companies can create shipments
- **Ownership**: Only shipment owners can complete their shipments and purchase offsets
- **Admin Controls**: System administrator can toggle system status and update limits
- **Input Validation**: Comprehensive validation of all user inputs

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX for transactions

### Installation
```bash
git clone <repository>
cd freightx
clarinet check
npm install
npm test
```

### Deployment
```bash
clarinet deploy --mainnet
```

## 📖 Error Codes

- `401` - Unauthorized access
- `400` - Invalid amount or parameters
- `402` - Insufficient balance
- `403` - Invalid emission factor/transport type
- `404` - Resource not found
- `405` - Shipment already completed
- `406` - Shipment not completed
- `407` - Invalid offset amount
- `409` - Resource already exists

## 🌱 Environmental Impact

FreightX enables freight companies to take responsibility for their environmental impact by:
- Providing transparent emission tracking
- Facilitating easy carbon offset purchases
- Creating accountability through blockchain transparency
- Supporting global carbon reduction goals

## 🤝 Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any improvements.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Carbon Offset Standards](https://www.goldstandard.org/)

---

**FreightX** - *Making freight transportation carbon neutral, one shipment at a time* 🌍