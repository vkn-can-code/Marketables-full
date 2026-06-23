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
import courseRoutes from './routes/course';
import quizRoutes from './routes/quiz';
import userRoutes from './routes/user';

const app = express();
const PORT = process.env.PORT || 3000;

// Cyber Security: Trust reverse proxies (Nginx, Cloudflare, etc.)
app.set('trust proxy', 1);

// Cyber Security: Rate Limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // Limit each IP to 100 requests per `window` (here, per 15 minutes)
  standardHeaders: true,
  legacyHeaders: false,
  message: 'Too many requests from this IP, please try again after 15 minutes',
});

// Apply rate limiter to all requests
app.use(limiter);

app.use(cors());
app.use(helmet());
app.use(morgan('dev'));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use('/api/auth', authRoutes);
app.use('/api/payment', paymentRoutes);
app.use('/api/video', videoRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/course', courseRoutes);
app.use('/api/quiz', quizRoutes);
app.use('/api/user', userRoutes);

// Basic health check
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', timestamp: new Date().toISOString() });
});

// Start server
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});

export { app, prisma };
