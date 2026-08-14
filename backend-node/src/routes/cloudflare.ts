import express, { Response } from 'express';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';

const router = express.Router();

// Get these from env variables in a real app, but using the provided ones for now.
const CLOUDFLARE_ACCOUNT_ID = process.env.CLOUDFLARE_ACCOUNT_ID || '3fc15be46dccaf05dbb15b19d2f6d7df';
const CLOUDFLARE_API_TOKEN = process.env.CLOUDFLARE_API_TOKEN || 'cfut_D2AYonteoVf64nij9dSxDCd8x86fsVJBaXSCY7TL8f877ff1';

/**
 * Generate a direct upload URL.
 * Only Admins and Faculty should be able to upload.
 */
router.post('/direct-upload', authenticateJWT, authorizeRoles('ADMIN', 'SUPERADMIN'), async (req: AuthenticatedRequest, res: Response) => {
  try {
    const response = await fetch(`https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID}/stream/direct_upload`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${CLOUDFLARE_API_TOKEN}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        maxDurationSeconds: 36000, // 10 hours max
        creator: req.user?.id,
        requireSignedURLs: true, // Crucial for piracy prevention
      }),
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error('Cloudflare direct_upload error:', errorText);
      res.status(500).json({ error: 'Failed to generate upload URL' });
      return;
    }

    const data = await response.json();
    res.json(data);
  } catch (error) {
    console.error('Error generating direct upload URL:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

/**
 * Generate a signed token to view a video securely.
 * This is used by the client to prove they have access to watch a requireSignedURLs video.
 */
router.post('/sign-url', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  const { videoId } = req.body;
  if (!videoId) {
    res.status(400).json({ error: 'Video ID is required' });
    return;
  }

  // NOTE: In a production environment, you need to generate a JWT using your Cloudflare Stream PEM key.
  // The API Token cannot be used to sign playback URLs. You must use a generated key pair.
  // However, Cloudflare also allows generating tokens via API.
  try {
    const response = await fetch(`https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID}/stream/${videoId}/token`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${CLOUDFLARE_API_TOKEN}`,
        'Content-Type': 'application/json',
      },
      // You can add expiration or specific IP restrictions here
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error('Cloudflare token error:', errorText);
      res.status(500).json({ error: 'Failed to generate signed token' });
      return;
    }

    const data = await response.json();
    res.json({ token: data.result.token });
  } catch (error) {
    console.error('Error generating signed URL:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

export default router;
