import { prisma } from '../prisma';

const DAILY_LIMIT = 3;
const WEEKLY_LIMIT = 5;

export async function checkAndUpdateLoginLimits(userId: string): Promise<{ allowed: boolean, error?: string }> {
  try {
    const user = await prisma.user.findUnique({ where: { id: userId } });
    if (!user) return { allowed: false, error: 'User not found' };

    // Admins bypass limits
    if (user.role === 'ADMIN' || user.role === 'SUPERADMIN') {
      return { allowed: true };
    }

    const now = new Date();
    // Midnight today
    const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    
    // Start of current week (Sunday)
    const currentWeekStart = new Date(todayStart);
    currentWeekStart.setDate(currentWeekStart.getDate() - currentWeekStart.getDay());

    const u = user as any;
    let dailyLoginCount = u.dailyLoginCount || 0;
    let weeklyLoginCount = u.weeklyLoginCount || 0;
    let lastLoginDate = u.lastLoginDate;
    let lastLoginWeek = u.lastLoginWeek;

    // Reset counters if dates have rolled over
    if (!lastLoginDate || lastLoginDate < todayStart) {
      dailyLoginCount = 0;
    }
    if (!lastLoginWeek || lastLoginWeek < currentWeekStart) {
      weeklyLoginCount = 0;
    }

    // Check limits
    if (dailyLoginCount >= DAILY_LIMIT) {
      return { allowed: false, error: `Daily login limit reached (${DAILY_LIMIT}/${DAILY_LIMIT}). Please try again tomorrow.` };
    }
    if (weeklyLoginCount >= WEEKLY_LIMIT) {
      return { allowed: false, error: `Weekly login limit reached (${WEEKLY_LIMIT}/${WEEKLY_LIMIT}). Please try again next week.` };
    }

    // Update counters
    await (prisma.user as any).update({
      where: { id: userId },
      data: {
        dailyLoginCount: dailyLoginCount + 1,
        weeklyLoginCount: weeklyLoginCount + 1,
        lastLoginDate: now,
        lastLoginWeek: now
      }
    });

    return { allowed: true };
  } catch (error) {
    console.error('Login Limit Check Error:', error);
    return { allowed: false, error: 'Internal server error while checking login limits' };
  }
}
