import { handleCorsAndMethod, sendJson } from './_lib/http.mjs';

export default async function handler(req, res) {
  const { handled, method } = handleCorsAndMethod(req, res, ['GET', 'HEAD']);
  if (handled) return;

  if (method === 'HEAD') {
    res.statusCode = 200;
    res.end();
    return;
  }

  const ocrBackendConfigured = Boolean(
    process.env.GEMINI_API_KEY?.trim() && process.env.FIREBASE_WEB_API_KEY?.trim(),
  );

  sendJson(res, 200, {
    ok: true,
    service: 'your-wallet-api',
    version: '1.0.0',
    environment: process.env.APP_ENV?.trim() || process.env.VERCEL_ENV?.trim() || 'production',
    firebaseProjectId: process.env.FIREBASE_PROJECT_ID?.trim() || null,
    ocrBackendConfigured,
    timestamp: new Date().toISOString(),
  });
}
