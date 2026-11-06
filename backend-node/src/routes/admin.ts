import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';
import { CompreFaceService } from '../services/compreface';
const compreface = new CompreFaceService();

const router = Router();

// Define Role Middlewares
const adminOnly = [authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN')];
const facultyOrAdmin = [authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN')];

// ==========================================
// OVERVIEW API
// ==========================================
router.get('/overview', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const totalUsers = await prisma.user.count();
    const premiumUsers = await prisma.user.count({ where: { isBlocked: false } });
    const activeProgramSubscriptions = await prisma.programSubscription.count({ where: { status: 'active' } });
    
    // Calculate total revenue from active subs * 4999 INR (placeholder logic)
    const revenueINR = activeProgramSubscriptions * 4999; 

    res.json({
      totalUsers,
      premiumMembers: premiumUsers,
      revenueINR,
      activeProgramSubscriptions
    });
  } catch (error: any) {
    console.error("Overview error:", error);
    res.status(500).json({ error: 'Failed to fetch overview stats', details: error.message });
  }
});

// ==========================================
// SITE SETTINGS API (Pricing)
// ==========================================
router.put('/pricing', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const data = req.body;
    await prisma.siteSetting.upsert({
      where: { key: 'pricing' },
      update: { value: JSON.stringify(data) },
      create: { key: 'pricing', value: JSON.stringify(data) }
    });
    res.json({ success: true, message: 'Pricing updated successfully' });
  } catch (error: any) {
    console.error("Pricing update error:", error);
    res.status(500).json({ error: 'Failed to update pricing', details: error.message });
  }
});

// ==========================================
// CONTENT MANAGEMENT API
// ==========================================

// Get all Content for Admin
router.get('/content', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const programs = await prisma.program.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        modules: {
          where: { parentId: null },
          orderBy: { orderIndex: 'asc' },
          include: {
            videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] },
            children: {
              orderBy: { orderIndex: 'asc' },
              include: {
                videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] }
              }
            }
          }
        }
      }
    });

    const now = Date.now();
    const enrichedPrograms = programs.map(p => {
      const durationDays = p.accessDays || 30;
      const durationMs = durationDays * 24 * 60 * 60 * 1000;

      let totalVideosCount = 0;
      let expiredVideosCount = 0;

      const processModuleVideos = (m: any): any => {
        const processedVideos = m.videos.map((v: any) => {
          totalVideosCount++;
          const baseTime = v.scheduledDate ? new Date(v.scheduledDate).getTime() : new Date(p.createdAt).getTime();
          const expiryTime = baseTime + durationMs;
          const isExpired = now > expiryTime || !v.isPublished;
          if (isExpired) expiredVideosCount++;

          return {
            ...v,
            isExpired,
            expiryDate: new Date(expiryTime).toISOString(),
            daysRemaining: isExpired ? 0 : Math.ceil((expiryTime - now) / (24 * 60 * 60 * 1000)),
            daysPast: isExpired ? Math.floor((now - expiryTime) / (24 * 60 * 60 * 1000)) : 0
          };
        });

        return {
          ...m,
          videos: processedVideos,
          children: m.children ? m.children.map(processModuleVideos) : []
        };
      };

      const processedModules = p.modules.map(processModuleVideos);

      return {
        ...p,
        accessDays: durationDays,
        totalVideosCount,
        expiredVideosCount,
        activeVideosCount: totalVideosCount - expiredVideosCount,
        modules: processedModules
      };
    });

    res.json(enrichedPrograms);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch content' });
  }
});

// Get Hidden / Expired Videos (New Admin Module)
router.get('/hidden-videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const programs = await prisma.program.findMany({
      orderBy: { createdAt: 'desc' },
      include: {
        modules: {
          orderBy: { orderIndex: 'asc' },
          include: {
            videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] },
            children: {
              orderBy: { orderIndex: 'asc' },
              include: {
                videos: { orderBy: [{ orderIndex: 'asc' }, { scheduledDate: 'asc' }, { id: 'asc' }] }
              }
            }
          }
        }
      }
    });

    const now = Date.now();
    const hiddenVideos: any[] = [];

    for (const program of programs) {
      const durationDays = program.accessDays || 30;
      const durationMs = durationDays * 24 * 60 * 60 * 1000;

      const collectHidden = (mod: any) => {
        for (const video of mod.videos || []) {
          const baseTime = video.scheduledDate ? new Date(video.scheduledDate).getTime() : new Date(program.createdAt).getTime();
          const expiryTime = baseTime + durationMs;
          const isExpired = now > expiryTime;
          const isHidden = isExpired || !video.isPublished;

          if (isHidden) {
            hiddenVideos.push({
              id: video.id,
              title: video.title,
              videoType: video.videoType,
              videoUrlOrId: video.videoUrlOrId,
              orderIndex: video.orderIndex,
              scheduledDate: video.scheduledDate,
              isFree: video.isFree,
              isPublished: video.isPublished,
              moduleId: mod.id,
              moduleTitle: mod.title,
              programId: program.id,
              programTitle: program.title,
              accessDays: durationDays,
              expiryDate: new Date(expiryTime).toISOString(),
              isExpired,
              daysPast: isExpired ? Math.floor((now - expiryTime) / (24 * 60 * 60 * 1000)) : 0
            });
          }
        }

        if (mod.children) {
          for (const child of mod.children) {
            collectHidden(child);
          }
        }
      };

      for (const mod of program.modules) {
        collectHidden(mod);
      }
    }

    // Sort by most recently expired first
    hiddenVideos.sort((a, b) => new Date(b.expiryDate).getTime() - new Date(a.expiryDate).getTime());

    res.json(hiddenVideos);
  } catch (error) {
    console.error('Failed to fetch hidden videos:', error);
    res.status(500).json({ error: 'Failed to fetch hidden videos' });
  }
});

// Create Program
router.post('/programs', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, monthName, year, description, accessDays, price } = req.body;
    const currentMonth = monthName || new Date().toLocaleString('default', { month: 'long' });
    const currentYear = year || new Date().getFullYear();
    const program = await prisma.program.create({
      data: { 
        title, 
        monthName: currentMonth, 
        year: currentYear, 
        description: description || '', 
        accessDays: accessDays ? Math.max(1, parseInt(accessDays, 10)) : 30, 
        price: price || 0 
      }
    });
    res.json(program);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create program' });
  }
});

// Edit Program
router.put('/programs/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, monthName, year, description, accessDays, price } = req.body;
    const updateData: any = {};
    if (title !== undefined) updateData.title = title;
    if (description !== undefined) updateData.description = description;
    if (accessDays !== undefined) updateData.accessDays = Math.max(1, parseInt(accessDays, 10));
    if (price !== undefined) updateData.price = price;
    if (monthName !== undefined) updateData.monthName = monthName;
    if (year !== undefined) updateData.year = year;

    const program = await prisma.program.update({
      where: { id: req.params.id as string },
      data: updateData
    });
    res.json(program);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update program' });
  }
});

// Extend Video Validity / Re-activate
router.post('/videos/:id/extend', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { days } = req.body;
    // Set scheduledDate to now (or extend by days) so the validity resets
    const newScheduledDate = new Date();
    const video = await prisma.video.update({
      where: { id: req.params.id as string },
      data: {
        scheduledDate: newScheduledDate,
        isPublished: true
      }
    });
    res.json({ success: true, video });
  } catch (error) {
    res.status(500).json({ error: 'Failed to extend video validity' });
  }
});

// Delete Program
router.delete('/programs/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const programId = req.params.id as string;
    
    const modules = await prisma.module.findMany({ where: { programId } });
    const moduleIds = modules.map(m => m.id);
    
    const videos = await prisma.video.findMany({ where: { moduleId: { in: moduleIds } } });
    const videoIds = videos.map(v => v.id);
    
    const subscriptions = await prisma.programSubscription.findMany({ where: { programId } });
    const subIds = subscriptions.map(s => s.id);
    
    await prisma.$transaction([
      prisma.reactivationHistory.deleteMany({ where: { subscriptionId: { in: subIds } } }),
      prisma.programSubscription.deleteMany({ where: { programId } }),
      prisma.userProgress.deleteMany({ where: { videoId: { in: videoIds } } }),
      prisma.bookmark.deleteMany({ where: { videoId: { in: videoIds } } }),
      prisma.video.deleteMany({ where: { moduleId: { in: moduleIds } } }),
      prisma.module.deleteMany({ where: { programId } }),
      prisma.program.delete({ where: { id: programId } })
    ]);
    
    res.json({ success: true });
  } catch (error: any) {
    if (error.code === 'P2025') {
      res.json({ success: true });
    } else {
      res.status(500).json({ error: 'Failed to delete program' });
    }
  }
});

// Create Module
router.post('/modules', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, programId, orderIndex, parentId } = req.body;
    const module = await prisma.module.create({
      data: { title, programId, orderIndex: orderIndex || 0, parentId }
    });
    res.json(module);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create module' });
  }
});

// Edit Module
router.put('/modules/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title } = req.body;
    const module = await prisma.module.update({
      where: { id: req.params.id as string },
      data: { title }
    });
    res.json(module);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update module' });
  }
});

// Toggle Module Publish
router.put('/modules/:id/publish', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { isPublished } = req.body;
    const module = await prisma.module.update({
      where: { id: req.params.id as string },
      data: { isPublished }
    });
    res.json(module);
  } catch (error) {
    res.status(500).json({ error: 'Failed to toggle module publish' });
  }
});

// Delete Module
router.delete('/modules/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const moduleId = req.params.id as string;
    
    const videos = await prisma.video.findMany({ where: { moduleId } });
    const videoIds = videos.map(v => v.id);
    
    await prisma.$transaction([
      prisma.userProgress.deleteMany({ where: { videoId: { in: videoIds } } }),
      prisma.bookmark.deleteMany({ where: { videoId: { in: videoIds } } }),
      prisma.video.deleteMany({ where: { moduleId } }),
      prisma.module.delete({ where: { id: moduleId } })
    ]);

    res.json({ success: true });
  } catch (error: any) {
    if (error.code === 'P2025') {
      res.json({ success: true });
    } else {
      res.status(500).json({ error: 'Failed to delete module' });
    }
  }
});

// Get Bunny.net Upload Credentials
router.post('/videos/upload-url', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const BUNNY_LIBRARY_ID = process.env.BUNNY_LIBRARY_ID || '768249';
    const BUNNY_API_KEY = process.env.BUNNY_API_KEY || '6cac7348-71aa-4203-b07015afeea5-fc02-4ac2';
    const { title } = req.body;

    // 1. Create the video object in Bunny.net
    const createRes = await fetch(`https://video.bunnycdn.com/library/${BUNNY_LIBRARY_ID}/videos`, {
      method: 'POST',
      headers: {
        'AccessKey': BUNNY_API_KEY,
        'Content-Type': 'application/json',
        'Accept': 'application/json'
      },
      body: JSON.stringify({ title: title || 'Untitled Video' })
    });

    if (!createRes.ok) {
      const errorText = await createRes.text();
      console.error('Bunny create video error:', errorText);
      throw new Error('Failed to create video in Bunny.net');
    }

    const data = await createRes.json();
    const videoId = data.guid;

    // 2. Generate TUS Signature
    const crypto = require('crypto');
    const expirationTime = Math.floor(Date.now() / 1000) + (4 * 60 * 60); // 4 hours
    const signature = crypto.createHash('sha256').update(BUNNY_LIBRARY_ID + BUNNY_API_KEY + expirationTime + videoId).digest('hex');

    res.json({
      uploadURL: `https://video.bunnycdn.com/tusupload`,
      uid: videoId,
      bunnyParams: {
        libraryId: BUNNY_LIBRARY_ID,
        videoId: videoId,
        signature: signature,
        expirationTime: expirationTime
      }
    });
  } catch (error) {
    console.error('Direct upload URL error:', error);
    res.status(500).json({ error: 'Failed to generate upload URL' });
  }
});

// Create Video
router.post('/videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, videoType, videoUrlOrId, orderIndex, isFree, moduleId, scheduledDate } = req.body;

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
        videoType: videoType || 'BUNNY', 
        videoUrlOrId, 
        orderIndex: targetOrderIndex, 
        isFree: isFree || false, 
        moduleId, 
        scheduledDate: scheduledDate ? new Date(scheduledDate) : null 
      }
    });
    res.json(video);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Failed to create video' });
  }
});

// Delete Video
router.delete('/videos/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const videoId = req.params.id as string;
    
    // Fetch video to get Cloudflare UID
    const video = await prisma.video.findUnique({ where: { id: videoId } });
    if (!video) {
      res.status(404).json({ error: 'Video not found' });
      return;
    }

    // Delete from Cloudflare if applicable
    if (video.videoType === 'CLOUDFLARE') {
      const CF_ACCOUNT_ID = process.env.CF_ACCOUNT_ID || '3fc15be46dccaf05dbb15b19d2f6d7df';
      const CF_API_TOKEN = process.env.CF_API_TOKEN;
      
      if (CF_API_TOKEN) {
        try {
          await fetch(`https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/stream/${video.videoUrlOrId}`, {
            method: 'DELETE',
            headers: {
              'Authorization': `Bearer ${CF_API_TOKEN}`,
            }
          });
        } catch(e) {
          console.error("Failed to delete video from Cloudflare:", e);
        }
      }
    }

    await prisma.$transaction([
      prisma.userProgress.deleteMany({ where: { videoId } }),
      prisma.bookmark.deleteMany({ where: { videoId } }),
      prisma.video.delete({ where: { id: videoId } })
    ]);

    res.json({ success: true });
  } catch (error: any) {
    if (error.code === 'P2025') {
      res.json({ success: true });
    } else {
      res.status(500).json({ error: 'Failed to delete video' });
    }
  }
});

// Edit Video
router.put('/videos/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { title } = req.body;
    const video = await prisma.video.update({
      where: { id },
      data: { title }
    });
    res.json(video);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update video' });
  }
});

// Toggle Video Publish
router.put('/videos/:id/publish', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { isPublished } = req.body;
    const video = await prisma.video.update({
      where: { id: req.params.id as string },
      data: { isPublished },
      include: { module: { include: { program: true } } }
    });

    if (isPublished) {
      // Find all active subscribers of this program
      const activeSubs = await prisma.programSubscription.findMany({
        where: {
          programId: video.module.programId,
          status: 'ACTIVE',
          endDate: { gte: new Date() }
        }
      });

      if (activeSubs.length > 0) {
        const notifications = activeSubs.map(sub => ({
          userId: sub.userId,
          title: 'New Video Added',
          message: `A new video "${video.title}" has been published in ${video.module.program.title}.`
        }));
        
        await prisma.notification.createMany({
          data: notifications
        });
      }
    }

    res.json(video);
  } catch (error) {
    console.error('Video publish error:', error);
    res.status(500).json({ error: 'Failed to toggle video publish' });
  }
});

// Create Student Account
router.post('/users/student', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, phoneNumber, password, name, programId } = req.body;
    
    // Check if exists
    const existing = await prisma.user.findFirst({ 
      where: { 
        OR: [
          { email: email || 'invalid' },
          { phoneNumber: phoneNumber || 'invalid' }
        ]
      } 
    });
    
    if (existing) {
      res.status(400).json({ error: 'User already exists' });
      return;
    }

    const bcrypt = require('bcrypt');
    const hashedPassword = await bcrypt.hash(password || 'password123', 10);

    const user = await prisma.user.create({
      data: {
        email: email || null,
        phoneNumber: phoneNumber || null,
        password: hashedPassword,
        fullName: name,
        role: 'STUDENT'
      }
    });

    if (programId) {
      const program = await prisma.program.findUnique({ where: { id: programId } });
      if (program) {
        const endDate = new Date();
        endDate.setDate(endDate.getDate() + (program.accessDays || 365));
        await prisma.programSubscription.create({
          data: {
            userId: user.id,
            programId: program.id,
            endDate,
            status: 'ACTIVE'
          }
        });
      }
    }

    res.json(user);
  } catch (error) {
    console.error('Failed to create student:', error);
    res.status(500).json({ error: 'Failed to create student account' });
  }
});

// Create Admin Account
router.post('/users/admin', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, phoneNumber, password, name } = req.body;
    
    const existing = await prisma.user.findFirst({ 
      where: { 
        OR: [
          { email: email || 'invalid' },
          { phoneNumber: phoneNumber || 'invalid' }
        ]
      } 
    });
    
    if (existing) {
      res.status(400).json({ error: 'User already exists' });
      return;
    }

    const bcrypt = require('bcrypt');
    const hashedPassword = await bcrypt.hash(password || 'password123', 10);

    const user = await prisma.user.create({
      data: {
        email: email || null,
        phoneNumber: phoneNumber || null,
        password: hashedPassword,
        fullName: name,
        role: 'ADMIN'
      }
    });

    res.json(user);
  } catch (error) {
    console.error('Failed to create admin:', error);
    res.status(500).json({ error: 'Failed to create admin account' });
  }
});



// Delete User
router.delete('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.device.deleteMany({ where: { userId: id } });
    await prisma.programSubscription.deleteMany({ where: { userId: id } });
    await prisma.userProgress.deleteMany({ where: { userId: id } });
    await prisma.notification.deleteMany({ where: { userId: id } });
    try {
      const u = await prisma.user.findUnique({ where: { id } });
      if (u?.isFaceEnrolled) await compreface.deleteSubject(id);
    } catch (_) {}
    await prisma.user.delete({ where: { id } });
    res.json({ success: true });
  } catch (error) {
    console.error('Delete user error:', error);
    res.status(500).json({ error: 'Failed to delete user' });
  }
});

// Reorder Videos within a Module
router.put('/modules/:id/reorder-videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { videos } = req.body; // Array of { id, orderIndex }
    
    if (!Array.isArray(videos)) {
      res.status(400).json({ error: 'videos array is required' });
      return;
    }

    // Process reordering in a transaction
    await prisma.$transaction(
      videos.map((v: any, index: number) => 
        prisma.video.update({
          where: { id: v.id },
          data: { orderIndex: typeof v.orderIndex === 'number' ? v.orderIndex : index }
        })
      )
    );
    res.json({ success: true, message: 'Videos reordered successfully' });
  } catch (error) {
    console.error('Reorder videos error:', error);
    res.status(500).json({ error: 'Failed to reorder videos' });
  }
});

// ==========================================
// USER MANAGEMENT API
// ==========================================

// Get users with optional Pagination, Search, and Role filtering
router.get('/users', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { page, limit, search, role } = req.query;

    const where: any = {};

    if (role) {
      if (role === 'ADMIN') {
        where.role = { in: ['ADMIN', 'SUPERADMIN'] };
      } else if (role === 'STUDENT') {
        where.role = 'STUDENT';
      } else {
        where.role = role as any;
      }
    }

    if (search && typeof search === 'string' && search.trim() !== '') {
      const q = search.trim();
      where.OR = [
        { email: { contains: q, mode: 'insensitive' } },
        { phoneNumber: { contains: q } },
        { fullName: { contains: q, mode: 'insensitive' } },
        { id: { contains: q } }
      ];
    }

    // Backward compatibility: If page is not specified, return unpaginated array
    if (!page) {
      const users = await prisma.user.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        include: { 
          devices: true,
          programSubscriptions: { include: { program: true } }
        }
      });
      res.json(users);
      return;
    }

    const pageNum = Math.max(1, parseInt(page as string) || 1);
    const take = Math.max(1, Math.min(100, parseInt(limit as string) || 10));
    const skip = (pageNum - 1) * take;

    const [total, users] = await Promise.all([
      prisma.user.count({ where }),
      prisma.user.findMany({
        where,
        skip,
        take,
        orderBy: { createdAt: 'desc' },
        include: { 
          devices: true,
          programSubscriptions: { include: { program: true } }
        }
      })
    ]);

    const totalPages = Math.ceil(total / take) || 1;

    res.json({
      users,
      pagination: {
        total,
        page: pageNum,
        limit: take,
        totalPages,
        hasPrev: pageNum > 1,
        hasNext: pageNum < totalPages
      }
    });
  } catch (error) {
    console.error('Failed to fetch users:', error);
    res.status(500).json({ error: 'Failed to fetch users' });
  }
});

// Get single user by ID
router.get('/users/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.params.id as string },
      include: { 
        devices: true,
        programSubscriptions: { include: { program: true } }
      }
    });
    if (!user) {
      res.status(404).json({ error: 'User not found' });
      return;
    }
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch user' });
  }
});

// Update User (Premium, Block)
router.put('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { email, isBlocked, isPremium, premiumExpiry, password, programIds } = req.body;
    const updateData: any = {
      isBlocked,
      isPremium,
      premiumExpiry: premiumExpiry ? new Date(premiumExpiry) : null
    };
    if (email !== undefined) {
      updateData.email = email || null;
    }
    if (password) {
      const bcrypt = require('bcrypt');
      updateData.password = await bcrypt.hash(password, 10);
    }
    const user = await prisma.user.update({ where: { id }, data: updateData });
    if (programIds !== undefined) {
      const ids: string[] = Array.isArray(programIds)
        ? programIds
        : (programIds ? String(programIds).split(',').filter(Boolean) : []);

      // Remove existing active subscriptions that are NOT in the new list
      await prisma.programSubscription.deleteMany({
        where: {
          userId: user.id,
          status: 'ACTIVE',
          programId: { notIn: ids }
        }
      });

      // Add new ones
      for (const programId of ids) {
        const program = await prisma.program.findUnique({ where: { id: programId } });
        if (!program) continue;
        const existing = await prisma.programSubscription.findFirst({
          where: { userId: user.id, programId: program.id, status: 'ACTIVE' }
        });
        if (existing) continue;
        const endDate = new Date();
        endDate.setDate(endDate.getDate() + (program.accessDays || 365));
        await prisma.programSubscription.create({
          data: { userId: user.id, programId: program.id, endDate, status: 'ACTIVE' }
        });
      }
    }
    res.json(user);
  } catch (error) {
    console.error('Update user error:', error);
    res.status(500).json({ error: 'Failed to update user' });
  }
});

// Revoke Device Binding
router.post('/users/:id/revoke-device', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.device.deleteMany({
      where: { userId: id }
    });
    res.json({ success: true, message: 'Device bindings revoked for user' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to revoke device' });
  }
});

// Reset Login Limits
router.post('/users/:id/reset-logins', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.user.update({
      where: { id },
      data: {
        dailyLoginCount: 0,
        weeklyLoginCount: 0
      }
    });
    res.json({ success: true, message: 'Login limits reset successfully' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to reset login limits' });
  }
});

// Reset Face Enrollment
router.post('/users/:id/reset-face', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.user.update({
      where: { id },
      data: {
        isFaceEnrolled: false,
        faceSubjectId: null
      }
    });
    res.json({ success: true, message: 'Face enrollment reset successfully' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Failed to reset face enrollment' });
  }
});

// Reactivate Subscription
router.post('/users/:id/reactivate-subscription', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const userId = req.params.id as string;
    const { subscriptionId, reactivationDays, notes } = req.body;
    
    // Check if subscription exists
    const subscription = await prisma.programSubscription.findUnique({
      where: { id: subscriptionId }
    });
    
    if (!subscription || subscription.userId !== userId) {
      res.status(404).json({ error: 'Subscription not found' });
      return;
    }

    const adminId = (req as any).user.id;
    
    // Calculate new end date (from now, or extend if still active)
    const now = new Date();
    let newEndDate = new Date(subscription.endDate);
    if (now > newEndDate) {
      newEndDate = now; // If expired, start from now
    }
    newEndDate.setDate(newEndDate.getDate() + (reactivationDays || 30));

    // Update subscription
    const updated = await prisma.programSubscription.update({
      where: { id: subscriptionId },
      data: {
        endDate: newEndDate,
        status: 'ACTIVE'
      }
    });

    // Create reactivation history
    await prisma.reactivationHistory.create({
      data: {
        subscriptionId,
        reactivatedById: adminId,
        reactivationDays: reactivationDays || 30,
        notes
      }
    });

    // Generate Notification
    await prisma.notification.create({
      data: {
        userId: userId,
        title: 'Subscription Reactivated',
        message: `Your subscription has been extended by ${reactivationDays || 30} days.`
      }
    });

    res.json({ success: true, message: 'Subscription reactivated', subscription: updated });
  } catch (error) {
    console.error('Reactivation error:', error);
    res.status(500).json({ error: 'Failed to reactivate subscription' });
  }
});

// ==========================================
// COURSE MANAGEMENT API (Public Browse Catalog)
// ==========================================

// Get all Courses
router.get('/courses', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const courses = await prisma.course.findMany({
      orderBy: { createdAt: 'desc' }
    });
    res.json(courses);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch courses' });
  }
});

// Create Course
router.post('/courses', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, description, thumbnail, price, level, topic, isPublished } = req.body;
    const course = await prisma.course.create({
      data: { 
        title, 
        description, 
        thumbnail, 
        price: parseFloat(price) || 0, 
        level, 
        topic,
        isPublished: isPublished !== undefined ? isPublished : true
      }
    });
    res.json(course);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create course' });
  }
});

// Update Course
router.put('/courses/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { title, description, thumbnail, price, level, topic, isPublished } = req.body;
    const course = await prisma.course.update({
      where: { id },
      data: { 
        title, 
        description, 
        thumbnail, 
        price: parseFloat(price) || 0, 
        level, 
        topic,
        isPublished: isPublished !== undefined ? isPublished : true
      }
    });
    res.json(course);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update course' });
  }
});

// Delete Course
router.delete('/courses/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.course.delete({ where: { id } });
    res.json({ success: true });
  } catch (error: any) {
    if (error.code === 'P2025') {
      // Record already deleted, ignore
      res.json({ success: true });
    } else {
      res.status(500).json({ error: 'Failed to delete course' });
    }
  }
});

export default router;
