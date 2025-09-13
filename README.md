# 🎯 NFT-Based Resume Endorsements

💼 A Web3 LinkedIn-style CV system where professionals can endorse each other's skills and receive NFT certificates as proof of endorsement.

## 📋 Overview

This smart contract enables users to:
- 👤 Create professional profiles with name, title, and bio
- 🛠️ Add skills to their profiles  
- 🏆 Endorse other users' skills and receive NFT certificates
- 📊 View endorsement history and statistics
- 🔍 Search and discover professional profiles

## 🚀 Features

### Core Functionality
- **Profile Management**: Create and update professional profiles
- **Skill Management**: Add skills to your profile
- **NFT Endorsements**: Endorse skills and mint NFT certificates
- **Anti-Spam**: Prevent self-endorsements and duplicate endorsements
- **Endorsement Tracking**: View all endorsements given and received

### Smart Contract Features
- ✅ NFT-compliant endorsement certificates
- 🔒 Secure ownership verification
- 📈 Endorsement count tracking
- 💾 Persistent data storage
- 🚫 Duplicate prevention

## 🔧 Usage Instructions

### 1. Creating a Profile
```clarity
(contract-call? .nft-based-resume-endorsements create-profile 
  "John Doe" 
  "Senior Software Engineer" 
  "Experienced developer with 5+ years in blockchain technology")
```

### 2. Adding Skills
```clarity
(contract-call? .nft-based-resume-endorsements add-skill "Smart Contracts")
(contract-call? .nft-based-resume-endorsements add-skill "JavaScript")
(contract-call? .nft-based-resume-endorsements add-skill "React")
```

### 3. Endorsing Someone's Skill
```clarity
(contract-call? .nft-based-resume-endorsements endorse-skill 
  u1 
  "Smart Contracts" 
  "John is an excellent smart contract developer!")
```

### 4. Viewing Profiles
```clarity
;; Get profile by ID
(contract-call? .nft-based-resume-endorsements get-profile u1)

;; Get profile by owner
(contract-call? .nft-based-resume-endorsements get-profile-by-owner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 5. Checking Skills and Endorsements
```clarity
;; Get skill info
(contract-call? .nft-based-resume-endorsements get-skill u1 "Smart Contracts")

;; Get endorsement details
(contract-call? .nft-based-resume-endorsements get-endorsement u1)

;; Get user's endorsements
(contract-call? .nft-based-resume-endorsements get-user-endorsements 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🏗️ Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testing

### Installation
```bash
# Clone the repository
git clone <repository-url>
cd nft-based-resume-endorsements

# Install dependencies
npm install

# Run tests
clarinet test
```

## 🎮 Testing

The contract includes comprehensive error handling:
- `ERR_OWNER_ONLY` (u100): Only contract owner can perform action
- `ERR_NOT_FOUND` (u101): Resource not found
- `ERR_UNAUTHORIZED` (u102): Unauthorized access
- `ERR_ALREADY_EXISTS` (u103): Resource already exists
- `ERR_INVALID_ENDORSER` (u104): Invalid endorser
- `ERR_SELF_ENDORSEMENT` (u105): Cannot endorse yourself

## 📊 Data Structure

### Profile
```clarity
{
  owner: principal,
  name: (string-ascii 50),
  title: (string-ascii 100),
  bio: (string-ascii 500),
  created-at: uint,
  active: bool
}
```

### Skill
```clarity
{
  endorsement-count: uint,
  added-at: uint
}
```

### Endorsement
```clarity
{
  profile-id: uint,
  skill: (string-ascii 30),
  endorser: principal,
  message: (string-ascii 200),
  created-at: uint,
  nft-id: uint
}
```

## 🔒 Security Features

- 🚫 **Self-Endorsement Prevention**: Users cannot endorse their own skills
- 🔄 **Duplicate Prevention**: Each endorser can only endorse a skill once per profile
- 👤 **Owner Verification**: Only profile owners can modify their profiles
- 🎫 **NFT Ownership**: Endorsement NFTs are owned by the endorser

## 🌟 Benefits

- **🏆 Credibility**: NFT certificates provide immutable proof of endorsements
- **🔗 Networking**: Connect with professionals in your field
- **📈 Career Growth**: Build a verifiable professional reputation
- **💰 Value**: Collect valuable NFT endorsements
- **🌐 Decentralized**: No central authority controls your professional data

## 📈 Future Enhancements

- 🎨 Custom NFT artwork for endorsements
- 📱 Mobile app integration
- 🔍 Advanced search and filtering
- 📊 Analytics dashboard
- 🏅 Achievement badges
- 💬 Messaging system between professionals

## 📄 License

This project is open source and available under the MIT License.

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

---

**Made with ❤️ for the Web3 professional community**
