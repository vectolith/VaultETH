'use strict';

const express = require('express');
const path = require('node:path');
const QRCode = require('qrcode');
const { isAddress } = require('ethers');

const app = express();
const docsDir = path.join(__dirname, 'docs');
app.disable('x-powered-by');

// The public site is a showcase, not a wallet backend. No secrets, filesystem
// exports, user-supplied upstream URLs, or shared financial state belong here.
app.use((req, res, next) => {
  res.set({
    'X-Content-Type-Options': 'nosniff',
    'X-Frame-Options': 'DENY',
    'Referrer-Policy': 'no-referrer',
    'Permissions-Policy': 'camera=(), microphone=(), geolocation=(), payment=()',
    'Content-Security-Policy': "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self'; connect-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
    'Strict-Transport-Security': 'max-age=31536000',
  });
  if (req.path.startsWith('/api/')) res.set('Cache-Control', 'no-store');
  next();
});

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', mode: 'demo', custody: false });
});

// Only public Ethereum addresses are accepted: never send phrases/keys to this API.
app.get('/api/qr', async (req, res, next) => {
  const text = req.query.text;
  if (typeof text !== 'string' || text.length !== 42 || !isAddress(text)) {
    return res.status(400).json({ error: 'A valid public Ethereum address is required' });
  }
  try {
    const svg = await QRCode.toString(text, {
      type: 'svg', margin: 2,
      color: { dark: '#28D17C', light: '#090B0E' },
    });
    res.type('svg').send(svg);
  } catch (error) {
    next(error);
  }
});

// Deliberately retire unsafe legacy routes instead of silently returning HTML.
app.all(['/api/rpc', '/api/faucet', '/api/prices', '/api/firebase-config',
  '/api/repo-files', '/api/repo-file', '/api/repo-bundle'], (req, res) => {
  res.status(410).json({ error: 'This legacy endpoint is disabled. The demo runs locally in your tab.' });
});
app.use('/api', (req, res) => res.status(404).json({ error: 'API endpoint not found' }));

app.use(express.static(docsDir, {
  extensions: ['html'], index: 'index.html', dotfiles: 'deny',
  setHeaders(res, filePath) {
    // Stable filenames must revalidate after every release.
    res.set('Cache-Control', filePath.endsWith('.html') ? 'no-cache' : 'public, max-age=3600');
  },
}));
app.use((req, res) => res.status(404).sendFile(path.join(docsDir, '404.html')));
app.use((error, req, res, next) => {
  if (res.headersSent) return next(error);
  res.status(error.status >= 400 && error.status < 500 ? error.status : 500)
    .json({ error: 'Unable to complete request' });
});

if (require.main === module) {
  const port = Number(process.env.PORT) || 3000;
  app.listen(port, '0.0.0.0', () => console.log(`VaultETH showcase listening on port ${port}`));
}
module.exports = app;
