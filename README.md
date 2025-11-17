
A blockchain-based system for tracking donated goods and equipment throughout the humanitarian supply chain. This solution provides full transparency and accountability for donations from source to final beneficiary.

## Overview

The NGO Logistics Network creates an immutable record of every donation item as it moves through various checkpoints in the logistics chain. Organizations can register as verified participants, donors can track their contributions in real-time, and beneficiaries receive verifiable proof of delivery.

## Core Features

### Donation Management
- Register individual items with unique identifiers
- Record detailed information including type, quantity, value, and destination
- Track current status and location at every stage
- Maintain complete movement history on-chain

### Organization Registry
- Verify and register NGOs, logistics partners, and distribution centers
- Assign specific roles and permissions
- Track organization reputation and delivery metrics
- Enable multi-party coordination

### Checkpoint System
- Record geographical waypoints as items move through the supply chain
- Timestamp each transition automatically
- Capture handler information at every stage
- Support for customs, warehouses, and distribution points

### Verification & Audit
- Real-time status queries for any donation item
- Complete movement history accessible to authorized parties
- Delivery confirmation with beneficiary acknowledgment
- Generate accountability reports for stakeholders

## Smart Contract Functions

### Administrative
- `initialize-network`: Set up the logistics network parameters
- `register-organization`: Add verified participants to the network
- `update-organization-status`: Modify organization permissions
- `set-checkpoint-validator`: Authorize checkpoint recording entities

### Donation Operations
- `create-donation`: Register new items entering the logistics network
- `record-checkpoint`: Log movement through waypoints
- `mark-delivered`: Confirm final delivery to beneficiary
- `flag-issue`: Report problems or delays
- `resolve-issue`: Clear reported problems

### Query Functions
- `get-donation-details`: Retrieve full information about an item
- `get-movement-history`: Access complete checkpoint trail
- `get-organization-info`: View participant details
- `count-checkpoints`: Calculate waypoints traversed
- `verify-delivery`: Confirm successful delivery status

## Data Structures

**Donation Record**
- Unique identifier
- Item description and category
- Donor information
- Intended beneficiary
- Current location and status
- Total value
- Creation timestamp

**Checkpoint Entry**
- Location coordinates or identifier
- Timestamp of arrival
- Handler organization
- Notes and observations
- Environmental conditions if relevant

**Organization Profile**
- Organization name and type
- Registration timestamp
- Active/inactive status
- Number of donations handled
- Verification level

## Use Cases

### International Disaster Relief
Track emergency supplies from collection centers through international shipping, customs clearance, local distribution hubs, and final delivery to affected communities.

### Medical Equipment Distribution
Monitor sensitive medical equipment and pharmaceuticals through temperature-controlled logistics chains with full compliance documentation.

### Educational Material Shipments
Follow donated books, computers, and school supplies from donors through ports, regional warehouses, and to individual schools.

### Food Aid Programs
Record perishable food donations with time-sensitive tracking through the cold chain to feeding centers and vulnerable populations.

## Technical Details

**Blockchain**: Stacks (Clarity smart contracts)  
**Development Framework**: Clarinet  
**Data Storage**: On-chain for maximum transparency  
**Access Control**: Role-based permissions

## Getting Started

```bash
# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run test suite
npm test

# Deploy to testnet
clarinet deploy --testnet
```

## Security Considerations

- Only authorized organizations can record checkpoints
- Donation records are immutable once created
- Administrative functions restricted to contract owner
- All state changes are permanently logged

## Future Enhancements

- Integration with IoT sensors for automated checkpoint recording
- Multi-signature approval for high-value items
- Carbon footprint calculation based on movement data
- Automated alert system for delays or route deviations
- Mobile app for field workers to record checkpoints

## License

MIT
