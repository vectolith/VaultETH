'use strict';
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { ethers } = require('ethers');
const app = require('../server');
const createSandbox = require('../docs/sandbox');
let server, origin;
before(async () => {
  server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  origin = `http://127.0.0.1:${server.address().port}`;
});
after(() => new Promise(resolve => server.close(resolve)));

test('static routes, real 404s and baseline security headers', async () => {
  for (const route of ['/', '/app.html', '/privacy', '/support', '/sandbox.js', '/vendor/ethers.umd.min.js']) {
    const res = await fetch(origin + route);
    assert.equal(res.status, 200, route);
    assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
    assert.equal(res.headers.get('x-frame-options'), 'DENY');
    assert.match(res.headers.get('content-security-policy'), /connect-src 'self'/);
    assert.equal(res.headers.get('x-powered-by'), null);
  }
  const missing = await fetch(origin + '/not-a-real-page');
  assert.equal(missing.status, 404);
  assert.match(await missing.text(), /This page isn't in the vault/);
});

test('repository/config exports and arbitrary RPC proxy are retired', async () => {
  for (const route of ['/api/repo-files', '/api/repo-file?path=.env', '/api/repo-bundle', '/api/firebase-config']) {
    const res = await fetch(origin + route);
    assert.equal(res.status, 410);
    assert.equal(res.headers.get('cache-control'), 'no-store');
    assert.deepEqual(Object.keys(await res.json()), ['error']);
  }
  const res = await fetch(origin + '/api/rpc', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ rpcUrl: 'http://127.0.0.1:1', method: 'eth_sendRawTransaction' }),
  });
  assert.equal(res.status, 410);
  for (const route of ['/server.js', '/package.json', '/.git/config', '/.env']) {
    assert.equal((await fetch(origin + route)).status, 404, route);
  }
});

test('QR accepts only public Ethereum addresses; errors remain bounded', async () => {
  const address = ethers.Wallet.createRandom().address;
  const res = await fetch(origin + '/api/qr?text=' + address);
  assert.equal(res.status, 200);
  assert.match(res.headers.get('content-type'), /image\/svg\+xml/);
  assert.match(await res.text(), /<svg/);
  for (const query of ['', 'text=hello', 'text[]=bad', 'text=' + 'a'.repeat(3000)]) {
    assert.equal((await fetch(origin + '/api/qr?' + query)).status, 400);
  }
  const missing = await fetch(origin + '/api/unknown');
  assert.equal(missing.status, 404);
  assert.deepEqual(await missing.json(), { error: 'API endpoint not found' });
  assert.deepEqual(await (await fetch(origin + '/api/health')).json(), { status: 'ok', mode: 'demo', custody: false });
});

async function signed(wallet, overrides = {}) {
  return wallet.signTransaction({ to: ethers.Wallet.createRandom().address, value: ethers.parseEther('1'),
    nonce: 0, gasLimit: 21000n, gasPrice: ethers.parseUnits('18', 'gwei'), chainId: 1337, ...overrides });
}
test('sandbox accounts are session isolated and the faucet never touches real chains', async () => {
  const address = ethers.Wallet.createRandom().address;
  const a = createSandbox(ethers), b = createSandbox(ethers);
  a.faucet(address);
  assert.equal(BigInt(await a.query('eth_getBalance', [address])), ethers.parseEther('4'));
  assert.equal(BigInt(await b.query('eth_getBalance', [address])), ethers.parseEther('2.5'));
  assert.equal(await a.query('eth_chainId'), '0x539');
  await assert.rejects(a.query('admin_peers'), /Unsupported/);
  await assert.rejects(a.query('eth_getBalance', ['invalid']), /Invalid address/);
});

test('sandbox validates chain, signature, nonce, funds and replay before changing balances', async () => {
  const sandbox = createSandbox(ethers), sender = ethers.Wallet.createRandom(), recipient = ethers.Wallet.createRandom();
  for (const overrides of [{ chainId: 1 }, { nonce: 1 }, { value: ethers.parseEther('3') }, { data: '0x1234' }, { gasLimit: 1n }]) {
    await assert.rejects(sandbox.query('eth_sendRawTransaction', [await signed(sender, overrides)]));
    assert.equal(BigInt(await sandbox.query('eth_getBalance', [sender.address])), ethers.parseEther('2.5'));
  }
  const raw = await signed(sender, { to: recipient.address });
  const hash = await sandbox.query('eth_sendRawTransaction', [raw]);
  assert.equal(hash, ethers.Transaction.from(raw).hash);
  assert.equal(BigInt(await sandbox.query('eth_getBalance', [sender.address])), ethers.parseEther('1.499622'));
  assert.equal(BigInt(await sandbox.query('eth_getBalance', [recipient.address])), ethers.parseEther('3.5'));
  assert.equal(await sandbox.query('eth_getTransactionCount', [sender.address]), '0x1');
  assert.equal((await sandbox.query('eth_getTransactionReceipt', [hash])).status, '0x1');
  await assert.rejects(sandbox.query('eth_sendRawTransaction', [raw]), /already processed/);
  assert.equal(await sandbox.query('eth_getTransactionReceipt', ['0xmissing']), null);
});

test('browser demo creates matching account keys, rejects unsafe inputs and preserves legacy data', async () => {
  const vm = require('node:vm');
  const fs = require('node:fs');
  const html = fs.readFileSync(require('node:path').join(__dirname, '../docs/app.html'), 'utf8');
  const source = [...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)].map(m => m[1]).join('\n');
  const elements = new Map();
  const el = id => {
    if (!elements.has(id)) elements.set(id, { value: '', textContent: '', innerHTML: '', hidden: true,
      style: {}, classList: { add() {}, remove() {}, contains() { return false; } },
      setAttribute() {}, querySelector() { return null; }, replaceChildren() {} });
    return elements.get(id);
  };
  const storage = { getItem: () => 'legacy-wallet-preserved', setItem() { assert.fail('Must not persist keys'); }, removeItem() { assert.fail('Must not destroy old wallets'); } };
  const context = vm.createContext({ ethers, createVaultSandbox: createSandbox,
    document: { getElementById: el, addEventListener() {}, querySelectorAll: () => [], querySelector: () => null },
    window: { addEventListener() {} }, localStorage: storage,
    navigator: {}, console, setTimeout: () => 1, clearTimeout() {}, setInterval: () => 1, clearInterval() {} });
  vm.runInContext(source, context);
  vm.runInContext('renderFullUI = () => {}; refreshBalances = async () => {}; renderContactsList = () => {}; loadStateFromStorage(); generateInstantDemoVault();', context);
  const accounts = vm.runInContext('walletState.accounts', context);
  assert.equal(accounts.length, 2);
  for (const account of accounts) assert.equal(new ethers.Wallet(account.privateKey).address, account.address);
  assert.equal(el('legacyWalletWarning').hidden, false);
  el('contactNameInput').value = '<img src=x onerror=alert(1)>';
  el('contactAddressInput').value = "');alert(1);//";
  const count = vm.runInContext('walletState.contacts.length', context);
  vm.runInContext('saveNewContact()', context);
  assert.equal(vm.runInContext('walletState.contacts.length', context), count);
  el('customTokenAddressInput').value = ethers.Wallet.createRandom().address;
  el('customTokenSymbolInput').value = "');alert(1);//";
  vm.runInContext('addCustomTokenFromForm()', context);
  assert.equal(vm.runInContext('walletState.customTokens.length', context), 0);
  vm.runInContext('executeTokenSwap()', context);
  assert.match(el('toastMessage').textContent, /No trade was placed/);
});
