# 🛡️ Anti-Counterfeit Product NFTs

A Stacks blockchain smart contract for creating tamper-proof product authenticity certificates using NFTs.

## 🎯 Overview

This smart contract enables manufacturers to mint NFTs representing authentic products, creating an immutable record of product authenticity that consumers can verify. Each product NFT contains metadata about the manufacturer, product details, and verification status.

## ✨ Features

- 🏭 **Manufacturer Authorization**: Only authorized manufacturers can mint product NFTs
- 🔒 **Product Authentication**: Each product gets a unique NFT certificate of authenticity
- 📋 **Product Metadata**: Store product name, serial number, category, and description
- 🔍 **Verification System**: Anyone can verify product authenticity
- 📈 **Transfer Tracking**: Complete chain of custody for each product
- 🚨 **Emergency Controls**: Contract owner can halt verification for compromised products

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet)
- Node.js and npm

### Installation

```bash
clarinet new my-anti-counterfeit-project
cd my-anti-counterfeit-project
# Copy the contract file to contracts/ directory
clarinet check
```

### Testing

```bash
npm install
npm test
```

## 📖 Usage

### For Contract Owners

#### Authorize a Manufacturer
```clarity
(contract-call? .anti-counterfeit-product-nfts authorize-manufacturer 'SP1234... "Apple Inc")
```

#### Revoke Manufacturer Authorization
```clarity
(contract-call? .anti-counterfeit-product-nfts revoke-manufacturer 'SP1234...)
```

### For Manufacturers

#### Mint a Product NFT
```clarity
(contract-call? .anti-counterfeit-product-nfts mint-product 
    'SP5678...  ; recipient
    "iPhone 15 Pro"  ; product-name
    "ABC123XYZ"  ; serial-number
    "Electronics"  ; category
    "Latest smartphone with advanced features"  ; description
)
```

### For Users

#### Verify Product Authenticity
```clarity
(contract-call? .anti-counterfeit-product-nfts verify-product u1)
```

#### Check Product Metadata
```clarity
(contract-call? .anti-counterfeit-product-nfts get-product-metadata u1)
```

#### Transfer Product Ownership
```clarity
(contract-call? .anti-counterfeit-product-nfts transfer-product u1 'SP9999...)
```

## 🔧 Contract Functions

### Public Functions

| Function | Description |
|----------|-------------|
| `authorize-manufacturer` | 👤 Authorize a manufacturer to mint products |
| `revoke-manufacturer` | ❌ Revoke manufacturer authorization |
| `mint-product` | ✨ Create a new product NFT |
| `transfer-product` | 🔄 Transfer product ownership |
| `verify-product` | ✅ Verify product authenticity |
| `update-product-verification` | 🔧 Update verification status |
| `burn-product` | 🔥 Destroy a product NFT |
| `emergency-halt` | 🚨 Emergency disable verification |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-product-metadata` | 📊 Get product information |
| `get-product-history` | 📚 Get product transfer history |
| `get-product-owner` | 👥 Get current product owner |
| `is-manufacturer-authorized` | ✓ Check manufacturer authorization |
| `get-product-authenticity` | 🔍 Get detailed authenticity info |
| `get-total-supply` | 📈 Get total products minted |

## 🏗️ Architecture

The contract uses three main data structures:

1. **📦 Product Metadata**: Core product information and verification status
2. **📋 Product History**: Transfer tracking and timestamps  
3. **🏭 Manufacturer Info**: Authorized manufacturer details and statistics

## 🔐 Security Features

- ✅ Only authorized manufacturers can mint products
- ✅ Only product owners can transfer NFTs
- ✅ Contract owner controls manufacturer authorization
- ✅ Emergency halt functionality for compromised products
- ✅ Immutable product creation timestamps

## 🛠️ Development

### Run Tests
```bash
npm test
```

### Deploy Contract
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Check Contract
```bash
clarinet check
```

## 📄 License

MIT License

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

---

Built with ❤️ for product authenticity and consumer protection
