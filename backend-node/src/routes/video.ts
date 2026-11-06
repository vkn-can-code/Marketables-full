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

    // Subscription logic check (Admins bypass entirely)
    if (!video.isFree && user.role !== 'ADMIN' && user.role !== 'SUPERADMIN') {
      const now = new Date();

      // Check 1: Global premium flag
      const userRecord = await prisma.user.findUnique({
        where: { id: user.id as string },
        select: { isPremium: true, premiumExpiry: true }
      });
      const isPremiumValid = userRecord?.isPremium === true &&
        (!userRecord.premiumExpiry || new Date(userRecord.premiumExpiry) > now);

      if (!isPremiumValid) {
        // Check 2: Per-program active subscription
        const activeSub = await prisma.programSubscription.findFirst({
          where: {
            userId: user.id as string,
            programId: video.module.program.id,
            status: 'ACTIVE',
            endDate: { gte: now }
          },
          orderBy: { endDate: 'desc' }
        });

        if (!activeSub) {
          console.error(`[VIDEO BLOCK] userId=${user.id} progId=${video.module.program.id} isPremium=${userRecord?.isPremium} premiumExpiry=${userRecord?.premiumExpiry}`);
          res.status(403).json({ 
            error: 'Your access to this program has expired or is not active. Contact your administrator.', 
            upgradeRequired: true 
          });
          return;
        }
      }
    }

    // Check validity duration expiration for students
    if (user.role !== 'ADMIN' && user.role !== 'SUPERADMIN') {
      const durationDays = video.module?.program?.accessDays || 30;
      const baseTime = video.scheduledDate ? new Date(video.scheduledDate).getTime() : new Date(video.module?.program?.createdAt).getTime();
      const expiryTime = baseTime + (durationDays * 24 * 60 * 60 * 1000);
      if (Date.now() > expiryTime || !video.isPublished) {
        res.status(403).json({ error: 'This video has expired and is no longer available.' });
        return;
      }
    }

    let token = '';
    let streamUrl = '';

    if (video.videoType === 'YOUTUBE' || video.videoUrlOrId.includes('youtu')) {
      streamUrl = video.videoUrlOrId;
    } else {
      const BUNNY_PULL_ZONE = process.env.BUNNY_PULL_ZONE || 'vz-8f03aada-4d7.b-cdn.net';
      const BUNNY_TOKEN_KEY = process.env.BUNNY_TOKEN_KEY;
      
      if (BUNNY_TOKEN_KEY) {
        // Generate Token Auth Signature if key is provided
        const crypto = require('crypto');
        const expires = Math.floor(Date.now() / 1000) + (2 * 60 * 60); // 2 hours
        // For Bunny Iframe player, we token auth the embed URL
        const BUNNY_LIBRARY_ID = process.env.BUNNY_LIBRARY_ID || '768249';
        const signatureStr = BUNNY_TOKEN_KEY + video.videoUrlOrId + expires;
        const hash = crypto.createHash('sha256').update(signatureStr).digest('hex'); // hex for iframe token auth
        streamUrl = `https://iframe.mediadelivery.net/embed/${BUNNY_LIBRARY_ID}/${video.videoUrlOrId}?token=${hash}&expires=${expires}&autoplay=true`;
      } else {
        const BUNNY_LIBRARY_ID = process.env.BUNNY_LIBRARY_ID || '768249';
        streamUrl = `https://iframe.mediadelivery.net/embed/${BUNNY_LIBRARY_ID}/${video.videoUrlOrId}?autoplay=true`;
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
    const { title, videoUrlOrId, videoType, isFree, moduleId, scheduledDate, orderIndex } = req.body;
    
    let targetOrderIndex = orderIndex;
    if (targetOrderIndex === undefined || targetOrderIndex === null) {
      const existingVideos = await prisma.video.findMany({
        where: { moduleId },
        select: { orderIndex: true }
      });
      const maxOrder = existingVideos.reduce((max, v) => Math.max(max, v.orderIndex), -1);
      targetOrderIndex = maxOrder + 1;
    }

    const video = await prisma.video.create({
      data: {
        title,
        videoUrlOrId,
        videoType: videoType || 'BUNNY',
        isFree: isFree || false,
        moduleId,
        scheduledDate: scheduledDate ? new Date(scheduledDate) : null,
        orderIndex: targetOrderIndex
      }
    });

    res.json({ message: 'Video uploaded successfully', video });
  } catch (error) {
    console.error('Video upload error:', error);
    res.status(500).json({ error: 'Failed to upload video' });
  }
});

// Update Video Progress
router.post('/:id/progress', authenticateJWT, async (req: AuthenticatedRequest, res: Response) => {
  try {
    const videoId = req.params.id as string;
    const userId = req.user?.id as string;
    const { isCompleted, watchPercent } = req.body;

    if (!userId) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    const progress = await prisma.userProgress.upsert({
      where: {
        userId_videoId: {
          userId,
          videoId
        }
      },
      update: {
        isCompleted: isCompleted !== undefined ? isCompleted : undefined,
        watchPercent: watchPercent !== undefined ? watchPercent : undefined
      },
      create: {
        userId,
        videoId,
        isCompleted: isCompleted || false,
        watchPercent: watchPercent || 0.0
      }
    });

    res.json({ success: true, progress });
  } catch (error) {
    console.error('Failed to update progress:', error);
    res.status(500).json({ error: 'Failed to update progress' });
  }
});

export default router;
