#!/usr/bin/env node

/**
 * KrishiKavach Account Balance Checker
 * 
 * Quick script to check if the admin account has sufficient balance for deployment
 */

require('dotenv').config();
const { Aptos, AptosConfig, Network, Account, Ed25519PrivateKey } = require('@aptos-labs/ts-sdk');

const NETWORK = process.env.APTOS_NETWORK || Network.TESTNET;
const PRIVATE_KEY = process.env.ADMIN_PRIVATE_KEY;

async function checkBalance() {
    try {
        if (!PRIVATE_KEY) {
            console.error('❌ ADMIN_PRIVATE_KEY environment variable is required');
            process.exit(1);
        }

        const config = new AptosConfig({ network: NETWORK });
        const aptos = new Aptos(config);
        
        const adminAccount = Account.fromPrivateKey({
            privateKey: new Ed25519PrivateKey(PRIVATE_KEY)
        });

        console.log('🌾 KrishiKavach Balance Checker');
        console.log('==============================');
        console.log(`📍 Network: ${NETWORK}`);
        console.log(`📍 Admin Address: ${adminAccount.accountAddress}`);
        console.log('');

        const balance = await aptos.getAccountAPTAmount({
            accountAddress: adminAccount.accountAddress
        });

        const balanceInAPT = balance / 100000000; // Convert from octas to APT
        
        console.log(`💰 Current Balance: ${balanceInAPT} APT (${balance} octas)`);
        
        if (balance >= 100000000) { // At least 1 APT
            console.log('✅ Account has sufficient balance for deployment!');
            console.log('🚀 You can now run: npm run deploy:testnet');
        } else {
            console.log('❌ Insufficient balance for deployment');
            console.log('💡 Please fund your account at: https://faucet.testnet.aptoslabs.com');
            console.log(`📋 Use address: ${adminAccount.accountAddress}`);
        }

    } catch (error) {
        console.error('❌ Error checking balance:', error);
        process.exit(1);
    }
}

checkBalance();
