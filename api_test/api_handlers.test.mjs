import { afterEach, beforeEach, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { Readable } from 'node:stream';

import healthHandler from '../api/health.mjs';
import configHandler from '../api/config.mjs';
import budgetSummaryHandler from '../api/budget-summary.mjs';
import ocrReceiptHandler from '../api/ocr-receipt.mjs';

const ENV_KEYS = [
  'APP_ENV',
  'VERCEL_ENV',
  'FIREBASE_PROJECT_ID',
  'FIREBASE_AUTH_DOMAIN',
  'FIREBASE_STORAGE_BUCKET',
  'FIREBASE_WEB_API_KEY',
  'GEMINI_API_KEY',
  'GEMINI_MODEL',
  'ALLOWED_ORIGIN',
];

function createMockRes() {
  const headers = new Map();
  return {
    statusCode: 200,
    bodyText: '',
    ended: false,
    setHeader(name, value) {
      headers.set(String(name).toLowerCase(), String(value));
    },
    getHeader(name) {
      return headers.get(String(name).toLowerCase());
    },
    end(chunk = '') {
      if (chunk) {
        this.bodyText += Buffer.isBuffer(chunk) ? chunk.toString('utf8') : String(chunk);
      }
      this.ended = true;
    },
    json() {
      return JSON.parse(this.bodyText);
    },
  };
}

function createStreamReq({ method = 'POST', headers = {}, body } = {}) {
  const chunks =
    body === undefined
      ? []
      : [Buffer.from(typeof body === 'string' ? body : JSON.stringify(body), 'utf8')];
  const stream = Readable.from(chunks);
  stream.method = method;
  stream.headers = headers;
  return stream;
}

describe('Vercel /api/* Serverless Handlers', () => {
  const savedEnv = {};
  const originalFetch = globalThis.fetch;

  beforeEach(() => {
    for (const key of ENV_KEYS) {
      savedEnv[key] = process.env[key];
      delete process.env[key];
    }
    globalThis.fetch = originalFetch;
  });

  afterEach(() => {
    for (const key of ENV_KEYS) {
      if (savedEnv[key] === undefined) {
        delete process.env[key];
      } else {
        process.env[key] = savedEnv[key];
      }
    }
    globalThis.fetch = originalFetch;
  });

  describe('GET /api/health', () => {
    it('returns 200 with dynamic ocrBackendConfigured=false when keys are missing', async () => {
      process.env.APP_ENV = 'preview';
      process.env.FIREBASE_PROJECT_ID = 'wallet-demo-id';
      process.env.GEMINI_API_KEY = 'test-gemini-only';

      const req = { method: 'GET', headers: {} };
      const res = createMockRes();
      await healthHandler(req, res);

      assert.equal(res.statusCode, 200);
      assert.equal(res.getHeader('cache-control'), 'no-store');
      assert.equal(res.getHeader('access-control-allow-origin'), '*');

      const data = res.json();
      assert.equal(data.ok, true);
      assert.equal(data.service, 'your-wallet-api');
      assert.equal(data.version, '1.0.0');
      assert.equal(data.environment, 'preview');
      assert.equal(data.firebaseProjectId, 'wallet-demo-id');
      assert.equal(data.ocrBackendConfigured, false);
      assert.ok(Date.parse(data.timestamp) > 0);
    });

    it('returns ocrBackendConfigured=true when both GEMINI_API_KEY and FIREBASE_WEB_API_KEY are set', async () => {
      process.env.GEMINI_API_KEY = 'test-gemini-key';
      process.env.FIREBASE_WEB_API_KEY = 'test-firebase-web-key';

      const req = { method: 'GET', headers: {} };
      const res = createMockRes();
      await healthHandler(req, res);

      assert.equal(res.statusCode, 200);
      assert.equal(res.json().ocrBackendConfigured, true);
    });

    it('supports HEAD and OPTIONS preflight, and rejects POST with 405', async () => {
      const headRes = createMockRes();
      await healthHandler({ method: 'HEAD', headers: {} }, headRes);
      assert.equal(headRes.statusCode, 200);
      assert.equal(headRes.bodyText, '');

      const optionsRes = createMockRes();
      await healthHandler({ method: 'OPTIONS', headers: {} }, optionsRes);
      assert.equal(optionsRes.statusCode, 204);
      assert.match(optionsRes.getHeader('access-control-allow-methods'), /GET/);

      const postRes = createMockRes();
      await healthHandler({ method: 'POST', headers: {} }, postRes);
      assert.equal(postRes.statusCode, 405);
      assert.equal(postRes.json().ok, false);
      assert.equal(postRes.json().error, 'METHOD_NOT_ALLOWED');
    });
  });

  describe('GET /api/config', () => {
    it('returns public config without leaking secret env values', async () => {
      process.env.APP_ENV = 'production';
      process.env.FIREBASE_PROJECT_ID = 'wallet-prod';
      process.env.FIREBASE_AUTH_DOMAIN = 'wallet-prod.firebaseapp.com';
      process.env.FIREBASE_STORAGE_BUCKET = 'wallet-prod.firebasestorage.app';
      process.env.GEMINI_API_KEY = 'secret-gemini-value-should-not-leak';
      process.env.FIREBASE_WEB_API_KEY = 'secret-web-key-should-not-leak';
      process.env.ALLOWED_ORIGIN = 'https://your-wallet.example.com';

      const req = { method: 'GET', headers: {} };
      const res = createMockRes();
      await configHandler(req, res);

      assert.equal(res.statusCode, 200);
      assert.equal(res.getHeader('access-control-allow-origin'), 'https://your-wallet.example.com');
      assert.equal(res.getHeader('vary'), 'Origin');

      const data = res.json();
      assert.equal(data.ok, true);
      assert.equal(data.appName, 'Your Wallet');
      assert.equal(data.environment, 'production');
      assert.deepEqual(data.firebase, {
        projectId: 'wallet-prod',
        authDomain: 'wallet-prod.firebaseapp.com',
        storageBucket: 'wallet-prod.firebasestorage.app',
      });
      assert.deepEqual(data.features, {
        apiBudgetSummary: true,
        apiOcrProxy: true,
      });

      assert.equal(res.bodyText.includes('secret-gemini-value-should-not-leak'), false);
      assert.equal(res.bodyText.includes('secret-web-key-should-not-leak'), false);
    });

    it('sets features.apiOcrProxy=false when backend OCR keys are absent and rejects POST with 405', async () => {
      const getRes = createMockRes();
      await configHandler({ method: 'GET', headers: {} }, getRes);
      assert.equal(getRes.statusCode, 200);
      assert.equal(getRes.json().features.apiOcrProxy, false);

      const postRes = createMockRes();
      await configHandler({ method: 'POST', headers: {} }, postRes);
      assert.equal(postRes.statusCode, 405);
      assert.equal(postRes.json().error, 'METHOD_NOT_ALLOWED');
    });
  });

  describe('POST /api/budget-summary', () => {
    it('computes summary matching MonthSummaryLogic parity (multi-budget sum, status thresholds, clamping, fallback)', async () => {
      const payload = {
        year: 2026,
        month: 12,
        budgets: [
          { categoryId: 'food', name: 'Ăn uống', amount: 1000000, month: 12, year: 2026, isActive: true },
          { categoryId: 'food', name: 'Ăn ngoài', amount: 1000000, month: 12, year: 2026 },
          { categoryId: 'shop', name: 'Mua sắm', amount: 1000000, month: 12, year: 2026, isActive: true },
          { categoryId: 'zero', name: 'Không giới hạn', amount: 0, month: 12, year: 2026, isActive: true },
          { categoryId: 'inactive', name: 'Ngừng', amount: 500000, month: 12, year: 2026, isActive: false },
          { categoryId: 'other_month', name: 'Tháng 11', amount: 500000, month: 11, year: 2026, isActive: true },
        ],
        spentByCategoryId: {
          food: 1800000,
          shop: 1500000,
          zero: 200000,
          unbudgeted: 2000000,
        },
        categoryNames: {
          food: 'Ăn',
        },
      };

      const req = createStreamReq({
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: payload,
      });
      const res = createMockRes();
      await budgetSummaryHandler(req, res);

      assert.equal(res.statusCode, 200);
      const { ok, summary } = res.json();
      assert.equal(ok, true);
      assert.equal(summary.year, 2026);
      assert.equal(summary.month, 12);
      assert.equal(summary.totalBudget, 3000000);
      assert.equal(summary.totalSpent, 5500000);
      assert.equal(summary.difference, -2500000);
      assert.equal(summary.isOverBudget, true);
      assert.equal(summary.topCategoryName, 'Khác');
      assert.equal(summary.topCategorySpent, 2000000);

      assert.deepEqual(summary.categories, [
        {
          categoryId: 'food',
          name: 'Ăn ngoài',
          spent: 1800000,
          limit: 2000000,
          ratio: 0.9,
          status: 'nearLimit',
        },
        {
          categoryId: 'shop',
          name: 'Mua sắm',
          spent: 1500000,
          limit: 1000000,
          ratio: 1,
          status: 'exceeded',
        },
        {
          categoryId: 'zero',
          name: 'Không giới hạn',
          spent: 200000,
          limit: 0,
          ratio: 0,
          status: 'normal',
        },
      ]);
    });

    it('handles totalBudgetOverride, zero totalBudget (isOverBudget=false), and no spending (topCategoryName=null)', async () => {
      const req = createStreamReq({
        method: 'POST',
        body: {
          year: 2026,
          month: 5,
          totalBudgetOverride: 0,
          budgets: [
            { categoryId: 'travel', name: 'Đi lại', amount: 1000000, month: 5, year: 2026 },
          ],
          spentByCategoryId: { travel: 400000 },
        },
      });
      const res = createMockRes();
      await budgetSummaryHandler(req, res);

      assert.equal(res.statusCode, 200);
      const s1 = res.json().summary;
      assert.equal(s1.totalBudget, 0);
      assert.equal(s1.totalSpent, 400000);
      assert.equal(s1.isOverBudget, false);
      assert.equal(s1.topCategoryName, 'Đi lại');
      assert.equal(s1.categories[0].status, 'normal');

      const emptySpendReq = createStreamReq({
        method: 'POST',
        body: {
          year: 2026,
          month: 5,
          budgets: [],
          spentByCategoryId: {},
        },
      });
      const emptySpendRes = createMockRes();
      await budgetSummaryHandler(emptySpendReq, emptySpendRes);
      assert.equal(emptySpendRes.statusCode, 200);
      const s2 = emptySpendRes.json().summary;
      assert.equal(s2.topCategoryName, null);
      assert.equal(s2.topCategorySpent, 0);
    });

    it('returns 400 for invalid fields and malformed JSON, and 405 for GET', async () => {
      const getRes = createMockRes();
      await budgetSummaryHandler({ method: 'GET', headers: {} }, getRes);
      assert.equal(getRes.statusCode, 405);

      const malformedRes = createMockRes();
      await budgetSummaryHandler(
        createStreamReq({ method: 'POST', body: '{bad-json' }),
        malformedRes,
      );
      assert.equal(malformedRes.statusCode, 400);
      assert.equal(malformedRes.json().error, 'INVALID_JSON');

      const invalidPayloads = [
        { year: 1999, month: 1, budgets: [], spentByCategoryId: {} },
        { year: 2026, month: 13, budgets: [], spentByCategoryId: {} },
        { year: 2026, month: 1, totalBudgetOverride: -1, budgets: [], spentByCategoryId: {} },
        { year: 2026, month: 1, budgets: 'not-array', spentByCategoryId: {} },
        {
          year: 2026,
          month: 1,
          budgets: [{ categoryId: '', amount: 100, month: 1, year: 2026 }],
          spentByCategoryId: {},
        },
        {
          year: 2026,
          month: 1,
          budgets: [{ categoryId: 'food', amount: -5, month: 1, year: 2026 }],
          spentByCategoryId: {},
        },
        { year: 2026, month: 1, budgets: [], spentByCategoryId: { food: -10 } },
        { year: 2026, month: 1, budgets: [], spentByCategoryId: {}, categoryNames: { food: 123 } },
      ];

      for (const payload of invalidPayloads) {
        const res = createMockRes();
        await budgetSummaryHandler(createStreamReq({ method: 'POST', body: payload }), res);
        assert.equal(res.statusCode, 400);
        assert.equal(res.json().ok, false);
        assert.equal(res.json().error, 'INVALID_INPUT');
      }
    });
  });

  describe('POST /api/ocr-receipt', () => {
    it('fails closed with 503 OCR_NOT_CONFIGURED when either key is missing', async () => {
      const resNone = createMockRes();
      await ocrReceiptHandler(createStreamReq({ method: 'POST', body: {} }), resNone);
      assert.equal(resNone.statusCode, 503);
      assert.equal(resNone.json().error, 'OCR_NOT_CONFIGURED');

      process.env.GEMINI_API_KEY = 'test-gemini-key';
      const resNoFirebase = createMockRes();
      await ocrReceiptHandler(createStreamReq({ method: 'POST', body: {} }), resNoFirebase);
      assert.equal(resNoFirebase.statusCode, 503);
      assert.equal(resNoFirebase.json().error, 'OCR_NOT_CONFIGURED');

      delete process.env.GEMINI_API_KEY;
      process.env.FIREBASE_WEB_API_KEY = 'test-firebase-web-key';
      const resNoGemini = createMockRes();
      await ocrReceiptHandler(createStreamReq({ method: 'POST', body: {} }), resNoGemini);
      assert.equal(resNoGemini.statusCode, 503);
      assert.equal(resNoGemini.json().error, 'OCR_NOT_CONFIGURED');
    });

    it('rejects GET with 405 and missing/invalid Bearer token with 401', async () => {
      const getRes = createMockRes();
      await ocrReceiptHandler({ method: 'GET', headers: {} }, getRes);
      assert.equal(getRes.statusCode, 405);

      process.env.GEMINI_API_KEY = 'test-gemini-key';
      process.env.FIREBASE_WEB_API_KEY = 'test-firebase-web-key';

      const noAuthRes = createMockRes();
      await ocrReceiptHandler(createStreamReq({ method: 'POST', body: {} }), noAuthRes);
      assert.equal(noAuthRes.statusCode, 401);
      assert.equal(noAuthRes.json().error, 'UNAUTHORIZED');

      globalThis.fetch = async (url) => {
        assert.match(String(url), /identitytoolkit\.googleapis\.com\/v1\/accounts:lookup/);
        return new Response(JSON.stringify({ error: { message: 'INVALID_ID_TOKEN' } }), {
          status: 400,
          headers: { 'content-type': 'application/json' },
        });
      };

      const badTokenRes = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer invalid-token' },
          body: { imageBase64: 'YWJj', mimeType: 'image/jpeg' },
        }),
        badTokenRes,
      );
      assert.equal(badTokenRes.statusCode, 401);
      assert.equal(badTokenRes.json().error, 'UNAUTHORIZED');
    });

    it('validates mimeType and imageBase64 with 400 after auth succeeds', async () => {
      process.env.GEMINI_API_KEY = 'test-gemini-key';
      process.env.FIREBASE_WEB_API_KEY = 'test-firebase-web-key';

      globalThis.fetch = async () =>
        new Response(JSON.stringify({ users: [{ localId: 'user-123' }] }), {
          status: 200,
          headers: { 'content-type': 'application/json' },
        });

      const badMimeRes = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer valid-token' },
          body: { imageBase64: 'YWJj', mimeType: 'image/gif' },
        }),
        badMimeRes,
      );
      assert.equal(badMimeRes.statusCode, 400);
      assert.equal(badMimeRes.json().error, 'INVALID_INPUT');

      const emptyImgRes = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer valid-token' },
          body: { imageBase64: '   ', mimeType: 'image/png' },
        }),
        emptyImgRes,
      );
      assert.equal(emptyImgRes.statusCode, 400);
      assert.equal(emptyImgRes.json().error, 'INVALID_INPUT');
    });

    it('returns 200 with parsed receipt result on valid Identity Toolkit + Gemini response', async () => {
      process.env.GEMINI_API_KEY = 'test-gemini-secret-key';
      process.env.FIREBASE_WEB_API_KEY = 'test-firebase-web-key';
      process.env.GEMINI_MODEL = 'gemini-2.5-flash';

      const fetchCalls = [];
      globalThis.fetch = async (url, init) => {
        fetchCalls.push({ url: String(url), init });
        if (String(url).includes('identitytoolkit.googleapis.com')) {
          return new Response(JSON.stringify({ users: [{ localId: 'uid-1' }] }), {
            status: 200,
            headers: { 'content-type': 'application/json' },
          });
        }
        assert.equal(init.headers['x-goog-api-key'], 'test-gemini-secret-key');
        return new Response(
          JSON.stringify({
            candidates: [
              {
                content: {
                  parts: [
                    {
                      text: '```json\n{"amount":"125.000đ","title":"Highlands Coffee","date":"2026-12-15","categoryName":"Ăn","note":"Cà phê sữa"}\n```',
                    },
                  ],
                },
              },
            ],
          }),
          { status: 200, headers: { 'content-type': 'application/json' } },
        );
      };

      const res = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer valid-firebase-jwt' },
          body: {
            imageBase64: 'YWJjZA==',
            mimeType: 'image/jpeg',
            availableCategories: ['Ăn', 'Mua sắm'],
          },
        }),
        res,
      );

      assert.equal(res.statusCode, 200);
      assert.equal(fetchCalls.length, 2);
      assert.deepEqual(res.json(), {
        ok: true,
        result: {
          amount: 125000,
          title: 'Highlands Coffee',
          date: '2026-12-15',
          categoryName: 'Ăn',
          note: 'Cà phê sữa',
        },
      });
    });

    it('returns safe 502/504 errors on upstream Gemini failure or timeout without leaking keys', async () => {
      process.env.GEMINI_API_KEY = 'super-secret-gemini-key-999';
      process.env.FIREBASE_WEB_API_KEY = 'super-secret-firebase-key-888';

      // 502 when Gemini returns HTTP 500
      globalThis.fetch = async (url) => {
        if (String(url).includes('identitytoolkit.googleapis.com')) {
          return new Response(JSON.stringify({ users: [{ localId: 'uid-1' }] }), { status: 200 });
        }
        return new Response('Upstream error super-secret-gemini-key-999', { status: 500 });
      };

      const errRes = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer valid-jwt' },
          body: { imageBase64: 'YWJj', mimeType: 'image/webp' },
        }),
        errRes,
      );
      assert.equal(errRes.statusCode, 502);
      assert.equal(errRes.json().error, 'UPSTREAM_ERROR');
      assert.equal(errRes.bodyText.includes('super-secret-gemini-key-999'), false);
      assert.equal(errRes.bodyText.includes('super-secret-firebase-key-888'), false);

      // 504 when Gemini times out (AbortError)
      globalThis.fetch = async (url) => {
        if (String(url).includes('identitytoolkit.googleapis.com')) {
          return new Response(JSON.stringify({ users: [{ localId: 'uid-1' }] }), { status: 200 });
        }
        const abortErr = new Error('The operation was aborted');
        abortErr.name = 'AbortError';
        throw abortErr;
      };

      const timeoutRes = createMockRes();
      await ocrReceiptHandler(
        createStreamReq({
          method: 'POST',
          headers: { authorization: 'Bearer valid-jwt' },
          body: { imageBase64: 'YWJj', mimeType: 'image/jpeg' },
        }),
        timeoutRes,
      );
      assert.equal(timeoutRes.statusCode, 504);
      assert.equal(timeoutRes.json().error, 'UPSTREAM_TIMEOUT');
      assert.equal(timeoutRes.bodyText.includes('super-secret-gemini-key-999'), false);
    });
  });
});
