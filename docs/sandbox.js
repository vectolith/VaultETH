/* An isolated, ephemeral simulator. It never contacts or broadcasts to a chain. */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory;
  else root.createVaultSandbox = factory;
})(typeof globalThis !== 'undefined' ? globalThis : this, function createVaultSandbox(ethers) {
  'use strict';
  const accounts = new Map();
  const receipts = new Map();
  const INITIAL_BALANCE = ethers.parseEther('2.5');
  const GAS_PRICE = ethers.parseUnits('18', 'gwei');
  let block = 1;
  function account(address) {
    if (typeof address !== 'string' || !ethers.isAddress(address)) throw new Error('Invalid address');
    const key = address.toLowerCase();
    if (!accounts.has(key)) {
      if (accounts.size >= 500) throw new Error('Demo limit reached. Reload to reset.');
      accounts.set(key, { balance: INITIAL_BALANCE, nonce: 0 });
    }
    return accounts.get(key);
  }
  const hex = n => '0x' + n.toString(16);
  return {
    faucet(address) {
      const state = account(address);
      const cap = ethers.parseEther('100');
      if (state.balance >= cap) throw new Error('Demo faucet limit reached');
      state.balance += ethers.parseEther('1.5');
    },
    async query(method, params = []) {
      switch (method) {
        case 'eth_chainId': return '0x539';
        case 'eth_blockNumber': return hex(block);
        case 'eth_gasPrice': return hex(GAS_PRICE);
        case 'eth_estimateGas': return '0x5208';
        case 'eth_getBalance': return hex(account(params[0]).balance);
        case 'eth_getTransactionCount': return hex(account(params[0]).nonce);
        case 'eth_getTransactionReceipt': return receipts.get(params[0]) || null;
        case 'eth_sendRawTransaction': {
          if (receipts.size >= 500) throw new Error('Demo transaction limit reached');
          const tx = ethers.Transaction.from(params[0]);
          if (!tx.signature || !tx.from || !tx.to || tx.chainId !== 1337n || tx.data !== '0x') {
            throw new Error('Only signed Sandbox native transfers are supported');
          }
          if (receipts.has(tx.hash)) throw new Error('Transaction already processed');
          const sender = account(tx.from);
          if (tx.nonce !== sender.nonce) throw new Error('Invalid transaction nonce');
          if (tx.gasLimit < 21000n || tx.value <= 0n) throw new Error('Invalid transfer amount or gas limit');
          const gasPrice = tx.gasPrice ?? tx.maxFeePerGas;
          if (gasPrice == null || gasPrice < GAS_PRICE) throw new Error('Gas price too low');
          const cost = tx.value + 21000n * gasPrice;
          if (sender.balance < cost) throw new Error('Insufficient demo funds including gas');
          // Validate recipient before mutating anything.
          const recipient = account(tx.to);
          sender.balance -= cost;
          sender.nonce++;
          recipient.balance += tx.value;
          block++;
          receipts.set(tx.hash, {
            transactionHash: tx.hash, blockNumber: hex(block),
            from: tx.from, to: tx.to, gasUsed: '0x5208', status: '0x1',
          });
          return tx.hash;
        }
        default: throw new Error('Unsupported Sandbox method');
      }
    },
  };
});
