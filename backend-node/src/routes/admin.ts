import { Router, Request, Response } from 'express';
import { prisma } from '../prisma';
import { authenticateJWT, authorizeRoles, AuthenticatedRequest } from '../middleware/auth';

const router = Router();

// Define Role Middlewares
const adminOnly = [authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN')];
const facultyOrAdmin = [authenticateJWT, authorizeRoles('SUPERADMIN', 'ADMIN', 'FACULTY')];

// ==========================================
// OVERVIEW API
// ==========================================
router.get('/overview', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const totalUsers = await prisma.user.count();
    const premiumUsers = await prisma.user.count({ where: { isPremium: true } });
    const activeSubscriptions = await prisma.subscription.count({ where: { status: 'active' } });
    
    // Calculate total revenue from active subs * 4999 INR (placeholder logic)
    const revenueINR = activeSubscriptions * 4999; 

    res.json({
      totalUsers,
      premiumMembers: premiumUsers,
      revenueINR,
      activeSubscriptions
    });
  } catch (error: any) {
    console.error("Overview error:", error);
    res.status(500).json({ error: 'Failed to fetch overview stats', details: error.message });
  }
});

// ==========================================
// CONTENT MANAGEMENT API
// ==========================================

// Get all content
router.get('/content', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const courses = await prisma.course.findMany({
      include: {
        modules: {
          where: { parentId: null },
          include: {
            videos: { 
              orderBy: { orderIndex: 'asc' },
              include: { quiz: true }
            },
            children: {
              orderBy: { orderIndex: 'asc' },
              include: {
                videos: { orderBy: { orderIndex: 'asc' }, include: { quiz: true } },
                children: {
                  orderBy: { orderIndex: 'asc' },
                  include: {
                    videos: { orderBy: { orderIndex: 'asc' }, include: { quiz: true } },
                    children: {
                      orderBy: { orderIndex: 'asc' },
                      include: {
                        videos: { orderBy: { orderIndex: 'asc' }, include: { quiz: true } }
                      }
                    }
                  }
                }
              }
            }
          },
          orderBy: { orderIndex: 'asc' }
        }
      }
    });
    res.json(courses);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch content' });
  }
});

// Create Course
router.post('/courses', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, description } = req.body;
    const course = await prisma.course.create({ data: { title, description } });
    res.json(course);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create course' });
  }
});

// Create Module
router.post('/modules', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, courseId, orderIndex, parentId } = req.body;
    const module = await prisma.module.create({
      data: { title, courseId, orderIndex, parentId }
    });
    res.json(module);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create module' });
  }
});

// Create Video
router.post('/videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, videoType, videoUrlOrId, orderIndex, isFree, moduleId, scheduledDate } = req.body;
    const video = await prisma.video.create({
      data: { 
        title, 
        videoType, 
        videoUrlOrId, 
        orderIndex, 
        isFree, 
        moduleId,
        scheduledDate: scheduledDate ? new Date(scheduledDate) : null
      }
    });
    res.json(video);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create video' });
  }
});

// Delete Course
router.delete('/courses/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    await prisma.course.delete({ where: { id: req.params.id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete course' });
  }
});

// Delete Module
router.delete('/modules/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    await prisma.module.delete({ where: { id: req.params.id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete module' });
  }
});

// Delete Video
router.delete('/videos/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    await prisma.video.delete({ where: { id: req.params.id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete video' });
  }
});

// Edit Video
router.put('/videos/:id', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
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
        email,
        phoneNumber,
        password: hashedPassword,
        role: 'STUDENT'
      }
    });

    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create student account' });
  }
});

// Update User (Premium, Block, Expiry)
router.put('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    const { isPremium, isBlocked, premiumExpiry } = req.body;

    const user = await prisma.user.update({
      where: { id },
      data: { 
        isPremium,
        premiumExpiry: premiumExpiry ? new Date(premiumExpiry) : null
        // Note: isBlocked doesn't exist in Prisma schema yet, we can add it or just stick to premiumExpiry
      }
    });
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update user' });
  }
});

// Delete User
router.delete('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    await prisma.user.delete({ where: { id } });
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: 'Failed to delete user' });
  }
});

// Reorder Videos within a Module
router.put('/modules/:id/reorder-videos', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id: moduleId } = req.params;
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

// Create Faculty Account
router.post('/users/faculty', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password, name } = req.body;
    
    // Check if exists
    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing) {
      res.status(400).json({ error: 'Email already in use' });
      return;
    }

    const bcrypt = require('bcrypt');
    const hashedPassword = await bcrypt.hash(password || 'password123', 10);

    const user = await prisma.user.create({
      data: {
        email,
        password: hashedPassword,
        role: 'FACULTY'
      }
    });

    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create faculty account' });
  }
});

// Update User (Premium, Block)
router.put('/users/:id', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    const { isPremium, isBlocked } = req.body;
    
    // We don't actually have an isBlocked field in the schema right now, 
    // so we will just update isPremium. 
    // For a real block, you would add `isBlocked Boolean @default(false)` to schema.prisma
    const user = await prisma.user.update({
      where: { id },
      data: { isPremium }
    });
    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Failed to update user' });
  }
});

// Revoke Device Binding
router.post('/users/:id/revoke-device', adminOnly, async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    await prisma.device.deleteMany({
      where: { userId: id }
    });
    res.json({ success: true, message: 'Device bindings revoked for user' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to revoke device' });
  }
});

// ==========================================
// QUIZ MANAGEMENT API
// ==========================================

// Get all quizzes
router.get('/quizzes', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const quizzes = await prisma.quiz.findMany({
      include: {
        video: true,
        questions: {
          include: { options: true }
        }
      }
    });
    res.json(quizzes);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch quizzes' });
  }
});

// Create Quiz (with nested questions and options)
router.post('/quizzes', facultyOrAdmin, async (req: Request, res: Response): Promise<void> => {
  try {
    const { title, videoId, questions } = req.body;
    
    // Use Prisma nested writes
    const quiz = await prisma.quiz.create({
      data: {
        title,
        videoId,
        questions: {
          create: questions.map((q: any) => ({
            text: q.text,
            options: {
              create: q.options.map((o: any) => ({
                text: o.text,
                isCorrect: o.isCorrect
              }))
            }
          }))
        }
      },
      include: {
        questions: { include: { options: true } }
      }
    });
    res.json(quiz);
  } catch (error) {
    res.status(500).json({ error: 'Failed to create quiz' });
  }
});

export default router;
