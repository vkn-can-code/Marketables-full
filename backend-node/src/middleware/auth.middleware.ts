import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { prisma } from '../index';

interface AuthRequest extends Request {
  user?: any;
  device?: any;
}

export const requireAuth = async (req: AuthRequest, res: Response, next: NextFunction): Promise<void> => {
  try {
    const authHeader = req.headers.authorization;
    const deviceId = req.headers['x-device-id'] as string; // Must be sent by mobile app

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      res.status(401).json({ error: 'Unauthorized' });
      return;
    }

    if (!deviceId) {
      res.status(400).json({ error: 'Device ID is required for security' });
      return;
    }

    const token = authHeader.split(' ')[1];
    const decoded = jwt.verify(token, process.env.JWT_SECRET || 'fallback_secret') as { id: string, deviceId: string };

    if (decoded.deviceId !== deviceId) {
      res.status(403).json({ error: 'Device ID mismatch. Possible security violation.' });
      return;
    }

    const user = await prisma.user.findUnique({ where: { id: decoded.id } });
    const device = await prisma.device.findUnique({ where: { deviceId } });

    if (!user || !device) {
      res.status(401).json({ error: 'Invalid user or device' });
      return;
    }

    // SINGLE DEVICE LOCKOUT LOGIC
    // If this device is no longer active (e.g. they logged in elsewhere), deny access.
    if (!device.isActive) {
      res.status(403).json({ error: 'Session expired. You have logged in on another device.' });
      return;
    }

    req.user = user;
    req.device = device;
    next();
  } catch (error) {
    res.status(401).json({ error: 'Invalid or expired token' });
    return;
  }
};
