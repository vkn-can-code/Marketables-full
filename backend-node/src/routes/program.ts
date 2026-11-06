import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles } from '../middleware/auth';
import { AuthenticatedRequest } from '../middleware/auth';

const router = Router();

// Create Program (Admin/Faculty)
router.post('/', authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN'), async (req: AuthenticatedRequest, res: Response) => {
  try {
    const { title, monthName, year, description, price, accessDays } = req.body;
    const program = await prisma.program.create({
      data: { title, monthName, year, description, price, accessDays }
    });
    res.json(program);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create program' });
  }
});

// Get all Programs (Student Dashboard & Store)
router.get('/', authenticateJWT, async (req: AuthenticatedRequest, res: Response) => {
  try {
    const user = (req as any).user;
    const userId = user.id;

    // Fetch full user to get premium status
    const fullUser = await prisma.user.findUnique({ where: { id: userId } });
    const isGlobalPremium = fullUser?.isPremium && (!fullUser.premiumExpiry || new Date(fullUser.premiumExpiry) > new Date());

    const programs = await prisma.program.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        modules: {
          include: {
            videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] },
            children: { include: { videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] } } }
          }
        }
      }
    });

    const subscriptions = await prisma.programSubscription.findMany({
      where: { userId },
      orderBy: { endDate: 'desc' }
    });

    const progress = await prisma.userProgress.findMany({
      where: { userId, isCompleted: true }
    });
    const completedVideoIds = new Set(progress.map(p => p.videoId));

    const now = new Date();
    const nowTime = now.getTime();

    const programsWithStatus = programs.map(program => {
      const sub = subscriptions.find(s => s.programId === program.id);
      let hasAccess = false;
      let subscriptionStatus = 'NONE';
      
      if (isGlobalPremium) {
        hasAccess = true;
        subscriptionStatus = 'ACTIVE';
      } else if (sub) {
        if (now >= sub.startDate && now <= sub.endDate) {
          hasAccess = true;
          subscriptionStatus = 'ACTIVE';
        } else if (now > sub.endDate) {
          subscriptionStatus = 'EXPIRED';
        }
      }

      const durationDays = program.accessDays || 30;
      const durationMs = durationDays * 24 * 60 * 60 * 1000;

      const isVideoActive = (vid: any) => {
        if (!vid.isPublished) return false;
        const baseTime = vid.scheduledDate ? new Date(vid.scheduledDate).getTime() : new Date(program.createdAt).getTime();
        return nowTime <= (baseTime + durationMs);
      };

      // Calculate total videos and completed videos (only active videos for students)
      let totalVideos = 0;
      let completedVideos = 0;
      
      program.modules.forEach(mod => {
        mod.videos.forEach(vid => {
          if (isVideoActive(vid)) {
            totalVideos++;
            if (completedVideoIds.has(vid.id)) completedVideos++;
          }
        });
        mod.children?.forEach(child => {
          child.videos.forEach(vid => {
            if (isVideoActive(vid)) {
              totalVideos++;
              if (completedVideoIds.has(vid.id)) completedVideos++;
            }
          });
        });
      });

      const progressPercentage = totalVideos === 0 ? 0 : Math.round((completedVideos / totalVideos) * 100);

      return {
        id: program.id,
        title: program.title,
        monthName: program.monthName,
        year: program.year,
        description: program.description,
        thumbnail: program.thumbnail,
        price: program.price,
        accessDays: program.accessDays,
        status: program.status,
        isLocked: !hasAccess,
        subscriptionStatus,
        progressPercentage,
        totalVideos,
        completedVideos
      };
    });

    res.json(programsWithStatus);
  } catch (error) {
    console.error('Programs fetch error:', error);
    res.status(500).json({ error: 'Failed to fetch programs' });
  }
});

// Get Program Details and Modules (with locking and validity duration filter)
router.get('/:id/timeline', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const programId = req.params.id;
    
    const programQuery = {
      include: {
        modules: {
          where: { parentId: null, isPublished: true },
          orderBy: { orderIndex: 'asc' },
          include: {
            videos: { where: { isPublished: true }, orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] },
            children: {
              where: { isPublished: true },
              orderBy: { orderIndex: 'asc' },
              include: {
                videos: { where: { isPublished: true }, orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] }
              }
            }
          }
        }
      }
    };

    const program = (programId === 'current' 
      ? await prisma.program.findFirst(programQuery as any)
      : await prisma.program.findUnique({
          where: { id: programId as string },
          ...programQuery
        } as any)) as any;

    if (!program) {
      res.status(404).json({ error: 'Program not found' });
      return;
    }

    const user = (req as any).user;
    const userId = user.id;

    // Fetch full user to get premium status
    const fullUser = await prisma.user.findUnique({ where: { id: userId } });
    const isGlobalPremium = fullUser?.isPremium && (!fullUser.premiumExpiry || new Date(fullUser.premiumExpiry) > new Date());
    
    const subscription = await prisma.programSubscription.findFirst({
      where: { 
        userId, 
        programId: program.id
      },
      orderBy: { endDate: 'desc' }
    });

    const now = new Date();
    const nowTime = now.getTime();
    let subscriptionStatus = 'NONE';
    let hasAccess = false;
    
    if (isGlobalPremium) {
      hasAccess = true;
      subscriptionStatus = 'ACTIVE';
    } else if (subscription) {
      if (now >= subscription.startDate && now <= subscription.endDate) {
        hasAccess = true;
        subscriptionStatus = 'ACTIVE';
      } else if (now > subscription.endDate) {
        subscriptionStatus = 'EXPIRED';
      }
    }

    // Helper to evaluate access for a single video
    const checkAccess = (video: any) => {
      if (video.isFree) return true; // e.g., teaser videos
      return hasAccess;
    };

    const durationDays = program.accessDays || 30;
    const durationMs = durationDays * 24 * 60 * 60 * 1000;

    // Filter out expired videos for students
    const isVideoWithinValidity = (video: any) => {
      if (user.role === 'ADMIN' || user.role === 'SUPERADMIN') return true;
      if (!video.isPublished) return false;
      const baseTime = video.scheduledDate ? new Date(video.scheduledDate).getTime() : new Date(program.createdAt).getTime();
      return nowTime <= (baseTime + durationMs);
    };

    const userProgress = await prisma.userProgress.findMany({
      where: { userId }
    });
    const progressMap = new Map();
    userProgress.forEach((p: any) => progressMap.set(p.videoId, p));

    // Recursively flag videos with isAccessible, filter expired videos, and attach progress
    const processModules = (modules: any[]): any[] => {
      return modules
        .map(mod => {
          const validVideos = (mod.videos || []).filter(isVideoWithinValidity);
          const processedVideos = validVideos.map((vid: any) => {
            const prog = progressMap.get(vid.id);
            return {
              ...vid,
              isAccessible: checkAccess(vid),
              isCompleted: prog?.isCompleted || false,
              watchPercent: prog?.watchPercent || 0
            };
          });
          
          const processedChildren = mod.children ? processModules(mod.children) : [];
          
          return {
            ...mod,
            videos: processedVideos,
            children: processedChildren
          };
        })
        .filter(mod => mod.videos.length > 0 || (mod.children && mod.children.length > 0));
    };

    const modulesWithAccess = processModules(program.modules);

    res.json({
      program: { 
        id: program.id, 
        title: program.title, 
        monthName: program.monthName,
        year: program.year,
        description: program.description,
        accessDays: durationDays,
        hasAccess: hasAccess,
        subscriptionStatus: subscriptionStatus
      },
      modules: modulesWithAccess
    });
  } catch (error) {
    console.error('Modules fetch error:', error);
    res.status(500).json({ error: 'Failed to fetch program modules' });
  }
});

export default router;
