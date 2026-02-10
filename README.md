
TuneChain is a decentralized music licensing platform built on the Stacks blockchain using Clarity smart contracts. It enables musicians, producers, and rights holders to manage music licensing and royalty distribution without intermediaries.

## Features

### Core Functionality
- **Music Registration**: Artists can register their tracks with metadata and ownership information
- **License Management**: Different license types (streaming, commercial, sync) with customizable terms
- **Royalty Distribution**: Automated royalty payments to rights holders based on usage
- **Usage Tracking**: Record and track music usage across different platforms
- **Rights Transfer**: Transfer ownership and licensing rights between parties

### Smart Contract Architecture
- **music-licensing.clar**: Main contract handling music registration, licensing, and royalties
- Decentralized ownership verification
- Transparent royalty calculations
- Immutable licensing agreements

## How It Works

1. **Track Registration**: Artists register their music tracks with metadata, pricing, and licensing terms
2. **License Purchase**: Users can purchase different types of licenses for registered tracks
3. **Usage Reporting**: Platforms report music usage which triggers royalty calculations
4. **Royalty Distribution**: Smart contract automatically distributes payments to rights holders
5. **Rights Management**: Track ownership and licensing rights can be transferred or updated

## License Types

- **STREAMING**: For music streaming platforms
- **COMMERCIAL**: For commercial use in advertisements, videos, etc.
- **SYNC**: For synchronization in films, TV shows, games
- **EXCLUSIVE**: Exclusive licensing rights for specific use cases

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testnet/mainnet deployment

### Installation
```bash
git clone [repository-url]
cd TuneChain
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## Contract Functions

### Public Functions
- `register-track`: Register a new music track
- `purchase-license`: Purchase a license for a track
- `report-usage`: Report music usage for royalty calculation
- `claim-royalties`: Claim accumulated royalties
- `transfer-rights`: Transfer ownership rights

### Read-Only Functions
- `get-track-info`: Retrieve track information
- `get-license-info`: Get license details
- `get-royalty-balance`: Check royalty balance
- `get-usage-stats`: View usage statistics

## Data Structures

### Track Information
- Track ID, title, artist
- IPFS hash for audio file
- Licensing terms and pricing
- Rights holder information

### License Details
- License type and duration
- Usage permissions
- Pricing structure
- Expiration terms

### Usage Records
- Platform information
- Play count and duration
- Timestamp tracking
- Revenue calculations

## Security Features

- Owner-only functions for track management
- License validation before usage
- Automated royalty calculations
- Immutable licensing agreements
- Transparent payment distribution

## Future Enhancements

- Cross-platform usage aggregation
- Advanced royalty splitting
- NFT integration for exclusive tracks
- Collaboration agreements
- International licensing support

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests with `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions, please open an issue on GitHub or contact the development team.

---

Built with ❤️ on Stacks blockchain using Clarity smart contracts.