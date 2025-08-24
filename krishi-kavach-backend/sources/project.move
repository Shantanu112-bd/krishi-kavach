module MyModule::KrishiKavach {
    use aptos_framework::signer;
    use aptos_framework::coin;
    use aptos_framework::aptos_coin::AptosCoin;
    use aptos_framework::timestamp;
    use aptos_framework::event;
    use aptos_framework::table::{Self, Table};
    use aptos_framework::account;
    use std::vector;
    use std::string::{Self, String};
    use std::option::{Self, Option};

    // ========================= ERROR CODES =========================
    const E_NOT_INITIALIZED: u64 = 1;
    const E_ALREADY_INITIALIZED: u64 = 2;
    const E_POLICY_NOT_FOUND: u64 = 3;
    const E_POLICY_NOT_ACTIVE: u64 = 4;
    const E_CLAIM_AMOUNT_EXCEEDS_COVERAGE: u64 = 5;
    const E_INSUFFICIENT_PREMIUM: u64 = 6;
    const E_NOT_AUTHORIZED: u64 = 7;
    const E_POLICY_EXPIRED: u64 = 8;
    const E_CLAIM_ALREADY_EXISTS: u64 = 9;
    const E_INVALID_POLICY_TYPE: u64 = 10;
    const E_FARMER_NOT_REGISTERED: u64 = 11;
    const E_POLICY_TEMPLATE_NOT_FOUND: u64 = 12;

    // ========================= CONSTANTS =========================
    const POLICY_TYPE_CROP: u8 = 1;
    const POLICY_TYPE_LIVESTOCK: u8 = 2;
    const POLICY_TYPE_EQUIPMENT: u8 = 3;
    const POLICY_TYPE_WEATHER: u8 = 4;

    const CLAIM_STATUS_PENDING: u8 = 0;
    const CLAIM_STATUS_APPROVED: u8 = 1;
    const CLAIM_STATUS_REJECTED: u8 = 2;
    const CLAIM_STATUS_PAID: u8 = 3;

    const SECONDS_IN_DAY: u64 = 86400;

    // ========================= STRUCTS =========================
    
    /// Global platform state and configuration
    struct Platform has key {
        admin: address,
        total_policies: u64,
        total_claims: u64,
        total_premiums_collected: u64,
        total_claims_paid: u64,
        policy_templates: Table<u64, PolicyTemplate>,
        next_policy_template_id: u64,
        platform_fee_percentage: u64, // Fee in basis points (100 = 1%)
    }

    /// Policy template for different insurance types
    struct PolicyTemplate has store, copy, drop {
        id: u64,
        name: String,
        description: String,
        policy_type: u8,
        base_premium: u64,
        coverage_multiplier: u64, // Coverage = premium * multiplier
        duration_days: u64,
        min_premium: u64,
        max_coverage: u64,
        is_active: bool,
    }

    /// Farmer profile and registration
    struct FarmerProfile has key {
        farmer_address: address,
        name: String,
        location: String,
        farm_size_acres: u64,
        crop_types: vector<String>,
        registration_timestamp: u64,
        total_policies: u64,
        total_claims: u64,
        reputation_score: u64, // 0-1000
        is_verified: bool,
    }

    /// Individual insurance policy
    struct Policy has key, store {
        id: u64,
        farmer: address,
        policy_template_id: u64,
        premium_paid: u64,
        coverage_amount: u64,
        start_timestamp: u64,
        end_timestamp: u64,
        is_active: bool,
        policy_type: u8,
        metadata: String, // JSON string for additional data
    }

    /// Claim against an insurance policy
    struct Claim has key, store {
        id: u64,
        policy_id: u64,
        farmer: address,
        claim_amount: u64,
        claim_description: String,
        evidence_hash: String, // IPFS hash or other storage reference
        submission_timestamp: u64,
        status: u8,
        assessor: Option<address>,
        assessment_notes: String,
        payout_amount: u64,
        processed_timestamp: Option<u64>,
    }

    /// User's policy and claims tracking
    struct UserAccount has key {
        farmer: address,
        active_policies: vector<u64>,
        policy_history: vector<u64>,
        active_claims: vector<u64>,
        claim_history: vector<u64>,
        total_premiums_paid: u64,
        total_claims_received: u64,
    }

    /// Global policy and claims counters
    struct GlobalCounters has key {
        next_policy_id: u64,
        next_claim_id: u64,
        policies: Table<u64, Policy>,
        claims: Table<u64, Claim>,
    }

    // ========================= EVENTS =========================
    
    #[event]
    struct PolicyCreatedEvent has drop, store {
        policy_id: u64,
        farmer: address,
        premium: u64,
        coverage: u64,
        policy_type: u8,
        timestamp: u64,
    }

    #[event]
    struct ClaimSubmittedEvent has drop, store {
        claim_id: u64,
        policy_id: u64,
        farmer: address,
        claim_amount: u64,
        timestamp: u64,
    }

    #[event]
    struct ClaimProcessedEvent has drop, store {
        claim_id: u64,
        policy_id: u64,
        farmer: address,
        status: u8,
        payout_amount: u64,
        timestamp: u64,
    }

    #[event]
    struct FarmerRegisteredEvent has drop, store {
        farmer: address,
        name: String,
        timestamp: u64,
    }

    // ========================= INITIALIZATION =========================
    
    /// Initialize the platform (called once by admin)
    public entry fun initialize(admin: &signer) {
        let admin_addr = signer::address_of(admin);
        
        assert!(!exists<Platform>(admin_addr), E_ALREADY_INITIALIZED);
        
        // Create platform configuration
        let platform = Platform {
            admin: admin_addr,
            total_policies: 0,
            total_claims: 0,
            total_premiums_collected: 0,
            total_claims_paid: 0,
            policy_templates: table::new(),
            next_policy_template_id: 1,
            platform_fee_percentage: 100, // 1% default fee
        };
        move_to(admin, platform);
        
        // Create global counters
        let counters = GlobalCounters {
            next_policy_id: 1,
            next_claim_id: 1,
            policies: table::new(),
            claims: table::new(),
        };
        move_to(admin, counters);
        
        // Create default policy templates
        create_default_policy_templates(admin);
    }

    /// Create default policy templates for different insurance types
    fun create_default_policy_templates(admin: &signer) acquires Platform {
        let admin_addr = signer::address_of(admin);
        let platform = borrow_global_mut<Platform>(admin_addr);
        
        // Crop Insurance Template
        let crop_template = PolicyTemplate {
            id: 1,
            name: string::utf8(b"Crop Insurance"),
            description: string::utf8(b"Comprehensive crop protection against weather and pest damage"),
            policy_type: POLICY_TYPE_CROP,
            base_premium: 10000, // 0.0001 APT (in octas)
            coverage_multiplier: 20, // 20x premium
            duration_days: 180, // 6 months
            min_premium: 5000,
            max_coverage: 10000000, // 0.1 APT max coverage
            is_active: true,
        };
        table::add(&mut platform.policy_templates, 1, crop_template);
        
        // Livestock Insurance Template
        let livestock_template = PolicyTemplate {
            id: 2,
            name: string::utf8(b"Livestock Insurance"),
            description: string::utf8(b"Protection for cattle, dairy animals, and poultry"),
            policy_type: POLICY_TYPE_LIVESTOCK,
            base_premium: 15000,
            coverage_multiplier: 25,
            duration_days: 365, // 1 year
            min_premium: 8000,
            max_coverage: 50000000, // 0.5 APT max coverage
            is_active: true,
        };
        table::add(&mut platform.policy_templates, 2, livestock_template);
        
        // Equipment Insurance Template
        let equipment_template = PolicyTemplate {
            id: 3,
            name: string::utf8(b"Equipment Insurance"),
            description: string::utf8(b"Coverage for tractors, harvesters, and farm equipment"),
            policy_type: POLICY_TYPE_EQUIPMENT,
            base_premium: 20000,
            coverage_multiplier: 15,
            duration_days: 730, // 2 years
            min_premium: 10000,
            max_coverage: 100000000, // 1 APT max coverage
            is_active: true,
        };
        table::add(&mut platform.policy_templates, 3, equipment_template);
        
        platform.next_policy_template_id = 4;
    }

    // ========================= FARMER REGISTRATION =========================
    
    /// Register a new farmer on the platform
    public entry fun register_farmer(
        farmer: &signer,
        name: String,
        location: String,
        farm_size_acres: u64,
        crop_types: vector<String>
    ) {
        let farmer_addr = signer::address_of(farmer);
        
        assert!(!exists<FarmerProfile>(farmer_addr), E_ALREADY_INITIALIZED);
        
        let profile = FarmerProfile {
            farmer_address: farmer_addr,
            name,
            location,
            farm_size_acres,
            crop_types,
            registration_timestamp: timestamp::now_seconds(),
            total_policies: 0,
            total_claims: 0,
            reputation_score: 500, // Start with neutral reputation
            is_verified: false,
        };
        move_to(farmer, profile);
        
        let user_account = UserAccount {
            farmer: farmer_addr,
            active_policies: vector::empty(),
            policy_history: vector::empty(),
            active_claims: vector::empty(),
            claim_history: vector::empty(),
            total_premiums_paid: 0,
            total_claims_received: 0,
        };
        move_to(farmer, user_account);
        
        event::emit(FarmerRegisteredEvent {
            farmer: farmer_addr,
            name: profile.name,
            timestamp: timestamp::now_seconds(),
        });
    }

    // ========================= POLICY MANAGEMENT =========================
    
    /// Purchase an insurance policy
    public entry fun purchase_policy(
        farmer: &signer,
        policy_template_id: u64,
        premium_amount: u64,
        metadata: String
    ) acquires Platform, GlobalCounters, FarmerProfile, UserAccount {
        let farmer_addr = signer::address_of(farmer);
        
        // Verify farmer is registered
        assert!(exists<FarmerProfile>(farmer_addr), E_FARMER_NOT_REGISTERED);
        assert!(exists<UserAccount>(farmer_addr), E_FARMER_NOT_REGISTERED);
        
        // Get platform configuration
        let platform_addr = get_platform_address();
        let platform = borrow_global_mut<Platform>(platform_addr);
        let counters = borrow_global_mut<GlobalCounters>(platform_addr);
        
        // Get policy template
        assert!(table::contains(&platform.policy_templates, policy_template_id), E_POLICY_TEMPLATE_NOT_FOUND);
        let template = table::borrow(&platform.policy_templates, policy_template_id);
        assert!(template.is_active, E_POLICY_TEMPLATE_NOT_FOUND);
        
        // Validate premium amount
        assert!(premium_amount >= template.min_premium, E_INSUFFICIENT_PREMIUM);
        
        // Calculate coverage
        let coverage_amount = premium_amount * template.coverage_multiplier;
        if (coverage_amount > template.max_coverage) {
            coverage_amount = template.max_coverage;
        };
        
        // Transfer premium to platform (including platform fee)
        let platform_fee = (premium_amount * platform.platform_fee_percentage) / 10000;
        let total_payment = premium_amount + platform_fee;
        
        let payment = coin::withdraw<AptosCoin>(farmer, total_payment);
        coin::deposit<AptosCoin>(platform_addr, payment);
        
        // Create policy
        let current_time = timestamp::now_seconds();
        let policy_id = counters.next_policy_id;
        let policy = Policy {
            id: policy_id,
            farmer: farmer_addr,
            policy_template_id,
            premium_paid: premium_amount,
            coverage_amount,
            start_timestamp: current_time,
            end_timestamp: current_time + (template.duration_days * SECONDS_IN_DAY),
            is_active: true,
            policy_type: template.policy_type,
            metadata,
        };
        
        table::add(&mut counters.policies, policy_id, policy);
        counters.next_policy_id = policy_id + 1;
        
        // Update platform stats
        platform.total_policies = platform.total_policies + 1;
        platform.total_premiums_collected = platform.total_premiums_collected + total_payment;
        
        // Update farmer profile and account
        let farmer_profile = borrow_global_mut<FarmerProfile>(farmer_addr);
        farmer_profile.total_policies = farmer_profile.total_policies + 1;
        
        let user_account = borrow_global_mut<UserAccount>(farmer_addr);
        vector::push_back(&mut user_account.active_policies, policy_id);
        vector::push_back(&mut user_account.policy_history, policy_id);
        user_account.total_premiums_paid = user_account.total_premiums_paid + total_payment;
        
        event::emit(PolicyCreatedEvent {
            policy_id,
            farmer: farmer_addr,
            premium: premium_amount,
            coverage: coverage_amount,
            policy_type: template.policy_type,
            timestamp: current_time,
        });
    }

    // ========================= CLAIMS MANAGEMENT =========================
    
    /// Submit an insurance claim
    public entry fun submit_claim(
        farmer: &signer,
        policy_id: u64,
        claim_amount: u64,
        description: String,
        evidence_hash: String
    ) acquires Platform, GlobalCounters, UserAccount {
        let farmer_addr = signer::address_of(farmer);
        let platform_addr = get_platform_address();
        
        let counters = borrow_global_mut<GlobalCounters>(platform_addr);
        let platform = borrow_global_mut<Platform>(platform_addr);
        
        // Verify policy exists and belongs to farmer
        assert!(table::contains(&counters.policies, policy_id), E_POLICY_NOT_FOUND);
        let policy = table::borrow(&counters.policies, policy_id);
        assert!(policy.farmer == farmer_addr, E_NOT_AUTHORIZED);
        assert!(policy.is_active, E_POLICY_NOT_ACTIVE);
        
        // Check policy hasn't expired
        let current_time = timestamp::now_seconds();
        assert!(current_time <= policy.end_timestamp, E_POLICY_EXPIRED);
        
        // Validate claim amount
        assert!(claim_amount <= policy.coverage_amount, E_CLAIM_AMOUNT_EXCEEDS_COVERAGE);
        
        // Create claim
        let claim_id = counters.next_claim_id;
        let claim = Claim {
            id: claim_id,
            policy_id,
            farmer: farmer_addr,
            claim_amount,
            claim_description: description,
            evidence_hash,
            submission_timestamp: current_time,
            status: CLAIM_STATUS_PENDING,
            assessor: option::none(),
            assessment_notes: string::utf8(b""),
            payout_amount: 0,
            processed_timestamp: option::none(),
        };
        
        table::add(&mut counters.claims, claim_id, claim);
        counters.next_claim_id = claim_id + 1;
        
        // Update platform and user stats
        platform.total_claims = platform.total_claims + 1;
        
        let user_account = borrow_global_mut<UserAccount>(farmer_addr);
        vector::push_back(&mut user_account.active_claims, claim_id);
        vector::push_back(&mut user_account.claim_history, claim_id);
        
        event::emit(ClaimSubmittedEvent {
            claim_id,
            policy_id,
            farmer: farmer_addr,
            claim_amount,
            timestamp: current_time,
        });
    }

    /// Process and approve/reject a claim (admin function)
    public entry fun process_claim(
        admin: &signer,
        claim_id: u64,
        approved: bool,
        payout_amount: u64,
        assessment_notes: String
    ) acquires Platform, GlobalCounters, UserAccount, FarmerProfile {
        let admin_addr = signer::address_of(admin);
        let platform_addr = get_platform_address();
        
        let platform = borrow_global_mut<Platform>(platform_addr);
        assert!(admin_addr == platform.admin, E_NOT_AUTHORIZED);
        
        let counters = borrow_global_mut<GlobalCounters>(platform_addr);
        
        // Get claim and update status
        assert!(table::contains(&counters.claims, claim_id), E_POLICY_NOT_FOUND);
        let claim = table::borrow_mut(&mut counters.claims, claim_id);
        assert!(claim.status == CLAIM_STATUS_PENDING, E_CLAIM_ALREADY_EXISTS);
        
        let current_time = timestamp::now_seconds();
        
        if (approved) {
            // Approve and pay claim
            claim.status = CLAIM_STATUS_APPROVED;
            claim.payout_amount = payout_amount;
            
            // Transfer payout to farmer
            let payout = coin::withdraw<AptosCoin>(admin, payout_amount);
            coin::deposit<AptosCoin>(claim.farmer, payout);
            
            // Update platform stats
            platform.total_claims_paid = platform.total_claims_paid + payout_amount;
            
            // Update user account
            let user_account = borrow_global_mut<UserAccount>(claim.farmer);
            user_account.total_claims_received = user_account.total_claims_received + payout_amount;
            
            // Improve farmer reputation for successful claim
            let farmer_profile = borrow_global_mut<FarmerProfile>(claim.farmer);
            if (farmer_profile.reputation_score < 900) {
                farmer_profile.reputation_score = farmer_profile.reputation_score + 50;
            };
            farmer_profile.total_claims = farmer_profile.total_claims + 1;
            
            // Deactivate policy after successful claim
            let policy = table::borrow_mut(&mut counters.policies, claim.policy_id);
            policy.is_active = false;
            
            claim.status = CLAIM_STATUS_PAID;
        } else {
            // Reject claim
            claim.status = CLAIM_STATUS_REJECTED;
        };
        
        claim.assessor = option::some(admin_addr);
        claim.assessment_notes = assessment_notes;
        claim.processed_timestamp = option::some(current_time);
        
        event::emit(ClaimProcessedEvent {
            claim_id,
            policy_id: claim.policy_id,
            farmer: claim.farmer,
            status: claim.status,
            payout_amount: claim.payout_amount,
            timestamp: current_time,
        });
    }

    // ========================= VIEW FUNCTIONS =========================
    
    #[view]
    public fun get_platform_stats(): (u64, u64, u64, u64) acquires Platform {
        let platform_addr = get_platform_address();
        let platform = borrow_global<Platform>(platform_addr);
        (
            platform.total_policies,
            platform.total_claims,
            platform.total_premiums_collected,
            platform.total_claims_paid
        )
    }
    
    #[view]
    public fun get_farmer_profile(farmer_addr: address): (String, String, u64, u64, u64, bool) acquires FarmerProfile {
        assert!(exists<FarmerProfile>(farmer_addr), E_FARMER_NOT_REGISTERED);
        let profile = borrow_global<FarmerProfile>(farmer_addr);
        (
            profile.name,
            profile.location,
            profile.total_policies,
            profile.total_claims,
            profile.reputation_score,
            profile.is_verified
        )
    }
    
    #[view]
    public fun get_user_stats(farmer_addr: address): (u64, u64) acquires UserAccount {
        if (!exists<UserAccount>(farmer_addr)) {
            return (0, 0)
        };
        let account = borrow_global<UserAccount>(farmer_addr);
        (account.total_premiums_paid, account.total_claims_received)
    }
    
    #[view]
    public fun get_policy_details(policy_id: u64): (address, u64, u64, u64, u64, bool, u8) acquires GlobalCounters {
        let platform_addr = get_platform_address();
        let counters = borrow_global<GlobalCounters>(platform_addr);
        
        assert!(table::contains(&counters.policies, policy_id), E_POLICY_NOT_FOUND);
        let policy = table::borrow(&counters.policies, policy_id);
        
        (
            policy.farmer,
            policy.premium_paid,
            policy.coverage_amount,
            policy.start_timestamp,
            policy.end_timestamp,
            policy.is_active,
            policy.policy_type
        )
    }
    
    #[view]
    public fun get_claim_details(claim_id: u64): (u64, address, u64, u8, u64, u64) acquires GlobalCounters {
        let platform_addr = get_platform_address();
        let counters = borrow_global<GlobalCounters>(platform_addr);
        
        assert!(table::contains(&counters.claims, claim_id), E_POLICY_NOT_FOUND);
        let claim = table::borrow(&counters.claims, claim_id);
        
        (
            claim.policy_id,
            claim.farmer,
            claim.claim_amount,
            claim.status,
            claim.payout_amount,
            claim.submission_timestamp
        )
    }

    #[view] 
    public fun get_policy_templates(): vector<PolicyTemplate> acquires Platform {
        let platform_addr = get_platform_address();
        let platform = borrow_global<Platform>(platform_addr);
        
        let templates = vector::empty<PolicyTemplate>();
        let i = 1u64;
        while (i < platform.next_policy_template_id) {
            if (table::contains(&platform.policy_templates, i)) {
                let template = *table::borrow(&platform.policy_templates, i);
                if (template.is_active) {
                    vector::push_back(&mut templates, template);
                };
            };
            i = i + 1;
        };
        templates
    }

    #[view]
    public fun get_user_active_policies(farmer_addr: address): vector<u64> acquires UserAccount {
        if (!exists<UserAccount>(farmer_addr)) {
            return vector::empty()
        };
        let account = borrow_global<UserAccount>(farmer_addr);
        account.active_policies
    }

    #[view]
    public fun get_user_active_claims(farmer_addr: address): vector<u64> acquires UserAccount {
        if (!exists<UserAccount>(farmer_addr)) {
            return vector::empty()
        };
        let account = borrow_global<UserAccount>(farmer_addr);
        account.active_claims
    }

    // ========================= HELPER FUNCTIONS =========================
    
    fun get_platform_address(): address {
        @MyModule // The module address where Platform is stored
    }

    // ========================= ADMIN FUNCTIONS =========================
    
    /// Add a new policy template (admin only)
    public entry fun add_policy_template(
        admin: &signer,
        name: String,
        description: String,
        policy_type: u8,
        base_premium: u64,
        coverage_multiplier: u64,
        duration_days: u64,
        min_premium: u64,
        max_coverage: u64
    ) acquires Platform {
        let admin_addr = signer::address_of(admin);
        let platform_addr = get_platform_address();
        let platform = borrow_global_mut<Platform>(platform_addr);
        
        assert!(admin_addr == platform.admin, E_NOT_AUTHORIZED);
        assert!(policy_type >= 1 && policy_type <= 4, E_INVALID_POLICY_TYPE);
        
        let template_id = platform.next_policy_template_id;
        let template = PolicyTemplate {
            id: template_id,
            name,
            description,
            policy_type,
            base_premium,
            coverage_multiplier,
            duration_days,
            min_premium,
            max_coverage,
            is_active: true,
        };
        
        table::add(&mut platform.policy_templates, template_id, template);
        platform.next_policy_template_id = template_id + 1;
    }
    
    /// Update platform fee (admin only)
    public entry fun update_platform_fee(admin: &signer, new_fee_percentage: u64) acquires Platform {
        let admin_addr = signer::address_of(admin);
        let platform_addr = get_platform_address();
        let platform = borrow_global_mut<Platform>(platform_addr);
        
        assert!(admin_addr == platform.admin, E_NOT_AUTHORIZED);
        assert!(new_fee_percentage <= 1000, E_NOT_AUTHORIZED); // Max 10% fee
        
        platform.platform_fee_percentage = new_fee_percentage;
    }
    
    /// Verify a farmer (admin only)
    public entry fun verify_farmer(admin: &signer, farmer_addr: address) acquires Platform, FarmerProfile {
        let admin_addr = signer::address_of(admin);
        let platform_addr = get_platform_address();
        let platform = borrow_global<Platform>(platform_addr);
        
        assert!(admin_addr == platform.admin, E_NOT_AUTHORIZED);
        assert!(exists<FarmerProfile>(farmer_addr), E_FARMER_NOT_REGISTERED);
        
        let profile = borrow_global_mut<FarmerProfile>(farmer_addr);
        profile.is_verified = true;
        profile.reputation_score = profile.reputation_score + 100; // Boost reputation
    }
}
