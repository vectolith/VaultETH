'use strict';
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const docs = path.resolve(__dirname, '../docs');
for (const name of fs.readdirSync(docs).filter(name => name.endsWith('.html'))) {
  const html = fs.readFileSync(path.join(docs, name), 'utf8');
  const assetHtml = html.replace(/<script\b([^>]*)>([\s\S]*?)<\/script>/gi, (_, attrs, source) => {
    if (!attrs.includes('src=') && !attrs.includes('application/ld+json')) new vm.Script(source, { filename: name });
    // Script bodies can contain generated markup, not literal HTML asset paths.
    return `<script${attrs}></script>`;
  });
  for (const [, url] of assetHtml.matchAll(/(?:href|src)="([^"#?]+)(?:[?#][^"]*)?"/g)) {
    if (/^(?:https?:|data:|mailto:|tel:)/.test(url)) continue;
    const target = path.resolve(docs, url.replace(/^\//, ''));
    assert.ok(fs.existsSync(target), `${name}: missing asset ${url}`);
  }
}
const app = fs.readFileSync(path.join(docs, 'app.html'), 'utf8');
assert.doesNotMatch(app, /localStorage\.(setItem|removeItem)|sessionStorage\./, 'Demo must never persist secrets or destroy legacy wallets');
assert.doesNotMatch(app, /fetch\(['"]https?:|firebasejs|api\/repo-/, 'No external RPC/cloud exports');
assert.doesNotMatch(app, /id="import(Phrase|Key)Input"/, 'Do not accept real secrets');
assert.match(app, /Sandbox only/);
assert.match(app, /createVaultSandbox\(ethers\)/);
console.log('HTML scripts, local assets and demo safety boundaries verified.');
