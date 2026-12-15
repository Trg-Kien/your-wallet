import { describe, it } from 'node:test';
import assert from 'node:assert/strict';

import budgetSummaryHandler from '../api/budget-summary.mjs';

function createMockRes() {
  const headers = new Map();
  return {
    statusCode: 200,
    bodyText: '',
    setHeader(name, value) {
      headers.set(String(name).toLowerCase(), String(value));
    },
    end(chunk = '') {
      if (chunk) {
        this.bodyText += Buffer.isBuffer(chunk) ? chunk.toString('utf8') : String(chunk);
      }
    },
    json() {
      return JSON.parse(this.bodyText);
    },
  };
}

describe('Regression: Vercel req.body getter throwing on malformed JSON', () => {
  it('returns 400 INVALID_JSON instead of 500 when req.body getter throws Invalid JSON', async () => {
    const req = {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
    };
    Object.defineProperty(req, 'body', {
      enumerable: true,
      get() {
        const err = new Error('Invalid JSON');
        err.statusCode = 400;
        throw err;
      },
    });

    const res = createMockRes();
    await budgetSummaryHandler(req, res);

    assert.equal(res.statusCode, 400);
    const body = res.json();
    assert.equal(body.ok, false);
    assert.equal(body.error, 'INVALID_JSON');
  });
});
