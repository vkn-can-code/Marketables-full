import { Router, Request, Response } from 'express';
import Razorpay from 'razorpay';
import crypto from 'crypto';
import { prisma } from '../prisma';
import { authenticateJWT, AuthenticatedRequest } from '../middleware/auth';

const router = Router();

const razorpay = new Razorpay({
  key_id: process.env.RAZORPAY_KEY_ID || 'dummy_key',
  key_secret: process.env.RAZORPAY_KEY_SECRET || 'dummy_secret',
});

// Generate an order for a program purchase
router.post('/create-order', authenticateJWT, async (req: AuthenticatedRequest, res: Response): Promise<void> => {
  try {
    const user = (req as any).user;
    const { programId } = req.body;
    
    if (!programId) {
      res.status(400).json({ error: 'Program ID is required' });
      return;
    }

    const program = await prisma.program.findUnique({ where: { id: programId } });
    if (!program) {
      res.status(404).json({ error: 'Program not found' });
      return;
    }

    // Check if user already has an active subscription for this program
    const existingSub = await prisma.programSubscription.findFirst({
      where: {
        userId: user.id,
        programId: programId,
        status: 'ACTIVE'
      }
    });

    if (existingSub && new Date() < existingSub.endDate) {
      res.status(400).json({ error: 'User already has active access to this program' });
      return;
    }

    // Fetch dynamic pricing from SiteSettings (Admin configured)
    let dynamicPrice = program.price || 4999;
    try {
      const siteSetting = await prisma.siteSetting.findUnique({ where: { key: 'pricing' } });
      if (siteSetting && siteSetting.value) {
        const pricingConfig = JSON.parse(siteSetting.value);
        if (pricingConfig?.premiumTier?.price) {
          dynamicPrice = Number(pricingConfig.premiumTier.price);
        }
      }
    } catch (e) {
      console.warn('Could not fetch dynamic price from SiteSetting, using fallback.');
    }

    const options = {
      amount: dynamicPrice * 100, // INR in paise
      currency: 'INR',
      receipt: `receipt_order_${user.id}_${Date.now()}`,
    };

    const order = await razorpay.orders.create(options);

    // Track the pending subscription intent
    // endDate will be set when payment is successful
    await prisma.programSubscription.create({
      data: {
        userId: user.id,
        programId: program.id,
        razorpayOrderId: order.id,
        status: 'PENDING',
        endDate: new Date() // Temporary, updated on webhook
      }
    });

    res.json({ 
      order, 
      razorpayKeyId: process.env.RAZORPAY_KEY_ID || '' 
    });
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

        // Find the pending subscription
        const subscription = await prisma.programSubscription.findFirst({
          where: { razorpayOrderId: orderId },
          include: { program: true }
        });

        if (subscription) {
          const startDate = new Date();
          const endDate = new Date();
          endDate.setDate(startDate.getDate() + (subscription.program.accessDays || 90));

          await prisma.programSubscription.update({
            where: { id: subscription.id },
            data: { 
              status: 'ACTIVE', 
              razorpayPaymentId: paymentEntity.id,
              startDate: startDate,
              endDate: endDate
            }
          });
          
          // Generate Notification
          await prisma.notification.create({
            data: {
              userId: subscription.userId,
              title: 'Purchase Successful',
              message: `You now have access to ${subscription.program.title} for ${subscription.program.accessDays} days.`
            }
          });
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
