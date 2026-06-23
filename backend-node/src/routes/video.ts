import { Router, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';

const router = Router();

const CF_ACCOUNT_ID = process.env.CF_ACCOUNT_ID || 'dummy_account';
const CF_JWK_KEY_ID = process.env.CF_JWK_KEY_ID || 'dummy_key_id';
const CF_JWK_PEM = process.env.CF_JWK_PEM || 'dummy_pem'; // The private key in PEM format

router.get('/:videoId/stream-token', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = req.user!;
    const { videoId } = req.params;

    const video = await prisma.video.findUnique({
      where: { id: videoId },
      include: { module: { include: { course: true } } }
    });

    if (!video) {
      res.status(404).json({ error: 'Video not found' });
      return;
    }

    // Freemium logic check
    if (!video.isFree && !user.isPremium) {
      res.status(403).json({ 
        error: 'Premium upgrade required', 
        upgradeRequired: true 
      });
      return;
    }

    // Generate short-lived (e.g. 2 hours) Cloudflare Stream signed JWT
    // The payload for Cloudflare Stream requires `sub` to be the video ID and `kid` in the header
    const token = jwt.sign(
      {
        sub: video.videoUrlOrId,
        exp: Math.floor(Date.now() / 1000) + (2 * 60 * 60), // 2 hours
        // Optional: restrict to specific IP or origin here using `accessRules`
        accessRules: [
          {
            type: 'any',
            action: 'allow'
          }
        ]
      },
      CF_JWK_PEM,
      {
        algorithm: 'RS256',
        keyid: CF_JWK_KEY_ID
      }
    );

    res.json({ 
      token,
      streamUrl: `https://customer-${CF_ACCOUNT_ID}.cloudflarestream.com/${token}/manifest/video.m3u8`
    });

  } catch (error) {
    console.error('Video token generation error:', error);
    res.status(500).json({ error: 'Failed to generate secure stream token' });
  }
});

// Upload a Video (Faculty/Admin)
router.post('/', authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN', 'FACULTY'), async (req: AuthenticatedRequest, res: Response) => {
  try {
    const { title, videoUrlOrId, videoType, isFree, moduleId, scheduledDate } = req.body;
    
    const video = await prisma.video.create({
      data: {
        title,
        videoUrlOrId,
        videoType: videoType || 'CLOUDFLARE',
        isFree: isFree || false,
        moduleId,
        scheduledDate: scheduledDate ? new Date(scheduledDate) : null,
        orderIndex: 0 // In auto-generated timelines, orderIndex might be ignored, but we'll default it to 0
      }
    });

    res.json({ message: 'Video uploaded successfully', video });
  } catch (error) {
    console.error('Video upload error:', error);
    res.status(500).json({ error: 'Failed to upload video' });
  }
});

export default router;
