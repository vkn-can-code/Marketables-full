import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getAppCheck } from 'firebase-admin/app-check';
import { Request, Response, NextFunction } from 'express';
import path from 'path';

// Initialize Firebase Admin (lazy load to avoid errors if file is missing in some environments)
const initFirebase = () => {
  if (getApps().length === 0) {
    try {
      const serviceAccount = require(path.resolve(__dirname, '../../firebase-service-account.json'));
      initializeApp({
        credential: cert(serviceAccount)
      });
    } catch (e) {
      console.error('Firebase Admin initialization error:', e);
    }
  }
};

export const requireAppCheck = async (req: Request, res: Response, next: NextFunction): Promise<void> => {
  initFirebase();

  const appCheckToken = req.header('X-Firebase-AppCheck');

  if (!appCheckToken) {
    // Allow web requests (browsers typically send 'origin' or 'sec-fetch-mode')
    // to bypass App Check since the React web app does not use Firebase App Check.
    if (req.headers.origin || req.headers['sec-fetch-mode']) {
      return next();
    }
    res.status(401).json({ error: 'Unauthorized', message: 'Missing App Check token' });
    return;
  }

  try {
    const appCheckClaims = await getAppCheck().verifyToken(appCheckToken);
    // If verifyToken() succeeds, the request is valid
    next();
  } catch (err) {
    console.error('App Check token verification failed:', err);
    res.status(401).json({ error: 'Unauthorized', message: 'Invalid App Check token' });
    return;
  }
};
