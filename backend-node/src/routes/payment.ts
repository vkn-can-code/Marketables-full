import { Router, Request, Response } from 'express';
import Razorpay from 'razorpay';
import crypto from 'crypto';
import { prisma } from '../prisma';
import { requireAuth } from '../middleware/auth.middleware';

const router = Router();

const razorpay = new Razorpay({
  key_id: process.env.RAZORPAY_KEY_ID || 'dummy_key',
  key_secret: process.env.RAZORPAY_KEY_SECRET || 'dummy_secret',
});

// Generate an order for premium upgrade
router.post('/create-order', requireAuth, async (req: Request, res: Response): Promise<void> => {
  try {
    const user = (req as any).user;
    
    if (user.isPremium) {
      res.status(400).json({ error: 'User is already premium' });
      return;
    }

    const options = {
      amount: 4999 * 100, // Example: 4999 INR in paise
      currency: 'INR',
      receipt: `receipt_order_${user.id}_${Date.now()}`,
    };

    const order = await razorpay.orders.create(options);

    // Track the pending subscription intent
    await prisma.subscription.create({
      data: {
        userId: user.id,
        razorpayOrderId: order.id,
        status: 'pending'
      }
    });

    res.json({ order });
  } catch (error) {
    console.error('Create order error:', error);
    res.status(500).json({ error: 'Failed to create Razorpay order' });
  }
});

// Webhook endpoint to verify payment
router.post('/webhook', async (req: Request, res: Response): Promise<void> => {
  const secret = process.env.RAZORPAY_WEBHOOK_SECRET || 'dummy_webhook_secret';

  const signature = req.headers['x-razorpay-signature'] as string;

  try {
    const expectedSignature = crypto
      .createHmac('sha256', secret)
      .update(JSON.stringify(req.body))
      .digest('hex');

    if (expectedSignature === signature) {
      const event = req.body;

      if (event.event === 'payment.captured' || event.event === 'order.paid') {
        const paymentEntity = event.payload.payment.entity;
        const orderId = paymentEntity.order_id;

        // Find the pending subscription and update user to premium
        const subscription = await prisma.subscription.findFirst({
          where: { razorpayOrderId: orderId }
        });

        if (subscription) {
          await prisma.$transaction([
            prisma.subscription.update({
              where: { id: subscription.id },
              data: { status: 'active', razorpayPaymentId: paymentEntity.id }
            }),
            prisma.user.update({
              where: { id: subscription.userId },
              data: { isPremium: true }
            })
          ]);
        }
      }
      res.status(200).json({ status: 'ok' });
    } else {
      res.status(400).json({ error: 'Invalid signature' });
    }
  } catch (error) {
    console.error('Webhook error:', error);
    res.status(500).json({ error: 'Webhook processing failed' });
  }
});

export default router;
