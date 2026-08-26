import { Router, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import bcrypt from 'bcrypt';
import { prisma } from '../prisma';

const router = Router();
const JWT_SECRET = process.env.JWT_SECRET || 'fallback_secret';

// Mobile Login via MSG91 SendOTP Widget
router.post('/widget-login', async (req: Request, res: Response): Promise<void> => {
  try {
    const { token, deviceId, name, email, isRegister } = req.body;

    if (!token || !deviceId) {
      res.status(400).json({ error: 'Token and Device ID are required' });
      return;
    }

    const authKey = process.env.MSG91_AUTH_KEY;
    const url = `https://api.msg91.com/api/v5/widget/verifyAccessToken`;

    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'authkey': authKey || '',
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ "access-token": token })
    });
    const data = await response.json();
    console.log('MSG91 Widget Verify Response:', data);

    if (data.type === 'error' || data.hasError) {
      res.status(400).json({ error: data.message || 'Invalid Token' });
      return;
    }

    // The verified number is typically in data.message if the API follows standard MSG91 conventions, 
    // or data.mobile. If they return a JWT payload inside data.message, we'll try to extract the mobile number.
    // Assuming data.message contains the mobile number for a successful response.
    let mobile = data.mobile || data.message;
    if (typeof data.message === 'string' && data.message.match(/^\d+$/)) {
      mobile = data.message;
    }

    if (!mobile) {
      res.status(400).json({ error: 'Failed to extract mobile number from MSG91 response' });
      return;
    }

    // Ensure phone number has +91 for DB consistency
    const phoneNumberStr = mobile.toString();
    const formattedPhone = phoneNumberStr.startsWith('+') ? phoneNumberStr : '+' + phoneNumberStr;

    // Find or create user
    let user = await prisma.user.findUnique({ where: { phoneNumber: formattedPhone } });

    if (isRegister) {
      if (user) {
        res.status(400).json({ error: 'User with this phone number already exists' });
        return;
      }
      user = await prisma.user.create({
        data: {
          phoneNumber: formattedPhone,
          fullName: name || 'User',
          email: email || undefined,
          role: 'STUDENT'
        }
      });
    } else {
      if (!user) {
        // Fallback for login if user doesn't exist
        user = await prisma.user.create({ data: { phoneNumber: formattedPhone, fullName: name || 'User', role: 'STUDENT' } });
      }
    }

    if (user.isBlocked) {
      res.status(403).json({ error: 'This account has been blocked by the administrator.' });
      return;
    }

    // Find or create device
    let device = await prisma.device.findUnique({ where: { deviceId } });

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

    // Generate strict JWT bound to this device
    const sessionToken = jwt.sign(
      { id: user.id, deviceId: device.deviceId, role: user.role },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Login successful via Widget',
      token: sessionToken,
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        fullName: user.fullName,
        email: user.email,
        role: user.role
      }
    });

  } catch (error) {
    console.error('Widget Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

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
      user = await prisma.user.create({ data: { phoneNumber, role: req.body.devRole || 'STUDENT' } });
    } else if (req.body.devRole) {
      user = await prisma.user.update({ where: { id: user.id }, data: { role: req.body.devRole } });
    }

    if (user.isBlocked) {
      res.status(403).json({ error: 'This account has been blocked by the administrator.' });
      return;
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
      // Re-activate this device if it was previously locked out and reassign to current user
      device = await prisma.device.update({
        where: { id: device.id },
        data: { isActive: true, lastActive: new Date(), userId: user.id }
      });
    }

    // Generate strict JWT bound to this device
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
        phoneNumber: user.phoneNumber,
        role: user.role
      }
    });
  } catch (error) {
    console.error('Mobile Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// MSG91 Widget Verify Token & Login
router.post('/msg91-login', async (req: Request, res: Response): Promise<void> => {
  try {
    const { 'access-token': accessToken, deviceId } = req.body;

    if (!accessToken || !deviceId) {
      res.status(400).json({ error: 'Access token and device ID are required' });
      return;
    }

    const authKey = process.env.MSG91_AUTH_KEY;
    if (!authKey) {
      console.error('MSG91_AUTH_KEY is missing from environment variables');
      res.status(500).json({ error: 'Server misconfiguration' });
      return;
    }

    // Call MSG91 to verify the token
    const msg91Res = await fetch('https://control.msg91.com/api/v5/widget/verifyAccessToken', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        authkey: authKey,
        "access-token": accessToken
      })
    });

    const msg91Data = await msg91Res.json();

    // Msg91 standard response includes message as 'Verified' and mobile number inside message/mobile field 
    // or as a direct property. We assume type === 'success'.
    if (msg91Data.type !== 'success') {
      res.status(401).json({ error: 'OTP verification failed', details: msg91Data });
      return;
    }

    // Usually MSG91 returns the mobile number inside `msg91Data.message`
    // The exact format is something like `{"type":"success","message":"919876543210"}` or `{"message": {"mobile": "..."}}`
    // We will extract it safely.
    let phoneNumber = msg91Data.message?.mobile || msg91Data.mobile || msg91Data.message;
    if (typeof phoneNumber !== 'string') {
      res.status(400).json({ error: 'Could not extract phone number from MSG91 response', details: msg91Data });
      return;
    }

    // Ensure it starts with a plus if missing, or just normalize it depending on your needs.
    // E.g., "+919876543210" vs "919876543210"
    if (!phoneNumber.startsWith('+')) {
      phoneNumber = '+' + phoneNumber;
    }

    // Find or create user
    let user = await prisma.user.findUnique({ where: { phoneNumber } });
    if (!user) {
      user = await prisma.user.create({ data: { phoneNumber } });
    }

    if (user.isBlocked) {
      res.status(403).json({ error: 'This account has been blocked by the administrator.' });
      return;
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
      { id: user.id, deviceId: device.deviceId, role: user.role },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Login successful via MSG91',
      token,
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        role: user.role
      }
    });
  } catch (error) {
    console.error('MSG91 Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});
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

    if (user.isBlocked) {
      res.status(403).json({ error: 'This account has been blocked by the administrator.' });
      return;
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) {
      res.status(401).json({ error: 'Invalid credentials' });
      return;
    }

    // Single Device Lockout for Web
    // In a web browser, we don't have a hardware ID, so we generate a random UUID for this login session
    const crypto = require('crypto');
    const sessionId = 'web-' + crypto.randomUUID();

    // Invalidate all other active sessions (devices) for this user
    await prisma.device.updateMany({
      where: { userId: user.id },
      data: { isActive: false }
    });

    // Create new active session record
    const device = await prisma.device.create({
      data: {
        deviceId: sessionId,
        userId: user.id,
        isActive: true
      }
    });

    const token = jwt.sign(
      { id: user.id, role: user.role, deviceId: device.deviceId },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Web Login successful',
      token,
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
        fullName: user.fullName
      }
    });
  } catch (error) {
    console.error('Web Login error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Web Register - For Students
router.post('/web-register', async (req: Request, res: Response): Promise<void> => {
  try {
    const { email, password, fullName, phoneNumber } = req.body;

    if (!email || !password) {
      res.status(400).json({ error: 'Email and password are required' });
      return;
    }

    const existing = await prisma.user.findFirst({ where: { OR: [{ email }, { phoneNumber }] } });
    if (existing) {
      res.status(400).json({ error: 'User with this email or phone already exists' });
      return;
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = await prisma.user.create({
      data: {
        email,
        password: hashedPassword,
        fullName,
        phoneNumber,
        role: 'STUDENT'
      }
    });

    const crypto = require('crypto');
    const sessionId = 'web-' + crypto.randomUUID();

    const device = await prisma.device.create({
      data: {
        deviceId: sessionId,
        userId: user.id,
        isActive: true
      }
    });

    const token = jwt.sign(
      { id: user.id, role: user.role, deviceId: device.deviceId },
      JWT_SECRET,
      { expiresIn: '30d' }
    );

    res.json({
      message: 'Registration successful',
      token,
      user: {
        id: user.id,
        email: user.email,
        role: user.role,
        fullName: user.fullName
      }
    });
  } catch (error) {
    console.error('Web Register error:', error);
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

// Send OTP via MSG91
router.post('/send-otp', async (req: Request, res: Response): Promise<void> => {
  try {
    let { phoneNumber } = req.body;
    if (!phoneNumber) {
      res.status(400).json({ error: 'Phone number is required' });
      return;
    }
    
    // Format to 91XXXXXXXXXX
    const cleanPhone = phoneNumber.replace(/\D/g, '');
    const mobile = cleanPhone.length === 10 ? '91' + cleanPhone : cleanPhone;

    const authKey = process.env.MSG91_AUTH_KEY;
    if (!authKey) {
      console.error('MSG91_AUTH_KEY is missing from environment variables');
      res.status(500).json({ error: 'Server misconfiguration' });
      return;
    }

    // MSG91 OTP API
    const url = `https://control.msg91.com/api/v5/otp?template_id=${process.env.MSG91_TEMPLATE_ID || 'dummy_template'}&mobile=${mobile}`;
    
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'authkey': authKey,
        'Content-Type': 'application/json'
      }
    });

    const data = await response.json();
    if (data.type === 'error') {
      res.status(400).json({ error: data.message });
      return;
    }

    res.json({ message: 'OTP sent successfully' });
  } catch (error) {
    console.error('Send OTP error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Verify OTP via MSG91
router.post('/verify-otp', async (req: Request, res: Response): Promise<void> => {
  try {
    let { phoneNumber, otp, deviceId } = req.body;
    if (!phoneNumber || !otp || !deviceId) {
      res.status(400).json({ error: 'Phone number, OTP, and deviceId are required' });
      return;
    }

    const cleanPhone = phoneNumber.replace(/\D/g, '');
    const mobile = cleanPhone.length === 10 ? '91' + cleanPhone : cleanPhone;

    const authKey = process.env.MSG91_AUTH_KEY;
    if (!authKey) {
      console.error('MSG91_AUTH_KEY is missing');
      res.status(500).json({ error: 'Server misconfiguration' });
      return;
    }

    const url = `https://control.msg91.com/api/v5/otp/verify?authkey=${authKey}&otp=${otp}&mobile=${mobile}`;
    console.log('Verify OTP URL:', url);
    const msg91Res = await fetch(url, {
      method: 'GET',
      headers: { 'authkey': authKey }
    });

    const msg91Data = await msg91Res.json();
    console.log('MSG91 verify response:', JSON.stringify(msg91Data));
    if (msg91Data.type === 'error') {
      res.status(400).json({ error: msg91Data.message || 'Invalid OTP' });
      return;
    }

    // OTP verified, now login/register
    const formattedPhone = '+' + mobile;
    let user = await prisma.user.findUnique({ where: { phoneNumber: formattedPhone } });
    
    if (!user) {
      user = await prisma.user.create({ data: { phoneNumber: formattedPhone } });
    }

    if (user.isBlocked) {
      res.status(403).json({ error: 'Account blocked.' });
      return;
    }

    // Device logic
    let device = await prisma.device.findUnique({ where: { deviceId } });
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
      message: 'Login successful via OTP',
      token,
      user: {
        id: user.id,
        phoneNumber: user.phoneNumber,
        role: user.role
      }
    });

  } catch (error) {
    console.error('Verify OTP error:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

export default router;
