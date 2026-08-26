import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { Role } from '@prisma/client';

export interface AuthenticatedRequest extends Request {
  user?: {
    id: string;
    role: Role;
    deviceId?: string;
  };
}

export const authenticateJWT = (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
  const authHeader = req.headers.authorization;

  if (authHeader && authHeader.startsWith('Bearer ')) {
    const token = authHeader.split(' ')[1];

    const secret = process.env.JWT_SECRET || 'fallback_secret';
    jwt.verify(token, secret, async (err: any, decoded: any) => {
      if (err) {
        return res.status(403).json({ error: 'Invalid or expired token' });
      }

      // Check single device lockout if deviceId is present
      if (decoded.deviceId) {
        const { prisma } = require('../prisma');
        const activeDevice = await prisma.device.findFirst({
          where: { deviceId: decoded.deviceId, userId: decoded.id, isActive: true }
        });

        if (!activeDevice) {
          return res.status(401).json({ error: 'Session expired or logged in from another device', logoutRequired: true });
        }
      }

      req.user = decoded;
      next();
    });
  } else {
    res.status(401).json({ error: 'Authorization header missing or malformed' });
  }
};

export const authorizeRoles = (...allowedRoles: Role[]) => {
  return (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    if (!req.user) {
      return res.status(401).json({ error: 'Not authenticated' });
    }

    if (req.user.role === 'SUPERADMIN') {
      return next(); // SUPERADMIN can do anything
    }

    if (allowedRoles.includes(req.user.role)) {
      next();
    } else {
      res.status(403).json({ error: 'Forbidden: Insufficient privileges' });
    }
  };
};
