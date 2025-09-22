# Gateway Pro - Decentralized API Marketplace

A decentralized API marketplace with quality metrics and reputation system built on the Stacks blockchain using Clarity smart contracts.

## Overview

Gateway Pro enables API providers to monetize their services while providing consumers with a transparent, reputation-based marketplace for discovering and using high-quality APIs. The platform features an on-chain reputation system that tracks quality metrics, user ratings, and provider reliability.

## Key Features

### 🔗 **API Management**
- Register APIs with comprehensive metadata
- Set custom pricing per API call
- Toggle API availability
- Track usage statistics

### 💰 **Payment System**
- Pay-per-use model with STX tokens
- Automatic revenue distribution
- Configurable platform fees (default 2.5%)
- Transparent fee structure

### ⭐ **Reputation System**
- Multi-factor reputation scoring
- User ratings (1-5 stars) with comments
- Quality metrics tracking (uptime, response time)
- Provider reliability scores

### 📊 **Quality Metrics**
- Uptime monitoring (0-100%)
- Average response time tracking
- Usage analytics
- Revenue reporting

## Smart Contract Functions

### Public Functions

#### API Management
- `register-api(name, description, endpoint, price-per-call, category)` - Register a new API
- `toggle-api-status(api-id)` - Enable/disable an API
- `update-quality-metrics(api-id, uptime-score, avg-response-time)` - Update quality metrics

#### Transactions
- `purchase-api-call(api-id)` - Purchase access to an API call
- `rate-api(api-id, rating, comment)` - Rate an API after usage

#### Administration
- `set-platform-fee-rate(new-rate)` - Update platform fee (owner only)

### Read-Only Functions

- `get-api(api-id)` - Retrieve API information
- `get-api-stats(api-id)` - Get API usage and quality statistics
- `get-provider-reputation(provider)` - View provider reputation data
- `get-api-rating(api-id, rater)` - Get specific user rating
- `get-user-usage(api-id, user)` - View user's usage history
- `get-platform-fee-rate()` - Current platform fee rate

## Data Structures

### APIs
```clarity
{
  provider: principal,
  name: (string-ascii 64),
  description: (string-ascii 256),
  endpoint: (string-ascii 128),
  price-per-call: uint,
  category: (string-ascii 32),
  is-active: bool,
  created-at: uint
}
```

### API Statistics
```clarity
{
  total-calls: uint,
  total-revenue: uint,
  rating-sum: uint,
  rating-count: uint,
  uptime-score: uint,
  response-time-avg: uint
}
```

### Provider Reputation
```clarity
{
  total-apis: uint,
  total-calls: uint,
  total-revenue: uint,
  reputation-score: uint,
  reliability-score: uint,
  quality-score: uint,
  joined-at: uint
}
```

## Reputation Scoring Algorithm

The reputation score is calculated using a weighted formula:

```
Reputation Score = (Average Rating × 40%) + (Usage Volume × 30%) + (Uptime × 30%)
```

Where:
- **Average Rating**: User ratings (1-5 stars) converted to percentage
- **Usage Volume**: Total API calls (capped at 100 for weighting)
- **Uptime**: Provider-reported uptime percentage

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet) - Stacks development environment
- [Node.js](https://nodejs.org/) - For testing (optional)

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd gateway-pro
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
npm test
```

### Deployment

1. Deploy to testnet:
```bash
clarinet deploy --testnet
```

2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### For API Providers

1. **Register an API**:
```clarity
(contract-call? .gateway-pro register-api 
  "Weather API" 
  "Real-time weather data for any location" 
  "https://api.weather.com/v1" 
  u1000000 
  "weather")
```

2. **Update Quality Metrics**:
```clarity
(contract-call? .gateway-pro update-quality-metrics u1 u98 u250)
```

### For API Consumers

1. **Purchase API Call**:
```clarity
(contract-call? .gateway-pro purchase-api-call u1)
```

2. **Rate an API**:
```clarity
(contract-call? .gateway-pro rate-api u1 u5 "Excellent service, fast response times!")
```

### For Data Analysis

1. **Check API Statistics**:
```clarity
(contract-call? .gateway-pro get-api-stats u1)
```

2. **View Provider Reputation**:
```clarity
(contract-call? .gateway-pro get-provider-reputation 'SP1234...)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR-API-NOT-FOUND | Specified API does not exist |
| u102 | ERR-INSUFFICIENT-PAYMENT | Payment amount too low |
| u103 | ERR-INVALID-RATING | Rating must be 1-5 |
| u104 | ERR-ALREADY-RATED | User already rated this API |
| u105 | ERR-INVALID-PARAMS | Invalid function parameters |

## Security Considerations

- Only API providers can modify their APIs
- Users must purchase API calls before rating
- Platform fees are automatically deducted
- All transactions are recorded on-chain
- Reputation scores cannot be directly manipulated

## Fee Structure

- **Platform Fee**: 2.5% of each transaction (configurable by contract owner)
- **Payment Distribution**: Automatic split between platform and provider
- **Gas Fees**: Standard Stacks transaction fees apply

## Roadmap

- [ ] Multi-token payment support
- [ ] Advanced analytics dashboard
- [ ] API versioning system
- [ ] Subscription-based pricing models
- [ ] Decentralized governance
- [ ] Integration with external monitoring services

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Create an issue on GitHub
- Join our Discord community
- Check the documentation

## Acknowledgments

- Built on [Stacks Blockchain](https://stacks.co/)
- Powered by [Clarity](https://clarity-lang.org/)
- Inspired by decentralized marketplace principles
