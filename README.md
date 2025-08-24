# 🌾 KrishiKavach - Decentralized Agricultural Insurance Platform

KrishiKavach is a comprehensive blockchain-based agricultural insurance platform built on Aptos, providing farmers with transparent, efficient, and instant insurance solutions.

## 🌟 Features

### Smart Contract Features
- **Farmer Registration**: Complete farmer profile management with verification system
- **Policy Templates**: Pre-configured insurance policies for different agricultural needs
- **Dynamic Policy Purchase**: Flexible premium and coverage calculations
- **Claims Management**: Automated claim processing with instant payouts
- **Reputation System**: Farmer reputation scoring for better rates
- **Admin Controls**: Platform management and policy template creation

### Frontend Features
- **Wallet Integration**: Seamless Petra wallet connection
- **Interactive Dashboard**: Real-time analytics and portfolio tracking
- **Marketplace**: Browse and purchase insurance policies
- **Claims Portal**: Easy claim submission and tracking
- **Responsive Design**: Mobile-friendly interface with animations

## 🏗️ Architecture

```
KrishiKavach/
├── krishi-kavach-backend/     # Move smart contracts
│   ├── sources/
│   │   └── project.move       # Main KrishiKavach contract
│   ├── scripts/
│   │   └── deploy.js         # Deployment automation
│   ├── Move.toml             # Move package configuration
│   └── package.json          # Node.js dependencies
│
└── krishi-kavach-frontend/    # React frontend application
    ├── src/
    │   ├── components/       # Reusable UI components
    │   ├── pages/           # Main application pages
    │   ├── services/        # Blockchain integration
    │   └── context/         # React context providers
    └── package.json         # Frontend dependencies
```

## 📋 Prerequisites

- **Node.js** 18+ and npm
- **Aptos CLI** - [Installation Guide](https://aptos.dev/tools/aptos-cli/install-cli)
- **Git** for version control
- **Petra Wallet** browser extension

## 🚀 Quick Start

### 1. Clone and Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd krishi-kavach

# Install backend dependencies
cd krishi-kavach-backend
npm install

# Install frontend dependencies
cd ../krishi-kavach-frontend
npm install
```

### 2. Generate Admin Keys

```bash
cd krishi-kavach-backend

# Generate admin keypair
aptos key generate --output-file admin-key.json

# Copy the private key for deployment
cat admin-key.json
```

### 3. Configure Environment

```bash
# Create environment file
cp .env.example .env

# Edit .env and add your admin private key
# ADMIN_PRIVATE_KEY=your_private_key_here
```

### 4. Deploy Smart Contract

```bash
# Fund admin account (testnet only)
aptos account fund-with-faucet --account <admin-address> --amount 1000000000

# Deploy to testnet
npm run deploy:testnet

# Or deploy to mainnet
npm run deploy:mainnet
```

### 5. Start Frontend

```bash
cd ../krishi-kavach-frontend

# Start development server
npm start
```

Visit `http://localhost:3000` to access the application.

## 🔧 Smart Contract Functions

### Core Functions

#### Farmer Registration
```move
public entry fun register_farmer(
    farmer: &signer,
    name: String,
    location: String,
    farm_size_acres: u64,
    crop_types: vector<String>
)
```

#### Policy Purchase
```move
public entry fun purchase_policy(
    farmer: &signer,
    policy_template_id: u64,
    premium_amount: u64,
    metadata: String
)
```

#### Claim Submission
```move
public entry fun submit_claim(
    farmer: &signer,
    policy_id: u64,
    claim_amount: u64,
    description: String,
    evidence_hash: String
)
```

### View Functions

```move
#[view] public fun get_platform_stats(): (u64, u64, u64, u64)
#[view] public fun get_farmer_profile(farmer_addr: address): (String, String, u64, u64, u64, bool)
#[view] public fun get_policy_templates(): vector<PolicyTemplate>
#[view] public fun get_user_active_policies(farmer_addr: address): vector<u64>
```

## 🔗 Frontend Integration

### Wallet Connection
```javascript
import { useWallet } from '@aptos-labs/wallet-adapter-react';

function MyComponent() {
  const { connected, account, signAndSubmitTransaction } = useWallet();
  
  // Use wallet for transactions
}
```

### Contract Interaction
```javascript
import aptosService from './services/aptosService';

// Register farmer
await aptosService.registerFarmer(wallet, {
  name: "John Farmer",
  location: "Punjab, India",
  farmSizeAcres: 100,
  cropTypes: ["Wheat", "Rice"]
});

// Purchase policy
await aptosService.buyPolicy(wallet, templateId, premiumAmount);

// Submit claim
await aptosService.submitClaim(wallet, {
  policyId: 1,
  claimAmount: 50000,
  description: "Crop damage due to flood",
  evidence: "ipfs://..."
});
```

## 📊 Policy Types

| Type | ID | Description | Features |
|------|----|-----------  |----------|
| Crop | 1 | Crop insurance | Weather protection, Pest coverage, Yield guarantee |
| Livestock | 2 | Livestock protection | Disease coverage, Vet support, Death benefits |
| Equipment | 3 | Farm equipment | Theft protection, Damage coverage, Maintenance |
| Weather | 4 | Weather-based | Flood protection, Drought coverage, Storm damage |

## 🎯 Usage Examples

### 1. Register as a Farmer

```javascript
// Frontend registration
const registerFarmer = async () => {
  try {
    await aptosService.registerFarmer(wallet, {
      name: "Rajesh Kumar",
      location: "Haryana, India",
      farmSizeAcres: 50,
      cropTypes: ["Wheat", "Mustard", "Sugarcane"]
    });
    console.log("Farmer registered successfully!");
  } catch (error) {
    console.error("Registration failed:", error);
  }
};
```

### 2. Purchase Insurance Policy

```javascript
// Purchase crop insurance
const buyInsurance = async () => {
  try {
    const result = await aptosService.buyPolicy(
      wallet, 
      1, // Crop insurance template
      0.01 // 0.01 APT premium
    );
    console.log("Policy purchased:", result.transactionHash);
  } catch (error) {
    console.error("Purchase failed:", error);
  }
};
```

### 3. Submit Insurance Claim

```javascript
// Submit claim for crop damage
const submitClaim = async () => {
  try {
    const claim = await aptosService.submitClaim(wallet, {
      policyId: 1,
      claimAmount: 0.005, // 0.005 APT
      description: "Crops damaged due to unseasonal rainfall",
      evidence: "Weather report and damage assessment photos"
    });
    console.log("Claim submitted:", claim.transactionHash);
  } catch (error) {
    console.error("Claim submission failed:", error);
  }
};
```

## 🔐 Security Features

- **Access Control**: Role-based permissions (farmer, admin)
- **Input Validation**: Comprehensive parameter validation
- **Timestamp Verification**: Policy expiration checks
- **Amount Limits**: Coverage and premium constraints
- **Status Tracking**: Policy and claim state management

## 🧪 Testing

### Smart Contract Tests
```bash
cd krishi-kavach-backend

# Run Move tests
aptos move test

# Compile contract
aptos move compile
```

### Frontend Tests
```bash
cd krishi-kavach-frontend

# Run unit tests
npm test

# Run integration tests
npm run test:integration
```

## 📈 Monitoring & Analytics

### Platform Metrics
- Total policies issued
- Total claims processed
- Premium volume
- Claim payout amounts
- User engagement statistics

### User Analytics
- Active policy count
- Total coverage amount
- Claim success rate
- Reputation score
- Premium payment history

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📞 Support

For technical support and questions:
- 📧 Email: support@krishikavach.com
- 💬 Discord: [Join our community](https://discord.gg/krishikavach)
- 📚 Documentation: [Full docs](https://docs.krishikavach.com)

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Aptos Team** for the blockchain infrastructure
- **Agricultural Experts** for domain knowledge
- **Open Source Community** for tools and libraries
- **Farmers** who inspired this solution

---

**Built with ❤️ for the farming community**
