#!/usr/bin/env node

/**
 * KrishiKavach Smart Contract Deployment Script
 * 
 * This script deploys the KrishiKavach smart contract to Aptos blockchain
 * and initializes the platform with default configurations.
 */

require('dotenv').config();
const { Aptos, AptosConfig, Network, Account, Ed25519PrivateKey } = require('@aptos-labs/ts-sdk');
const fs = require('fs');
const path = require('path');

// Configuration
const NETWORK = process.env.APTOS_NETWORK || Network.TESTNET;
const PRIVATE_KEY = process.env.ADMIN_PRIVATE_KEY;

// Contract details
const MODULE_NAME = 'KrishiKavach';
const PACKAGE_PATH = path.join(__dirname, '..');

class KrishiKavachDeployer {
  constructor() {
    this.config = new AptosConfig({ network: NETWORK });
    this.aptos = new Aptos(this.config);
    
    if (!PRIVATE_KEY) {
      console.error('❌ ADMIN_PRIVATE_KEY environment variable is required');
      process.exit(1);
    }
    
    this.adminAccount = Account.fromPrivateKey({
      privateKey: new Ed25519PrivateKey(PRIVATE_KEY)
    });
    
    console.log(`🚀 Deploying to ${NETWORK}`);
    console.log(`📍 Admin Address: ${this.adminAccount.accountAddress}`);
  }

  async deploy() {
    try {
      console.log('\n📦 Building and deploying contract...');
      
      // Fund admin account if on testnet
      if (NETWORK === Network.TESTNET) {
        await this.fundAccount();
      }

      // Deploy the contract
      await this.deployContract();
      
      // Initialize the platform
      await this.initializePlatform();
      
      // Verify deployment
      await this.verifyDeployment();
      
      console.log('\n✅ Deployment completed successfully!');
      
      // Save deployment info
      await this.saveDeploymentInfo();
      
    } catch (error) {
      console.error('❌ Deployment failed:', error);
      process.exit(1);
    }
  }

  async fundAccount() {
    try {
      console.log('💰 Funding admin account...');
      
      const balance = await this.aptos.getAccountAPTAmount({
        accountAddress: this.adminAccount.accountAddress
      });
      
      if (balance < 100000000) { // Less than 1 APT
        await this.aptos.fundAccount({
          accountAddress: this.adminAccount.accountAddress,
          amount: 1000000000 // 10 APT
        });
        console.log('✅ Account funded successfully');
      } else {
        console.log('✅ Account already has sufficient balance');
      }
    } catch (error) {
      console.log('⚠️  Warning: Could not fund account automatically');
      console.log('Please ensure your account has sufficient APT tokens');
    }
  }

  async deployContract() {
    console.log('📋 Building Move package...');
    
    const transaction = await this.aptos.publishPackageTransaction({
      account: this.adminAccount.accountAddress,
      packageDirectory: PACKAGE_PATH,
    });

    console.log('📡 Submitting deployment transaction...');
    
    const response = await this.aptos.signAndSubmitTransaction({
      signer: this.adminAccount,
      transaction
    });

    await this.aptos.waitForTransaction({ transactionHash: response.hash });
    
    console.log(`✅ Contract deployed! Transaction: ${response.hash}`);
    return response.hash;
  }

  async initializePlatform() {
    console.log('🔧 Initializing platform...');
    
    const transaction = await this.aptos.transaction.build.simple({
      sender: this.adminAccount.accountAddress,
      data: {
        function: `${this.adminAccount.accountAddress}::${MODULE_NAME}::initialize`,
        functionArguments: []
      }
    });

    const response = await this.aptos.signAndSubmitTransaction({
      signer: this.adminAccount,
      transaction
    });

    await this.aptos.waitForTransaction({ transactionHash: response.hash });
    
    console.log(`✅ Platform initialized! Transaction: ${response.hash}`);
    return response.hash;
  }

  async verifyDeployment() {
    console.log('🔍 Verifying deployment...');
    
    try {
      // Check if platform is initialized
      const platformStats = await this.aptos.view({
        payload: {
          function: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_platform_stats`,
          functionArguments: []
        }
      });

      console.log('📊 Platform Statistics:');
      console.log(`   - Total Policies: ${platformStats[0]}`);
      console.log(`   - Total Claims: ${platformStats[1]}`);
      console.log(`   - Total Premiums Collected: ${platformStats[2]} octas`);
      console.log(`   - Total Claims Paid: ${platformStats[3]} octas`);

      // Check policy templates
      const templates = await this.aptos.view({
        payload: {
          function: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_policy_templates`,
          functionArguments: []
        }
      });

      console.log(`📋 Policy Templates Available: ${templates.length}`);
      templates.forEach((template, index) => {
        console.log(`   ${index + 1}. ${template.name} (Type: ${template.policy_type})`);
      });

    } catch (error) {
      console.error('❌ Verification failed:', error);
      throw error;
    }
  }

  async saveDeploymentInfo() {
    const deploymentInfo = {
      network: NETWORK,
      adminAddress: this.adminAccount.accountAddress.toString(),
      moduleAddress: this.adminAccount.accountAddress.toString(),
      moduleName: MODULE_NAME,
      deploymentTime: new Date().toISOString(),
      contractFunctions: {
        // User functions
        register_farmer: `${this.adminAccount.accountAddress}::${MODULE_NAME}::register_farmer`,
        purchase_policy: `${this.adminAccount.accountAddress}::${MODULE_NAME}::purchase_policy`,
        submit_claim: `${this.adminAccount.accountAddress}::${MODULE_NAME}::submit_claim`,
        
        // View functions
        get_platform_stats: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_platform_stats`,
        get_farmer_profile: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_farmer_profile`,
        get_user_stats: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_user_stats`,
        get_policy_details: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_policy_details`,
        get_policy_templates: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_policy_templates`,
        get_user_active_policies: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_user_active_policies`,
        get_user_active_claims: `${this.adminAccount.accountAddress}::${MODULE_NAME}::get_user_active_claims`,
        
        // Admin functions
        process_claim: `${this.adminAccount.accountAddress}::${MODULE_NAME}::process_claim`,
        add_policy_template: `${this.adminAccount.accountAddress}::${MODULE_NAME}::add_policy_template`,
        verify_farmer: `${this.adminAccount.accountAddress}::${MODULE_NAME}::verify_farmer`,
        update_platform_fee: `${this.adminAccount.accountAddress}::${MODULE_NAME}::update_platform_fee`,
      }
    };

    const deploymentPath = path.join(__dirname, '..', 'deployment.json');
    fs.writeFileSync(deploymentPath, JSON.stringify(deploymentInfo, null, 2));
    
    console.log(`💾 Deployment info saved to: ${deploymentPath}`);

    // Also create a frontend-compatible config
    const frontendConfig = {
      APTOS_NETWORK: NETWORK,
      MODULE_ADDRESS: this.adminAccount.accountAddress.toString(),
      MODULE_NAME: MODULE_NAME
    };

    const frontendConfigPath = path.join(__dirname, '..', '..', 'krishi-kavach-frontend', 'src', 'config', 'contract.js');
    
    // Create config directory if it doesn't exist
    const configDir = path.dirname(frontendConfigPath);
    if (!fs.existsSync(configDir)) {
      fs.mkdirSync(configDir, { recursive: true });
    }

    const frontendConfigContent = `// Auto-generated contract configuration
// Generated on: ${new Date().toISOString()}

export const CONTRACT_CONFIG = ${JSON.stringify(frontendConfig, null, 2)};

export const CONTRACT_FUNCTIONS = ${JSON.stringify(deploymentInfo.contractFunctions, null, 2)};

export default {
  ...CONTRACT_CONFIG,
  functions: CONTRACT_FUNCTIONS
};
`;

    fs.writeFileSync(frontendConfigPath, frontendConfigContent);
    console.log(`🔗 Frontend config saved to: ${frontendConfigPath}`);
  }
}

// CLI execution
if (require.main === module) {
  const deployer = new KrishiKavachDeployer();
  
  console.log('🌾 KrishiKavach Smart Contract Deployment');
  console.log('==========================================');
  
  deployer.deploy().catch(console.error);
}

module.exports = KrishiKavachDeployer;
