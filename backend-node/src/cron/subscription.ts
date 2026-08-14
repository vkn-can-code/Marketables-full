import cron from 'node-cron';
import { prisma } from '../prisma';

// Run every day at 12:00 AM
cron.schedule('0 0 * * *', async () => {
  try {
    console.log('[CRON] Running daily subscription check...');
    const now = new Date();
    
    // 1. Find subscriptions expiring in exactly 5 days
    const fiveDaysFromNow = new Date();
    fiveDaysFromNow.setDate(now.getDate() + 5);
    
    const startOf5thDay = new Date(fiveDaysFromNow.setHours(0, 0, 0, 0));
    const endOf5thDay = new Date(fiveDaysFromNow.setHours(23, 59, 59, 999));
    
    const expiringSoon = await prisma.programSubscription.findMany({
      where: {
        status: 'ACTIVE',
        endDate: {
          gte: startOf5thDay,
          lte: endOf5thDay
        }
      },
      include: { program: true }
    });

    if (expiringSoon.length > 0) {
      const notifications = expiringSoon.map(sub => ({
        userId: sub.userId,
        title: 'Subscription Expiring Soon',
        message: `Your access to ${sub.program.title} will expire in 5 days.`
      }));
      await prisma.notification.createMany({ data: notifications });
      console.log(`[CRON] Sent ${expiringSoon.length} 5-day warning notifications.`);
    }

    // 2. Find subscriptions that just expired (end date is in the past)
    const justExpired = await prisma.programSubscription.findMany({
      where: {
        status: 'ACTIVE',
        endDate: {
          lt: now
        }
      },
      include: { program: true }
    });

    if (justExpired.length > 0) {
      // Mark them as EXPIRED
      await prisma.programSubscription.updateMany({
        where: { id: { in: justExpired.map(s => s.id) } },
        data: { status: 'EXPIRED' }
      });

      const notifications = justExpired.map(sub => ({
        userId: sub.userId,
        title: 'Subscription Expired',
        message: `Your access to ${sub.program.title} has expired.`
      }));
      await prisma.notification.createMany({ data: notifications });
      console.log(`[CRON] Marked ${justExpired.length} subscriptions as EXPIRED and sent notifications.`);
    }

  } catch (error) {
    console.error('[CRON] Error during subscription check:', error);
  }
});
