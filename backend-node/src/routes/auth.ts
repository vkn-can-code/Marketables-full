import { Router, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import bcrypt from 'bcrypt';
import { prisma } from '../prisma';

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'fallback_secret';

// Mobile Login - Receives SIM verified phone number and unique Device ID
router.post('/login', async (req: Request, res: Response): Promise<void> => {
  try {
    const { phoneNumber, deviceId } = req.body;

    if (!phoneNumber || !deviceId) {
      res.status(400).json({ error: 'Phone number and device ID are required' });
      return;
    }

    // Find or create user
    let user = await prisma.user.findUnique({ where: { phoneNumber } });
    if (!user) {
      user = await prisma.user.create({ data: { phoneNumber } });
    }

    // Find or create device
    let device = await prisma.device.findUnique({ where: { deviceId } });

    // SINGLE DEVICE LOCKOUT: 
    // Set all other devices for this user to inactive.
    await prisma.device.updateMany({
      where: { userId: user.id, id: { not: device?.id } },
      data: { isActive: false }
    });

    if (!device) {
      device = await prisma.device.create({
        data: {
          deviceId,
          userId: user.id,
          isActive: true
        }
      });
    } else {
      // Re-activate this device if it was previously locked out
      device = await prisma.device.update({
        where: { id: device.id },
        data: { isActive: true, lastActive: new Date() }
      });
    }

    // Generate strict JWT bound to this device
    const token = jwt.sign(
      { id: user.id, deviceId: device.deviceId, role: user.role, isPremium: user.isPremium },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Login successful',
      token,
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        role: user.role,
        isPremium: user.isPremium
      }
    });
  } catch (error) {
    console.error('Mobile Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Web Login - Uses Email and Password for Admin/Faculty
router.post('/web-login', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      res.status(400).json({ error: 'Email and password are required' });
      return;
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user || !user.password) {
      res.status(401).json({ error: 'Invalid credentials' });
      return;
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      res.status(401).json({ error: 'Invalid credentials' });
      return;
    }

    if (user.role === 'STUDENT') {
      res.status(403).json({ error: 'Students cannot access the web portal' });
      return;
    }

    const token = jwt.sign(
      { id: user.id, role: user.role, isPremium: user.isPremium },
      JWT_SECRET,
      { expiresIn: '1d' }
    );

    res.json({
      message: 'Web Login successful',
      token,
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
      }
    });
  } catch (error) {
    console.error('Web Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Utility to create first SuperAdmin (Temporary Endpoint)
router.post('/setup-admin', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password } = req.body;
    const existing = await prisma.user.findFirst({ where: { role: 'SUPERADMIN' } });
    if (existing) {
      res.status(400).json({ error: 'Superadmin already exists' });
      return;
    }
    const hashedPassword = await bcrypt.hash(password, 10);
    const superadmin = await prisma.user.create({
      data: { email, password: hashedPassword, role: 'SUPERADMIN' }
    });
    res.json({ message: 'SuperAdmin created successfully', id: superadmin.id });
  } catch (error) {
    res.status(500).json({ error: 'Failed to create SuperAdmin' });
  }
});

export default router;
