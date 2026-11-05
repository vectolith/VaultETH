# Web release readiness

## What this release provides

The public website is a **showcase and disposable sandbox**, not a production
self-custody wallet. It must never accept real recovery phrases/private keys,
persist generated secrets, broadcast to real chains, or label simulated trades
as settled transactions.

- Each tab gets an independent in-memory Sandbox ledger (chain 1337).
- Reloading resets demo keys, balances and activity. No account is needed.
- Buy/swap, token transfers and live-market integrations are not connected.
- Public repository/config exports and the arbitrary upstream RPC proxy return
  HTTP 410. Unknown API routes return JSON 404; missing pages return HTML 404.
- QR generation accepts only public Ethereum addresses. No key material is sent.
- HTTP security headers restrict network connections to this origin, block
  framing/objects, disable sensitive permissions, and avoid referrer leakage.
- Stable asset filenames revalidate; they are not cached immutably for a year.
- Cloud authentication/backup code and unverified store download links are removed.

## Existing visitors

Legacy `vaulteth_app_state` localStorage is **not imported, uploaded or deleted**.
A warning tells visitors it still exists. Automatically erasing it could destroy
their only recovery copy. Anyone who used the old demo with real funds should
migrate to a trusted wallet on a secure device and treat those keys as exposed.
New sandbox sessions never write to that storage. Reset affects only the current
in-memory demo, not legacy keys.

## Verification

```sh
npm ci --ignore-scripts
npm run build
npm test
npm audit --omit=dev --audit-level=high
npm start # PORT is respected; default 3000
```

A web CI workflow is supplied separately because this publishing integration
cannot change GitHub Actions files. Add it as `.github/workflows/web.yml` to
repeat these checks on web changes. Tests cover asset/routes, headers,
disabled exports and proxy, QR validation, isolated balances, signed transfer
validation, fee accounting, wrong-chain/nonce rejection and replay prevention.

Before merging, verify the exact PR preview on desktop and mobile: landing page,
demo creation, faucet, Sandbox ETH transfer, unsupported swap feedback, privacy
mode, keyboard dialogs, reload reset, and missing-page handling. Static GitHub
Pages hosting does not provide `/api/qr`; the QR API requires the Express host.

## Remaining gates for real-money use

This work does **not** certify the Swift or Android clients. Real custody requires
an independent security audit, device/biometric and recovery testing, signing
verification, RPC and transaction lifecycle review, and a reviewed distribution
process. Buy/swap providers and live market feeds require separate integration.
The web CSP still permits inline code because the legacy interface uses inline
event handlers; migrate those handlers before enforcing a nonce/hash-only script
policy. Demo balances/quotes are not financial information. Hosting still sees
normal HTTP request metadata even though the demo has no analytics SDK.

Roll out through the PR preview first. Merging deploys through the existing Git
integration. If a release regresses, revert the merge and verify the previous
behavior; do not restore the retired export/proxy endpoints as a workaround.
