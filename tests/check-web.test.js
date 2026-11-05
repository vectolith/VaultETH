'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

function check(t, markup) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'vaulteth-check-web-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  fs.mkdirSync(path.join(root, 'scripts'));
  fs.mkdirSync(path.join(root, 'docs'));
  fs.copyFileSync(path.join(__dirname, '../scripts/check-web.js'), path.join(root, 'scripts/check-web.js'));
  fs.writeFileSync(path.join(root, 'docs/app.html'), 'Sandbox only createVaultSandbox(ethers)\n' + markup);
  fs.writeFileSync(path.join(root, 'docs/present.svg'), '<svg></svg>');
  fs.writeFileSync(path.join(root, 'docs/present.js'), '');
  return spawnSync(process.execPath, [path.join(root, 'scripts/check-web.js')], { encoding: 'utf8' });
}

test('asset checker ignores dynamic image markup inside scripts', t => {
  const result = check(t, `<img src="present.svg"><script src="present.js"></script>
    <script>
      const file = 'eth';
      const img = '<img src="assets/tokens/' + file + '.png">';
    </script>`);
  assert.equal(result.status, 0, result.stderr);
});

test('asset checker still rejects missing HTML assets', t => {
  const result = check(t, '<img src="missing.png">');
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /app\.html: missing asset missing\.png/);
});

test('asset checker still rejects missing external script files', t => {
  const result = check(t, '<script src="missing.js"></script>');
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /app\.html: missing asset missing\.js/);
});

test('asset checker still validates inline JavaScript syntax', t => {
  const result = check(t, '<script>const broken = ;</script>');
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /SyntaxError/);
});
