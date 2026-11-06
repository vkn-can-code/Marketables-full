import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  const user = await prisma.user.findUnique({
    where: { phoneNumber: '+919400357308' }
  });
  if (user) {
    const result = await prisma.device.updateMany({
      where: { userId: user.id },
      data: { isActive: false }
    });
    console.log('Cleared all sessions for user ' + user.phoneNumber + ' - updated ' + result.count + ' devices');
  } else {
    console.log('User not found');
  }
}

main().catch(console.error).finally(() => prisma.$disconnect());
