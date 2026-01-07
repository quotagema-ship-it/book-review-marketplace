A decentralized platform where writers publish their books and reviewers earn verified reputation tokens by providing quality feedback. The system incentivizes honest reviews through a token-based economy while building verifiable reputation for both authors and critics.

## Overview

This smart contract creates a transparent marketplace connecting authors with professional reviewers. Authors stake tokens when listing books, reviewers earn reputation points for completing reviews, and the community benefits from authenticated, quality literary criticism.

## Core Features

### Book Management
- Authors register books with metadata (title, genre, description)
- Book listings require token deposits to prevent spam
- Each book maintains review statistics and overall ratings
- Authors can update book status and metadata

### Review System
- Reviewers submit detailed critiques with star ratings (1-5)
- Each review generates reputation tokens for the reviewer
- Reviews are immutable once submitted for authenticity
- Multiple reviews per book create comprehensive feedback

### Reputation Tracking
- Automatic reputation point accrual for review activity
- Separate reputation scores for authors and reviewers
- Reputation influences marketplace standing
- Transparent history of all contributions

### Token Economics
- Book listing fees create economic barrier against abuse
- Reviewer rewards incentivize participation
- Token staking ensures author commitment
- Withdrawal system for earned tokens

## Technical Architecture

The contract uses:
- Maps for book storage and user reputation tracking
- Variables for global state management
- Error handling with descriptive codes
- STX token integration for payments

## Usage Flow

1. **Author Registration**: Writers create profiles with initial reputation
2. **Book Listing**: Authors submit books with metadata and stake tokens
3. **Review Submission**: Critics evaluate books and receive reputation points
4. **Token Distribution**: Reviewers withdraw earned tokens based on activity
5. **Reputation Growth**: Both parties build verifiable track records

## Data Structures

- **Books**: ID, author, title, genre, description, price, review count, rating
- **Reviews**: Book ID, reviewer, content, rating, timestamp
- **Reputation**: User address, total points, review count, books published
- **Balances**: Token holdings for each participant

## Security Features

- Owner-only administrative functions
- Validation checks on all inputs
- Prevention of duplicate reviews per user per book
- Immutable review records
- Safe token handling

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Deploy to devnet
clarinet integrate
```

## Smart Contract Functions

### Public Functions
- `register-user`: Create user profile
- `list-book`: Publish a new book
- `submit-review`: Write book critique
- `withdraw-tokens`: Claim earned tokens
- `update-book-status`: Modify book availability

### Read-Only Functions
- `get-book`: Retrieve book details
- `get-review`: Fetch specific review
- `get-reputation`: Check user reputation
- `get-user-balance`: View token balance
- `get-average-rating`: Calculate book rating

## Development

Built with Clarinet for Stacks blockchain development. Uses Clarity language for smart contract logic with emphasis on security and simplicity.

## License

MIT License - Open source for community improvement
