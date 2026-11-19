'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const workflow = fs.readFileSync(new URL('../.github/workflows/release.yml', import.meta.url), 'utf8');

test('wallet distribution releases remain drafts until owner review', () => {
  assert.match(workflow, /draft:\s*true/);
});
