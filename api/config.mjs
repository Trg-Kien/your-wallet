import { handleCorsAndMethod, sendJson } from './_lib/http.mjs';

export default async function handler(req, res) {
  const { handled } = handleCorsAndMethod(req, res, ['GET']);
  if (handled) return;

  const apiOcrProxy = Boolean(
    process.env.GEMINI_API_KEY?.trim() && process.env.FIREBASE_WEB_API_KEY?.trim(),
  );

  sendJson(res, 200, {
    ok: true,
    appName: 'Your Wallet',
    environment: process.env.APP_ENV?.trim() || process.env.VERCEL_ENV?.trim() || 'production',
    firebase: {
      projectId: process.env.FIREBASE_PROJECT_ID?.trim() || '',
      authDomain: process.env.FIREBASE_AUTH_DOMAIN?.trim() || '',
      storageBucket: process.env.FIREBASE_STORAGE_BUCKET?.trim() || '',
    },
    features: {
      apiBudgetSummary: true,
      apiOcrProxy,
    },
  });
}
