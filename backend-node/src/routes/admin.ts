import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';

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
            videos: { orderBy: { orderIndex: 'asc' } },
            children: {
              orderBy: { orderIndex: 'asc' },
              include: {
                videos: { orderBy: { orderIndex: 'asc' } }
              }
            }
          }
        }
      }
    });
    res.json(programs);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch content' });
  }
});

// Create Program
router.post('/programs', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, monthName, year, description, accessDays, price } = req.body;
    const program = await prisma.program.create({
      data: { title, monthName, year, description, accessDays, price: price || 0 }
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
    const program = await prisma.program.update({
      where: { id: req.params.id as string },
      data: { title, monthName, year, description, accessDays, price: price || 0 }
    });
    res.json(program);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update program' });
  }
});

// Delete Program
router.delete('/programs/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    await prisma.program.delete({ where: { id: req.params.id as string } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete program' });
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
    await prisma.module.delete({ where: { id: req.params.id as string } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete module' });
  }
});

// Get Cloudflare Direct Upload URL
router.post('/videos/upload-url', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const CF_ACCOUNT_ID = process.env.CF_ACCOUNT_ID || '3fc15be46dccaf05dbb15b19d2f6d7df';
    const CF_API_TOKEN = process.env.CF_API_TOKEN;

    if (!CF_API_TOKEN) {
      // Mock mode for local dev without a real token
      res.json({
        uploadURL: 'mock_url',
        uid: 'mock_uid_' + Date.now()
      });
      return;
    }

    const response = await fetch(`https://api.cloudflare.com/client/v4/accounts/${CF_ACCOUNT_ID}/stream/direct_upload`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${CF_API_TOKEN}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        maxDurationSeconds: 14400, // 4 hours
        requireSignedURLs: false
      })
    });

    if (!response.ok) {
      const errorText = await response.text();
      console.error('Cloudflare direct_upload error:', errorText);
      throw new Error('Failed to get upload URL from Cloudflare');
    }

    const data = await response.json();
    res.json({
      uploadURL: data.result.uploadURL,
      uid: data.result.uid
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
    const video = await prisma.video.create({
      data: { 
        title, 
        videoType: videoType || 'CLOUDFLARE', 
        videoUrlOrId, 
        orderIndex: orderIndex || 0, 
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

    await prisma.video.delete({ where: { id: videoId } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete video' });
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
    const { email, phoneNumber, password, name } = req.body;
    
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
        phoneNumber,
        password: hashedPassword,
        fullName: name,
        role: 'STUDENT'
      }
    });

    res.json(user);
  } catch (error) {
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
        email,
        phoneNumber,
        password: hashedPassword,
        fullName: name,
        role: 'ADMIN'
      }
    });

    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create admin account' });
  }
});



// Delete User
router.delete('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    await prisma.user.delete({ where: { id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete user' });
  }
});

// Reorder Videos within a Module
router.put('/modules/:id/reorder-videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { videos } = req.body; // Array of { id, orderIndex }
    
    // Process reordering in a transaction
    await prisma.$transaction(
      videos.map((v: any) => 
        prisma.video.update({
          where: { id: v.id },
          data: { orderIndex: v.orderIndex }
        })
      )
    );
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to reorder videos' });
  }
});

// ==========================================
// USER MANAGEMENT API
// ==========================================

// Get all users
router.get('/users', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const users = await prisma.user.findMany({
      include: { devices: true }
    });
    res.json(users);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch users' });
  }
});

// Update User (Premium, Block)
router.put('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const id = req.params.id as string;
    const { isPremium, isBlocked, premiumExpiry } = req.body;
    
    const user = await prisma.user.update({
      where: { id },
      data: { 
        isPremium, 
        isBlocked,
        premiumExpiry: premiumExpiry ? new Date(premiumExpiry) : null
      }
    });
    res.json(user);
  } catch (error) {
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
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete course' });
  }
});

export default router;
