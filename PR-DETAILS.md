## Language Learning Smart Contracts

### Overview
This PR introduces two Clarity smart contracts that form the foundation of a blockchain-based language learning tracking system.

### Changes

#### New Contracts

**duo-owl-avoidance-score.clar** (277 lines)
- Tracks learner engagement patterns and daily reminder completion
- Calculates avoidance scores based on streak maintenance
- Manages learner profiles with comprehensive engagement metrics
- Records achievement milestones with on-chain verification
- Provides global statistics and individual performance tracking

**flashcard-evaporation-rate.clar** (385 lines)
- Models vocabulary retention through flashcard reviews
- Calculates evaporation rates for learned words after 48-hour periods
- Differentiates between word types (verbs, nouns, adjectives, phrases)
- Tracks review history and recall success rates
- Measures retention scores and provides analytics for optimal review timing

### Key Features

#### Engagement Tracking
- Daily streak monitoring
- Reminder completion tracking
- Avoidance score calculation algorithm
- Achievement reward system
- Account activation/deactivation controls

#### Retention Analytics
- 48-hour retention measurement system
- Word type classification
- Success/failure rate tracking
- Evaporation rate calculations
- Historical review data

### Technical Details

**Data Structures:**
- Learner profiles with streak and score data
- Daily engagement records
- Achievement maps
- Flashcard metadata with review history
- Retention measurement records

**Functions:**
- 18 read-only functions for data queries
- 13 public functions for state mutations
- Score calculation algorithms
- Statistical aggregation helpers

### Testing
- Contracts validated with `clarinet check`
- No syntax errors
- Type safety verified
- All functions properly scoped

### Contract Stats
- **Total lines of Clarity code:** 662
- **duo-owl-avoidance-score:** 277 lines
- **flashcard-evaporation-rate:** 385 lines
- **Data maps:** 10 total across both contracts
- **Public functions:** 13
- **Read-only functions:** 18

### Configuration
- Updated `Clarinet.toml` with contract references
- Test scaffolding generated for both contracts
- Project structure follows Clarinet best practices

### Benefits
- Transparent, verifiable learning progress
- Immutable achievement records
- Decentralized education metrics
- Privacy-preserving engagement tracking
- Gamification through blockchain verification
