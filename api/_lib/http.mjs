export class HttpError extends Error {
  constructor(statusCode, error, message) {
    super(message);
    this.name = 'HttpError';
    this.statusCode = statusCode;
    this.error = error;
  }
}

export function isPlainObject(value) {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    return false;
  }
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

export function setCommonHeaders(req, res, allowedMethods = ['GET', 'POST', 'OPTIONS']) {
  const configuredOrigin = process.env.ALLOWED_ORIGIN?.trim();
  const allowOrigin = configuredOrigin && configuredOrigin.length > 0 ? configuredOrigin : '*';

  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.setHeader('Access-Control-Allow-Origin', allowOrigin);
  res.setHeader('Access-Control-Allow-Methods', allowedMethods.join(', '));
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  if (allowOrigin !== '*') {
    res.setHeader('Vary', 'Origin');
  }
}

export function sendJson(res, statusCode, payload) {
  res.statusCode = statusCode;
  res.end(JSON.stringify(payload));
}

export function sendError(res, statusCode, error, message) {
  sendJson(res, statusCode, {
    ok: false,
    error,
    message,
  });
}

export function handleCorsAndMethod(req, res, allowedMethods) {
  const headerMethods = Array.from(new Set([...allowedMethods, 'OPTIONS']));
  setCommonHeaders(req, res, headerMethods);

  const method = String(req?.method || 'GET').toUpperCase();
  if (method === 'OPTIONS') {
    res.statusCode = 204;
    res.end();
    return { handled: true, method };
  }

  if (!allowedMethods.includes(method)) {
    sendError(res, 405, 'METHOD_NOT_ALLOWED', `Method ${method} is not allowed.`);
    return { handled: true, method };
  }

  return { handled: false, method };
}

function parseJsonObjectText(rawText) {
  if (typeof rawText !== 'string' || rawText.trim().length === 0) {
    throw new HttpError(400, 'INVALID_JSON', 'Request body must be valid JSON.');
  }

  let parsed;
  try {
    parsed = JSON.parse(rawText);
  } catch {
    throw new HttpError(400, 'INVALID_JSON', 'Malformed JSON request body.');
  }

  if (!isPlainObject(parsed)) {
    throw new HttpError(400, 'INVALID_INPUT', 'Request body must be a JSON object.');
  }

  return parsed;
}

export async function readJsonBody(req, { maxBytes }) {
  const contentLengthHeader = req?.headers?.['content-length'] ?? req?.headers?.['Content-Length'];
  if (contentLengthHeader !== undefined) {
    const contentLength = Number(contentLengthHeader);
    if (Number.isFinite(contentLength) && contentLength > maxBytes) {
      throw new HttpError(
        413,
        'PAYLOAD_TOO_LARGE',
        `Request body exceeds maximum size of ${maxBytes} bytes.`,
      );
    }
  }

  if (req && req.body !== undefined) {
    if (Buffer.isBuffer(req.body)) {
      if (req.body.length > maxBytes) {
        throw new HttpError(
          413,
          'PAYLOAD_TOO_LARGE',
          `Request body exceeds maximum size of ${maxBytes} bytes.`,
        );
      }
      return parseJsonObjectText(req.body.toString('utf8'));
    }

    if (typeof req.body === 'string') {
      if (Buffer.byteLength(req.body, 'utf8') > maxBytes) {
        throw new HttpError(
          413,
          'PAYLOAD_TOO_LARGE',
          `Request body exceeds maximum size of ${maxBytes} bytes.`,
        );
      }
      return parseJsonObjectText(req.body);
    }

    if (isPlainObject(req.body)) {
      const serializedBytes = Buffer.byteLength(JSON.stringify(req.body), 'utf8');
      if (serializedBytes > maxBytes) {
        throw new HttpError(
          413,
          'PAYLOAD_TOO_LARGE',
          `Request body exceeds maximum size of ${maxBytes} bytes.`,
        );
      }
      return req.body;
    }

    throw new HttpError(400, 'INVALID_INPUT', 'Request body must be a JSON object.');
  }

  if (req && typeof req.on === 'function') {
    const rawText = await new Promise((resolve, reject) => {
      const chunks = [];
      let totalBytes = 0;
      let settled = false;

      const fail = (err) => {
        if (settled) return;
        settled = true;
        reject(err);
      };

      req.on('data', (chunk) => {
        if (settled) return;
        const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(String(chunk), 'utf8');
        totalBytes += buf.length;
        if (totalBytes > maxBytes) {
          if (typeof req.destroy === 'function') {
            req.destroy();
          }
          fail(
            new HttpError(
              413,
              'PAYLOAD_TOO_LARGE',
              `Request body exceeds maximum size of ${maxBytes} bytes.`,
            ),
          );
          return;
        }
        chunks.push(buf);
      });

      req.on('end', () => {
        if (settled) return;
        settled = true;
        resolve(Buffer.concat(chunks).toString('utf8'));
      });

      req.on('error', () => {
        fail(new HttpError(400, 'INVALID_JSON', 'Failed to read request body.'));
      });
    });

    return parseJsonObjectText(rawText);
  }

  if (req && typeof req[Symbol.asyncIterator] === 'function') {
    const chunks = [];
    let totalBytes = 0;
    for await (const chunk of req) {
      const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(String(chunk), 'utf8');
      totalBytes += buf.length;
      if (totalBytes > maxBytes) {
        throw new HttpError(
          413,
          'PAYLOAD_TOO_LARGE',
          `Request body exceeds maximum size of ${maxBytes} bytes.`,
        );
      }
      chunks.push(buf);
    }
    return parseJsonObjectText(Buffer.concat(chunks).toString('utf8'));
  }

  throw new HttpError(400, 'INVALID_JSON', 'Request body must be valid JSON.');
}
