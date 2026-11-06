import { Router, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import bcrypt from 'bcrypt';
import { prisma } from '../prisma';
import { authenticateJWT, AuthenticatedRequest } from '../middleware/auth';
import multer from 'multer';
import { CompreFaceService } from '../services/compreface';
import { checkAndUpdateLoginLimits } from '../services/loginLimits';

const compreface = new CompreFaceService();
const upload = multer({ storage: multer.memoryStorage() });

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'fallback_secret';


// Register via Email & Password
router.post('/register', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password, fullName, phoneNumber, deviceId } = req.body;

    if (!email || !password || !deviceId) {
      res.status(400).json({ error: 'Email, password, and device ID are required' });
      return;
    }

    const existingUser = await prisma.user.findUnique({ where: { email } });
    if (existingUser) {
      res.status(400).json({ error: 'User with this email already exists' });
      return;
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = await prisma.user.create({
      data: {
        email,
        password: hashedPassword,
        fullName: fullName || 'User',
        phoneNumber,
        role: 'STUDENT'
      }
    });

    const device = await prisma.device.create({
      data: { deviceId, userId: user.id, isActive: true }
    });

    const sessionToken = jwt.sign(
      { id: user.id, deviceId: device.deviceId, role: user.role },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Registration successful',
      token: sessionToken,
      user: {
        id: user.id,
        email: user.email,
        fullName: user.fullName,
        role: user.role,
        isFaceEnrolled: user.isFaceEnrolled
      }
    });
  } catch (error) {
    console.error('Registration error:', error);
    res.status(500).json({ error: 'Failed to register' });
  }
});

// Email/Password Login
router.post('/login', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password, deviceId } = req.body;

    if (!email || !password || !deviceId) {
      res.status(400).json({ error: 'Email, password and device ID are required' });
      return;
    }

    const user = await prisma.user.findFirst({ 
      where: { 
        email: { equals: email, mode: 'insensitive' } 
      } 
    });
    if (!user || !user.password) {
      res.status(401).json({ error: 'Invalid credentials' });
      return;
    }

    const valid = await bcrypt.compare(password, user.password);
    if (!valid) {
      res.status(401).json({ error: 'Invalid credentials' });
      return;
    }

    if (user.isBlocked) {
      res.status(403).json({ error: 'This account has been blocked by the administrator.' });
      return;
    }

    const limitCheck = await checkAndUpdateLoginLimits(user.id);
    if (!limitCheck.allowed) {
      res.status(403).json({ error: limitCheck.error });
      return;
    }

    // Find or create device
    let device = await prisma.device.findUnique({ where: { deviceId } });

    // SINGLE DEVICE LOCKOUT
    await prisma.device.updateMany({
      where: { userId: user.id, id: { not: device?.id } },
      data: { isActive: false }
    });

    if (!device) {
      device = await prisma.device.create({
        data: { deviceId, userId: user.id, isActive: true }
      });
    } else {
      device = await prisma.device.update({
        where: { id: device.id },
        data: { isActive: true, lastActive: new Date(), userId: user.id }
      });
    }

    const token = jwt.sign(
      { id: user.id, deviceId: device.deviceId, role: user.role },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user.id,
        email: user.email,
        fullName: user.fullName,
        role: user.role,
        isFaceEnrolled: user.isFaceEnrolled
      }
    });
  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});
// Face Enrollment
router.post('/face/enroll', authenticateJWT, upload.single('image'), async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = req.user!;
    if (!req.file) {
      res.status(400).json({ error: 'Image is required' });
      return;
    }

    await compreface.enrollFace(req.file.buffer, user.id);
    
    await prisma.user.update({
      where: { id: user.id },
      data: { isFaceEnrolled: true }
    });

    res.json({ success: true, message: 'Face registered successfully' });
  } catch (error: any) {
    console.error('Face enroll error:', error.message || error);
    const msg = error.message || '';
    if (msg.includes('No face is found') || msg.includes('code : 28') || msg.includes('code":28')) {
      res.status(400).json({ error: 'No face detected in camera. Please ensure your face is well-lit and directly facing the camera.' });
      return;
    }
    if (msg.includes('Several faces')) {
      res.status(400).json({ error: 'Multiple faces detected. Please ensure only your face is visible.' });
      return;
    }
    res.status(500).json({ error: 'Failed to register face. Please ensure good lighting and try again.' });
  }
});

// Face Verification
router.post('/face/verify', authenticateJWT, upload.single('image'), async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = req.user!;
    if (!req.file) {
      res.status(400).json({ error: 'Image is required' });
      return;
    }

    const result = await compreface.verifyFace(req.file.buffer, user.id);
    
    if (result.match) {
      res.json({ success: true, similarity: result.similarity });
    } else {
      res.status(401).json({ error: 'Face not recognized. Please try again.' });
    }
  } catch (error: any) {
    console.error('Face verify error:', error.message || error);
    const msg = error.message || '';
    if (msg.includes('No face is found') || msg.includes('code : 28') || msg.includes('code":28')) {
      res.status(400).json({ error: 'No face detected in frame. Please face the camera directly.' });
      return;
    }
    res.status(500).json({ error: 'Failed to verify face. Please ensure good lighting and try again.' });
  }
});

// Validate Session
router.get('/validate-session', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
    if (!user) {
      res.status(404).json({ error: 'User not found' });
      return;
    }
    res.json({ 
      user: { 
        id: user.id, 
        phoneNumber: user.phoneNumber, 
        role: user.role, 
        fullName: user.fullName, 
        isFaceEnrolled: user.isFaceEnrolled 
      } 
    });
  } catch (error) {
    res.status(500).json({ error: 'Session validation failed' });
  }
});

// Logout Endpoint
router.post('/logout', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = req.user!;
    if (user.deviceId) {
      await prisma.device.updateMany({
        where: { deviceId: user.deviceId, userId: user.id },
        data: { isActive: false }
      });
    } else {
      await prisma.device.updateMany({
        where: { userId: user.id, isActive: true },
        data: { isActive: false }
      });
    }
    res.json({ success: true, message: 'Logged out successfully' });
  } catch (error) {
    console.error('Logout error:', error);
    res.status(500).json({ error: 'Failed to log out' });
  }
});


import nodemailer from 'nodemailer';

const getTransporter = () => {
  const user = process.env.EMAIL_USER || 'themarketablestore@gmail.com';
  const pass = (process.env.EMAIL_PASS || 'nphzlzhjfdobxxuw').replace(/\s+/g, '');
  return nodemailer.createTransport({
    service: 'gmail',
    auth: { user, pass }
  });
};

router.post('/forgot-password', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email } = req.body;
    if (!email) {
      res.status(400).json({ error: 'Email is required' });
      return;
    }
    
    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      res.json({ message: 'If an account with that email exists, we sent a password reset link.' });
      return;
    }

    const token = jwt.sign({ userId: user.id }, JWT_SECRET, { expiresIn: '1h' });
    const resetLink = `https://themarketablestore.com/login?token=${token}`;

    const mailOptions = {
      from: `"Marketable Support" <${process.env.EMAIL_USER || 'themarketablestore@gmail.com'}>`,
      to: email,
      subject: 'Password Reset Request',
      html: `
        <div style="font-family: sans-serif; max-width: 600px; margin: 0 auto; padding: 20px; border: 1px solid #eee; border-radius: 10px;">
          <h2 style="color: #0B1120;">Password Reset</h2>
          <p>Hello ${user.fullName || 'User'},</p>
          <p>You requested a password reset for your Marketable account. Click the button below to reset your password:</p>
          <div style="text-align: center; margin: 30px 0;">
            <a href="${resetLink}" style="background-color: #2563EB; color: white; padding: 12px 24px; text-decoration: none; border-radius: 6px; font-weight: bold; display: inline-block;">Reset Password</a>
          </div>
          <p style="font-size: 14px; color: #666;">Or copy and paste this link into your browser:</p>
          <p style="font-size: 12px; color: #666; word-break: break-all;">${resetLink}</p>
          <p style="font-size: 14px; color: #999; margin-top: 30px;">This link is valid for 1 hour. If you didn't request this, you can safely ignore this email.</p>
        </div>
      `
    };

    const transporter = getTransporter();
    await transporter.sendMail(mailOptions);
    res.json({ message: 'If an account with that email exists, we sent a password reset link.' });
  } catch (error: any) {
    console.error('Forgot password error:', error);
    const msg = error?.code === 'EAUTH'
      ? 'Email service authentication failed. Invalid Gmail App Password.'
      : (error?.message || 'Failed to process forgot password request');
    res.status(500).json({ error: msg });
  }
});

router.post('/reset-password', async (req: Request, res: Response): Promise<void> => {
  try {
    const { token, newPassword } = req.body;
    if (!token || !newPassword) {
      res.status(400).json({ error: 'Token and new password are required' });
      return;
    }

    const decoded = jwt.verify(token, JWT_SECRET) as { userId: string };
    if (!decoded.userId) {
      res.status(400).json({ error: 'Invalid token' });
      return;
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);
    await prisma.user.update({
      where: { id: decoded.userId },
      data: { password: hashedPassword }
    });

    res.json({ message: 'Password reset successfully' });
  } catch (error) {
    console.error('Reset password error:', error);
    res.status(400).json({ error: 'Invalid or expired token' });
  }
});

export default router;

