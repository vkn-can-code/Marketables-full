import { Router, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';

const router = Router();

const CF_ACCOUNT_ID = process.env.CF_ACCOUNT_ID || '3fc15be46dccaf05dbb15b19d2f6d7df';
const CF_JWK_KEY_ID = process.env.CF_JWK_KEY_ID || 'dummy_key_id';
const CF_JWK_PEM = process.env.CF_JWK_PEM || 'dummy_pem'; // The private key in PEM format

router.get('/:videoId/stream-token', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = req.user!;
    const { videoId } = req.params;

    const video = await prisma.video.findUnique({
      where: { id: videoId as string },
      include: { module: { include: { program: true } } }
    }) as any;

    if (!video) {
      res.status(404).json({ error: 'Video not found' });
      return;
    }

    // Subscription logic check (Admins can bypass)
    if (!video.isFree && user.role !== 'ADMIN' && user.role !== 'SUPERADMIN') {
      const activeSub = await prisma.programSubscription.findFirst({
        where: {
          userId: user.id,
          programId: video.module.program.id,
          status: 'ACTIVE'
        }
      });
      
      const now = new Date();
      if (!activeSub || now < activeSub.startDate || now > activeSub.endDate) {
        res.status(403).json({ 
          error: 'Program subscription required or expired', 
          upgradeRequired: true 
        });
        return;
      }
    }

    let token = '';
    let streamUrl = '';

    if (video.videoType === 'YOUTUBE' || video.videoUrlOrId.includes('youtu')) {
      streamUrl = video.videoUrlOrId;
    } else {
      if (CF_JWK_PEM === 'dummy_pem') {
        // Fallback to unsigned iframe URL if no keys are provided
        streamUrl = `https://iframe.videodelivery.net/${video.videoUrlOrId}`;
      } else {
        // Generate short-lived (e.g. 2 hours) Cloudflare Stream signed JWT
        token = jwt.sign(
          {
            sub: video.videoUrlOrId,
            exp: Math.floor(Date.now() / 1000) + (2 * 60 * 60), // 2 hours
            accessRules: [{ type: 'any', action: 'allow' }]
          },
          CF_JWK_PEM,
          { algorithm: 'RS256', keyid: CF_JWK_KEY_ID }
        );
        streamUrl = `https://iframe.videodelivery.net/${token}`;
      }
    }

    res.json({ 
      token,
      streamUrl,
      videoDetails: {
        title: video.title,
        moduleTitle: video.module.title,
        courseTitle: video.module.program.title,
        programId: video.module.program.id
      }
    });

  } catch (error) {
    console.error('Video token generation error:', error);
    res.status(500).json({ error: 'Failed to generate secure stream token' });
  }
});

// Upload a Video (Faculty/Admin)
router.post('/', authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN'), async (req: AuthenticatedRequest, res: Response) => {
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
