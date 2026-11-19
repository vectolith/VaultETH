'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const workflow = fs.readFileSync(path.join(__dirname, '../.github/workflows/release.yml'), 'utf8');

test('wallet distribution releases remain drafts until owner review', () => {
  assert.match(workflow, /draft:\s*true/);
});
