Identity Vault
Decentralized KYC verification with privacy-preserving credential management.

What It Does
Identity Vault enables trusted verifiers to issue and manage digital identity credentials on-chain while preserving user privacy through hash-based credential storage. Users get verified at different levels, and verifiers stake funds to maintain trust.

Key Features

Multi-Level Verification: 5 verification tiers (1-5)
Verifier Network: Approved verifiers with staking requirements
Privacy-Preserving: Store credential hashes, not raw data
Expiration System: Verifications valid for ~1 year (52,560 blocks)
Revocation: Admin, verifier, or self-revocation
Reputation Tracking: Verifier scores based on activity
Attribute System: Granular credential attributes

How It Works

For Verifiers:
Register with specialization
Get approved by admin
Stake minimum 50 STX
Verify user identities
Earn reputation points

For Users:
Submit documents to approved verifier (off-chain)
Verifier issues on-chain verification
Receive verification level (1-5)
Credentials valid for ~1 year
Renew or revoke as needed

Core Functions

Verifier Management:
register-verifier - Apply to become verifier
approve-verifier - Admin approves verifier (owner only)
stake-as-verifier - Deposit stake to verify identities

Identity Verification:
verify-identity - Issue verification with level and credential hash
add-credential-attribute - Add specific verified attributes
renew-verification - Extend verification validity

Revocation:
revoke-verification - Verifier/admin revokes identity
self-revoke - User revokes own credentials
slash-verifier - Penalize malicious verifiers

Queries:
is-verified - Check if user has valid verification
get-verification-level - Get user's KYC level

Verification Levels

Level 1: Basic
Email verification
Phone number
Use: Newsletter signup, basic access

Level 2: Standard
Government ID (hash stored)
Proof of address
Use: Account creation, low-value transactions

Level 3: Enhanced
ID + Selfie verification
Background check
Use: Financial services, medium transactions

Level 4: Premium
Full document verification
Video verification
Use: High-value transactions, investments

Level 5: Institutional
Company verification
Director verification
Compliance checks
Use: Business accounts, large transactions

Privacy Model

What's Stored On-Chain:
✅ Credential hash (SHA-256)
✅ Verification level
✅ Verifier identity
✅ Expiration date

What's NOT Stored:
❌ Raw personal data
❌ ID numbers
❌ Photos
❌ Addresses

Off-Chain Storage:
Verifiers maintain encrypted documents
Users control access via credentials
Hashes enable verification without exposure

Verifier Economics

Requirements:
Minimum stake: 50 STX
Approval by admin
Specialization declaration

Rewards:
+10 reputation per verification
Build client base
Earn verification fees (external)

Penalties:
Stake slashing for fraud
-20 reputation penalty
Potential removal

Credential Attributes

Verifiers can add granular attributes:
clarityadd-credential-attribute(
  subject: Alice,
  attribute: "age-over-18",
  value-hash: hash("true")
)

add-credential-attribute(
  subject: Bob,
  attribute: "country",
  value-hash: hash("USA")
)
```

**Common Attributes:**
- age-over-18
- country
- accredited-investor
- credit-score-range
- employment-status
- address-verified

## Use Cases

**DeFi Platforms:**
- Compliant token sales
- Regulated lending
- Accredited investor verification

**Exchanges:**
- Tiered withdrawal limits
- Trading privileges
- Fiat on/off ramps

**DAOs:**
- Verified voting
- Governance participation
- Sybil resistance

**Marketplaces:**
- Trusted seller badges
- Buyer protection
- Dispute resolution

**Gaming:**
- Age verification
- Regional compliance
- Anti-bot measures

## Verification Flow

1. **User Submits** (off-chain)
   - Documents to verifier
   - Required level specified

2. **Verifier Reviews** (off-chain)
   - Validates documents
   - Checks authenticity
   - Determines level

3. **On-Chain Verification**
   - Verifier calls `verify-identity`
   - Stores credential hash
   - Sets expiration date
   - Records verification level

4. **Usage**
   - DApps check `is-verified`
   - Access granted based on level
   - Valid until expiration

5. **Renewal**
   - User or verifier renews
   - Extended validity period
   - Updated timestamp

## Revocation Scenarios

**Admin Revocation:**
- Fraudulent verifier detected
- Legal requirement
- System abuse

**Verifier Revocation:**
- Document fraud discovered
- User requested removal
- Verification error

**Self-Revocation:**
- Privacy concerns
- Switching verifiers
- Identity compromise

## Data Tracked

**Per Identity:**
- Verification level (1-5)
- Verification & expiry timestamps
- Verifier principal
- Active status
- Credential hash

**Per Verifier:**
- Approval status
- Verification count
- Stake amount
- Reputation score (0-1000)
- Specialization
- Client list (up to 500)

**Per Verification Record:**
- Subject and verifier
- Level and timestamp
- Document hash
- Optional notes

## Security Features

- Minimum stake requirement
- Admin approval for verifiers
- Expiration enforcement
- Multi-party revocation
- Reputation system
- Slashing mechanism
- Privacy-preserving hashes

## Example Workflow

**Alice wants Level 3 KYC:**
```
1. Alice contacts Verifier Bob
2. Alice sends ID + selfie (encrypted, off-chain)
3. Bob validates documents
4. Bob calls: verify-identity(
     subject: Alice,
     level: 3,
     credential-hash: hash(documents),
     document-hash: hash(metadata),
     notes: "Verified via video call"
   )
5. Alice now has Level 3 verification
6. DApps can check: is-verified(Alice) → true
7. DApps can check: get-verification-level(Alice) → 3
8. Valid for ~1 year (52,560 blocks)
Benefits
For Users:

Privacy preservation
Portable identity
Multiple use cases
Self-sovereign control

For Verifiers:

Revenue opportunity
Reputation building
Specialization niches
Stake-based trust

For DApps:

Compliance capability
Fraud reduction
Tiered access
Regulatory alignment

For Regulators:

Audit trail
Verifier accountability
Revocation capability
Transparent process