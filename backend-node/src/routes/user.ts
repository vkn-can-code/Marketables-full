import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, AuthenticatedRequest } from '../middleware/auth';

const router = Router();

// Apply authentication to all user routes
router.use(authenticateJWT);

// GET /api/user/analytics
// Returns analytics for the student dashboard
router.get('/analytics', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const userId = req.user!.id;

    // 1. Fetch User details for total screen time
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { totalScreenTimeSec: true }
    });

    if (!user) {
      res.status(404).json({ error: 'User not found' });
      return;
    }

    // 2. Videos Watched vs Total Available
    const totalVideosAvailable = await prisma.video.count();
    const totalVideosWatched = await prisma.userProgress.count({
      where: { userId, isCompleted: true }
    });

    // 3. Quizzes taken and scores
    const quizAttempts = await prisma.quizAttempt.findMany({
      where: { userId },
      include: { quiz: true }
    });
    
    const totalQuizzesAvailable = await prisma.quiz.count();

    res.json({
      totalScreenTimeSec: user.totalScreenTimeSec,
      videoProgress: {
        watched: totalVideosWatched,
        total: totalVideosAvailable
      },
      quizzes: {
        attempts: quizAttempts.map(qa => ({
          quizTitle: qa.quiz.title,
          score: qa.score,
          date: qa.createdAt
        })),
        totalAvailable: totalQuizzesAvailable
      }
    });
  } catch (error) {
    console.error('Analytics error:', error);
    res.status(500).json({ error: 'Failed to fetch user analytics' });
  }
});

// POST /api/user/screentime
// Receives heartbeat from Flutter app to increment screen time
router.post('/screentime', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const userId = req.user!.id;
    const { incrementSec } = req.body;

    if (!incrementSec || typeof incrementSec !== 'number') {
      res.status(400).json({ error: 'Invalid increment value' });
      return;
    }

    // Optional: Add basic server-side validation to prevent tampering
    // e.g., if incrementSec > 120 (2 minutes), reject it as tampering
    if (incrementSec > 300) {
      res.status(400).json({ error: 'Tampering detected: increment too large' });
      return;
    }

    await prisma.user.update({
      where: { id: userId },
      data: {
        totalScreenTimeSec: {
          increment: incrementSec
        }
      }
    });

    res.json({ success: true });
  } catch (error) {
    console.error('Screentime error:', error);
    res.status(500).json({ error: 'Failed to update screen time' });
  }
});

// GET /api/user/profile
// Returns user details for profile screen
router.get('/profile', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user!.id },
      select: { fullName: true, email: true, phoneNumber: true, isPremium: true, premiumExpiry: true }
    });
    if (!user) {
      res.status(404).json({ error: 'User not found' });
      return;
    }
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch profile' });
  }
});

// PUT /api/user/profile
// Updates user details
router.put('/profile', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const { fullName, email, phoneNumber } = req.body;
    const user = await prisma.user.update({
      where: { id: req.user!.id },
      data: { fullName, email, phoneNumber }
    });
    res.json({ success: true, user: { fullName: user.fullName, email: user.email, phoneNumber: user.phoneNumber } });
  } catch (error) {
    res.status(500).json({ error: 'Failed to update profile' });
  }
});

// GET /api/user/bookmarks
// Returns user's bookmarks
router.get('/bookmarks', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const bookmarks = await prisma.bookmark.findMany({
      where: { userId: req.user!.id },
      include: { video: true },
      orderBy: { createdAt: 'desc' }
    });
    res.json(bookmarks);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch bookmarks' });
  }
});

// GET /api/user/payments
// Returns user's subscriptions
router.get('/payments', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const subscriptions = await prisma.subscription.findMany({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' }
    });
    res.json(subscriptions);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch payments' });
  }
});

export default router;
