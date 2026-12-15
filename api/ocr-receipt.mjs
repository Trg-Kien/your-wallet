import {
  HttpError,
  handleCorsAndMethod,
  isPlainObject,
  readJsonBody,
  sendError,
  sendJson,
} from './_lib/http.mjs';

const MAX_BODY_BYTES = 6 * 1024 * 1024;
const ALLOWED_MIME_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp']);
const AUTH_TIMEOUT_MS = 5000;
const GEMINI_TIMEOUT_MS = 12000;

function extractBearerToken(req) {
  const raw = req?.headers?.authorization ?? req?.headers?.Authorization;
  if (typeof raw !== 'string') return null;
  const match = /^Bearer\s+(.+)$/i.exec(raw.trim());
  if (!match) return null;
  const token = match[1].trim();
  return token.length > 0 ? token : null;
}

function isAbortOrTimeout(err) {
  return (
    err?.name === 'AbortError' ||
    err?.name === 'TimeoutError' ||
    err?.code === 'ABORT_ERR'
  );
}

async function verifyFirebaseIdToken(idToken, firebaseWebApiKey) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), AUTH_TIMEOUT_MS);

  try {
    const url = `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(firebaseWebApiKey)}`;
    const response = await globalThis.fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken }),
      signal: controller.signal,
    });

    if (!response.ok) {
      throw new HttpError(401, 'UNAUTHORIZED', 'Invalid or expired Firebase ID token.');
    }

    const payload = await response.json().catch(() => null);
    if (!isPlainObject(payload) || !Array.isArray(payload.users) || payload.users.length === 0) {
      throw new HttpError(401, 'UNAUTHORIZED', 'Invalid or expired Firebase ID token.');
    }

    return payload.users[0];
  } catch (err) {
    if (err instanceof HttpError) throw err;
    if (isAbortOrTimeout(err)) {
      throw new HttpError(504, 'UPSTREAM_TIMEOUT', 'Token verification timed out.');
    }
    throw new HttpError(502, 'UPSTREAM_ERROR', 'Unable to verify authentication token.');
  } finally {
    clearTimeout(timer);
  }
}

function stripMarkdownJsonFence(text) {
  let result = String(text).trim();
  if (result.startsWith('```')) {
    const firstNewline = result.indexOf('\n');
    if (firstNewline !== -1) {
      result = result.slice(firstNewline + 1);
    }
    if (result.endsWith('```')) {
      result = result.slice(0, -3);
    }
  }
  return result.trim();
}

function cleanString(value) {
  if (typeof value !== 'string') return null;
  const trimmed = value.trim();
  if (!trimmed || trimmed.toLowerCase() === 'null') return null;
  return trimmed;
}

function parseAmount(value) {
  if (value === null || value === undefined) return null;
  if (typeof value === 'number') {
    if (!Number.isFinite(value)) return null;
    const rounded = Math.round(value);
    return rounded > 0 ? rounded : null;
  }
  if (typeof value === 'string') {
    const digitsOnly = value.replace(/[^0-9]/g, '');
    if (!digitsOnly) return null;
    const parsed = Number.parseInt(digitsOnly, 10);
    return Number.isSafeInteger(parsed) && parsed > 0 ? parsed : null;
  }
  return null;
}

function parseDateString(value) {
  if (typeof value !== 'string' || value.trim().length === 0) return null;
  const trimmed = value.trim();
  const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(trimmed);
  if (!match) return null;

  const year = Number.parseInt(match[1], 10);
  const month = Number.parseInt(match[2], 10);
  const day = Number.parseInt(match[3], 10);
  const maxYear = new Date().getUTCFullYear() + 1;

  if (year < 2000 || year > maxYear || month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }

  const check = new Date(Date.UTC(year, month - 1, day));
  if (
    check.getUTCFullYear() !== year ||
    check.getUTCMonth() !== month - 1 ||
    check.getUTCDate() !== day
  ) {
    return null;
  }

  return `${match[1]}-${match[2]}-${match[3]}`;
}

function parseGeminiReceiptText(rawText) {
  const cleaned = stripMarkdownJsonFence(rawText);
  if (!cleaned) {
    throw new HttpError(502, 'INVALID_OCR_RESPONSE', 'OCR upstream returned an empty response.');
  }

  let decoded;
  try {
    decoded = JSON.parse(cleaned);
  } catch {
    throw new HttpError(502, 'INVALID_OCR_RESPONSE', 'OCR upstream returned malformed JSON.');
  }

  if (!isPlainObject(decoded)) {
    throw new HttpError(502, 'INVALID_OCR_RESPONSE', 'OCR upstream returned unexpected format.');
  }

  const result = {
    amount: parseAmount(decoded.amount),
    title: cleanString(decoded.title),
    date: parseDateString(decoded.date),
    categoryName: cleanString(decoded.categoryName),
    note: cleanString(decoded.note),
  };

  const hasUsefulData =
    (result.amount !== null && result.amount > 0) ||
    (result.title !== null && result.title.length > 0);

  if (!hasUsefulData) {
    throw new HttpError(
      502,
      'INVALID_OCR_RESPONSE',
      'Could not extract amount or title from receipt image.',
    );
  }

  return result;
}

function validateOcrInput(body) {
  if (typeof body.mimeType !== 'string' || !ALLOWED_MIME_TYPES.has(body.mimeType)) {
    throw new HttpError(
      400,
      'INVALID_INPUT',
      'mimeType must be one of image/jpeg, image/png, or image/webp.',
    );
  }

  if (typeof body.imageBase64 !== 'string' || body.imageBase64.trim().length === 0) {
    throw new HttpError(400, 'INVALID_INPUT', 'imageBase64 must be a non-empty base64 string.');
  }

  let availableCategories = [];
  if (body.availableCategories !== undefined) {
    if (!Array.isArray(body.availableCategories)) {
      throw new HttpError(400, 'INVALID_INPUT', 'availableCategories must be an array of strings.');
    }
    for (let i = 0; i < body.availableCategories.length; i += 1) {
      if (typeof body.availableCategories[i] !== 'string') {
        throw new HttpError(
          400,
          'INVALID_INPUT',
          `availableCategories[${i}] must be a string.`,
        );
      }
    }
    availableCategories = body.availableCategories
      .map((item) => item.trim())
      .filter((item) => item.length > 0);
  }

  return {
    imageBase64: body.imageBase64.trim(),
    mimeType: body.mimeType,
    availableCategories,
  };
}

function buildReceiptPrompt(availableCategories) {
  const categoriesText =
    availableCategories.length === 0
      ? 'Không có danh sách cố định'
      : availableCategories.join(', ');

  return [
    'Bạn là trợ lý OCR đọc hóa đơn chi tiêu tiếng Việt/tiếng Anh.',
    'Hãy phân tích hình ảnh hóa đơn và trả về DUY NHẤT một đối tượng JSON hợp lệ (không thêm giải thích) theo cấu trúc sau:',
    '{',
    '  "amount": <số nguyên tổng tiền thanh toán cuối cùng theo VNĐ, ví dụ 125000, hoặc null nếu không rõ>,',
    '  "title": "<tên cửa hàng hoặc mô tả ngắn gọn món chính bằng tiếng Việt, tối đa 40 ký tự, hoặc null>",',
    '  "date": "<ngày trên hóa đơn định dạng YYYY-MM-DD, hoặc null nếu không có>",',
    '  "categoryName": "<chọn 1 tên khớp nhất từ danh sách: [' + categoriesText + '], hoặc null nếu không khớp>",',
    '  "note": "<tóm tắt ngắn các món chính nếu có, tối đa 80 ký tự, hoặc null>"',
    '}',
    'Quy tắc:',
    '- Nếu hóa đơn dùng dấu chấm/phẩy phân cách hàng nghìn (ví dụ 55.000đ hoặc 55,000 VND), hãy quy đổi thành số nguyên 55000.',
    '- Ưu tiên tổng tiền phải trả (Tổng cộng / Total / Thành tiền / Khách phải trả) thay vì tiền khách đưa hoặc tiền thừa.',
  ].join('\n');
}

async function callGeminiOcr({ imageBase64, mimeType, availableCategories, geminiApiKey, model }) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), GEMINI_TIMEOUT_MS);

  try {
    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
    const response = await globalThis.fetch(endpoint, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': geminiApiKey,
      },
      body: JSON.stringify({
        contents: [
          {
            parts: [
              { text: buildReceiptPrompt(availableCategories) },
              {
                inlineData: {
                  mimeType,
                  data: imageBase64,
                },
              },
            ],
          },
        ],
        generationConfig: {
          temperature: 0.1,
          maxOutputTokens: 256,
          responseMimeType: 'application/json',
        },
      }),
      signal: controller.signal,
    });

    if (!response.ok) {
      throw new HttpError(502, 'UPSTREAM_ERROR', 'OCR upstream service returned an error.');
    }

    const payload = await response.json().catch(() => null);
    const rawText = payload?.candidates?.[0]?.content?.parts?.[0]?.text;
    if (typeof rawText !== 'string' || rawText.trim().length === 0) {
      throw new HttpError(
        502,
        'INVALID_OCR_RESPONSE',
        'OCR upstream returned an empty candidate response.',
      );
    }

    return parseGeminiReceiptText(rawText);
  } catch (err) {
    if (err instanceof HttpError) throw err;
    if (isAbortOrTimeout(err)) {
      throw new HttpError(504, 'UPSTREAM_TIMEOUT', 'OCR upstream request timed out.');
    }
    throw new HttpError(502, 'UPSTREAM_ERROR', 'Failed to communicate with OCR upstream service.');
  } finally {
    clearTimeout(timer);
  }
}

export default async function handler(req, res) {
  const { handled } = handleCorsAndMethod(req, res, ['POST']);
  if (handled) return;

  try {
    const geminiApiKey = process.env.GEMINI_API_KEY?.trim() || '';
    const firebaseWebApiKey = process.env.FIREBASE_WEB_API_KEY?.trim() || '';

    if (!geminiApiKey || !firebaseWebApiKey) {
      throw new HttpError(
        503,
        'OCR_NOT_CONFIGURED',
        'Server-side receipt OCR proxy is not configured.',
      );
    }

    const idToken = extractBearerToken(req);
    if (!idToken) {
      throw new HttpError(401, 'UNAUTHORIZED', 'Missing or invalid Bearer token.');
    }

    await verifyFirebaseIdToken(idToken, firebaseWebApiKey);

    const body = await readJsonBody(req, { maxBytes: MAX_BODY_BYTES });
    const input = validateOcrInput(body);
    const model = process.env.GEMINI_MODEL?.trim() || 'gemini-2.5-flash';

    const result = await callGeminiOcr({
      ...input,
      geminiApiKey,
      model,
    });

    sendJson(res, 200, {
      ok: true,
      result,
    });
  } catch (err) {
    if (err instanceof HttpError) {
      sendError(res, err.statusCode, err.error, err.message);
      return;
    }
    sendError(res, 500, 'INTERNAL_ERROR', 'Unexpected error processing receipt OCR.');
  }
}
