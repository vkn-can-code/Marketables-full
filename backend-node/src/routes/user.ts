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

    // 2. Videos Watched vs Total Available for UNLOCKED programs only
    const activeSubscriptions = await prisma.programSubscription.findMany({
      where: { userId, status: 'ACTIVE' },
      include: {
        program: {
          include: {
            modules: {
              include: {
                videos: true,
                children: { include: { videos: true } }
              }
            }
          }
        }
      }
    });

    const now = new Date();
    let totalVideosAvailable = 0;
    const accessibleVideoIds = new Set<string>();

    activeSubscriptions.forEach(sub => {
      if (now >= sub.startDate && now <= sub.endDate) {
        sub.program.modules.forEach(mod => {
          mod.videos.forEach(v => { totalVideosAvailable++; accessibleVideoIds.add(v.id); });
          mod.children?.forEach(child => {
            child.videos.forEach(v => { totalVideosAvailable++; accessibleVideoIds.add(v.id); });
          });
        });
      }
    });

    const userProgress = await prisma.userProgress.findMany({
      where: { userId, isCompleted: true }
    });

    let totalVideosWatched = 0;
    userProgress.forEach(p => {
      if (accessibleVideoIds.has(p.videoId)) {
        totalVideosWatched++;
      }
    });

    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
    
    const monthlyScreenTimes = await (prisma as any).dailyScreenTime.findMany({
      where: {
        userId,
        date: { gte: startOfMonth }
      },
      select: { timeSec: true }
    });
    
    const monthlyScreenTimeSec = monthlyScreenTimes.reduce((acc: number, curr: any) => acc + curr.timeSec, 0);

    res.json({
      totalScreenTimeSec: user.totalScreenTimeSec,
      monthlyScreenTimeSec: monthlyScreenTimeSec,
      videoProgress: {
        watched: totalVideosWatched,
        total: totalVideosAvailable,
        remaining: totalVideosAvailable - totalVideosWatched,
        completionPercentage: totalVideosAvailable === 0 ? 0 : Math.round((totalVideosWatched / totalVideosAvailable) * 100),
        streak: 0, // Placeholder
        certificates: 0 // Placeholder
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

    // Also track daily screen time
    const today = new Date();
    today.setUTCHours(0, 0, 0, 0); // Truncate to start of day UTC

    await (prisma as any).dailyScreenTime.upsert({
      where: {
        userId_date: {
          userId,
          date: today
        }
      },
      update: {
        timeSec: { increment: incrementSec }
      },
      create: {
        userId,
        date: today,
        timeSec: incrementSec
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
      select: { fullName: true, email: true, phoneNumber: true, isPremium: true, dailyLoginCount: true, weeklyLoginCount: true, lastLoginDate: true, lastLoginWeek: true, role: true }
    });
    if (!user) {
      res.status(404).json({ error: 'User not found' });
      return;
    }
    
    // Check if user has any active subscriptions
    const activeSub = await prisma.programSubscription.findFirst({
      where: {
        userId: req.user!.id,
        status: 'ACTIVE',
        endDate: { gte: new Date() }
      }
    });

    // Compute current login limits usage
    const now = new Date();
    const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const currentWeekStart = new Date(todayStart);
    currentWeekStart.setDate(currentWeekStart.getDate() - currentWeekStart.getDay());
    
    let dailyUsed = (user as any).dailyLoginCount || 0;
    let weeklyUsed = (user as any).weeklyLoginCount || 0;
    
    if (!(user as any).lastLoginDate || (user as any).lastLoginDate < todayStart) dailyUsed = 0;
    if (!(user as any).lastLoginWeek || (user as any).lastLoginWeek < currentWeekStart) weeklyUsed = 0;

    const isAdmin = user.role === 'ADMIN' || user.role === 'SUPERADMIN';
    const loginLimits = {
      dailyLimit: 3,
      weeklyLimit: 5,
      dailyUsed: isAdmin ? 0 : dailyUsed,
      weeklyUsed: isAdmin ? 0 : weeklyUsed,
    };

    res.json({
      ...user,
      isPremium: user.isPremium || activeSub !== null,
      loginLimits
    });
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
      data: { 
        fullName, 
        email: email === '' ? null : email, 
        phoneNumber: phoneNumber === '' ? null : phoneNumber 
      }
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
    const userSubs = await prisma.programSubscription.findMany({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' }
    });
    res.json(userSubs);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch payments' });
  }
});
// GET /api/user/notifications
// Returns user's notifications
router.get('/notifications', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const notifications = await prisma.notification.findMany({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' }
    });
    res.json(notifications);
  } catch (error) {
    console.error('Notifications error:', error);
    res.status(500).json({ error: 'Failed to fetch notifications' });
  }
});

// PUT /api/user/notifications/:id/read
// Marks a specific notification as read
router.put('/notifications/:id/read', async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    
    if (id === 'all') {
      await prisma.notification.updateMany({
        where: { userId: req.user!.id, isRead: false },
        data: { isRead: true }
      });
    } else {
      await prisma.notification.update({
        where: { id: id as string },
        data: { isRead: true }
      });
    }
    
    res.json({ success: true });
  } catch (error) {
    console.error('Mark read error:', error);
    res.status(500).json({ error: 'Failed to mark notification as read' });
  }
});

export default router;
