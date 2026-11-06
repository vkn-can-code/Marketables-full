import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import rateLimit from 'express-rate-limit';
import { PrismaClient } from '@prisma/client';
import { prisma } from './prisma';

import authRoutes from './routes/auth';
import paymentRoutes from './routes/payment';
import videoRoutes from './routes/video';
import adminRoutes from './routes/admin';
import programRoutes from './routes/program';
import userRoutes from './routes/user';
import cloudflareRoutes from './routes/cloudflare';
import demoRoutes from './routes/demo';

// Initialize Cron Jobs
import './cron/subscription';

const app = express();
const PORT = process.env.PORT || 3000;

// Cyber Security: Trust reverse proxies (Nginx, Cloudflare, etc.)
app.set('trust proxy', 1);

// Cyber Security: Rate Limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 2000, // Generous limit for modern interactive SPA app
  standardHeaders: true,
  legacyHeaders: false,
  skip: (req) => {
    const ip = req.ip || '';
    return (
      ip === '127.0.0.1' ||
      ip === '::1' ||
      ip === '::ffff:127.0.0.1' ||
      req.hostname === 'localhost' ||
      process.env.NODE_ENV !== 'production'
    );
  },
  handler: (req, res) => {
    res.status(429).json({ error: 'Too many requests from this IP, please try again after 15 minutes' });
  },
});

// Apply rate limiter to all requests
app.use(limiter);

const allowedOrigins = [
  'http://localhost:3000', 
  'http://localhost:5173', 
  'https://localhost',
  'https://themarketablestore.com',
  'https://www.themarketablestore.com'
];

app.use(cors({
  origin: function (origin, callback) {
    if (!origin || allowedOrigins.includes(origin) || origin.startsWith('http://localhost:') || origin.includes('.ngrok-free.app') || origin.includes('.ngrok-free.dev')) {
      callback(null, true);
    } else {
      callback(new Error('Not allowed by CORS'));
    }
  },
  credentials: true
}));
app.use(helmet());
app.use(morgan('dev'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use('/api/auth', authRoutes);
app.use('/api/payment', paymentRoutes);
app.use('/api/video', videoRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/program', programRoutes);

app.use('/api/user', userRoutes);
app.use('/api/cloudflare', cloudflareRoutes);
app.use('/api/demo', demoRoutes);

// Public pricing endpoint (no auth required)
app.get('/api/pricing', async (req, res) => {
  try {
    const setting = await prisma.siteSetting.findUnique({ where: { key: 'pricing' } });
    if (!setting) {
      res.json({
        freeTier: {
          title: 'Free Explorer',
          price: 'Free',
          subtitle: '',
          description: 'Explore our platform and get access to limited introductory free modules.',
          features: ['Access to Free Modules', 'Community Support', 'Basic Quizzes'],
          buttonText: 'Sign Up for Free',
          buttonLink: '/register',
        },
        premiumTier: {
          title: 'Program Access',
          price: 49,
          currency: '₹',
          priceSuffix: '/program',
          badge: 'Monthly Program',
          subtitle: 'Includes 90-Days Access',
          description: 'Purchase access to a specific month\'s learning program. Complete it within 90 days to earn your certificate.',
          features: ['Full access to all Program Modules', 'Exclusive video content', 'Advanced quizzes & assignments', 'Earn a Professional Certificate'],
          buttonText: 'Get Started',
          buttonLink: '/register',
        },
        sectionTitle: 'Invest in your career with Marketable',
        sectionSubtitle: 'Get 90 days of access to our intensive monthly learning programs.',
      });
      return;
    }
    res.json(JSON.parse(setting.value));
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch pricing' });
  }
});

// Public courses endpoint
app.get('/api/courses', async (req, res) => {
  try {
    const programs = await prisma.program.findMany({
      where: { status: 'PUBLISHED' },
      orderBy: { createdAt: 'desc' }
    });
    // Map programs to look like courses for Catalog.tsx
    const mapped = programs.map(p => ({
      id: p.id,
      title: p.title,
      description: p.description,
      thumbnail: p.thumbnail,
      price: p.price,
      level: 'Professional Certificate',
      topic: `${p.monthName} ${p.year}`,
      rating: 4.8,
      reviewsCount: 1250,
      isPublished: true,
      accessDays: p.accessDays
    }));
    res.json(mapped);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch courses' });
  }
});

// Public endpoint for a single program's details
app.get('/api/programs/:id', async (req, res) => {
  try {
    const program = await prisma.program.findUnique({
      where: { id: req.params.id },
      include: {
        modules: {
          where: { isPublished: true, parentId: null },
          orderBy: { orderIndex: 'asc' },
          include: {
            videos: { where: { isPublished: true }, orderBy: { orderIndex: 'asc' } }
          }
        }
      }
    });
    if (!program) {
      res.status(404).json({ error: 'Program not found' });
      return;
    }
    res.json(program);
  } catch (error) {
    res.status(500).json({ error: 'Failed to fetch program details' });
  }
});

// Basic health check
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Start server
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});

// Global Error Handler
app.use((err: any, req: express.Request, res: express.Response, next: express.NextFunction) => {
  console.error(err.stack);
  res.status(err.status || 500).json({ error: err.message || 'Internal Server Error' });
});

export { app, prisma };
