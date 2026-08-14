const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function updateAdmin() {
  const result = await prisma.user.updateMany({
    where: { role: { in: ['SUPERADMIN', 'ADMIN'] } },
    data: { phoneNumber: '+910000000000' }
  });
  console.log('Updated users:', result.count);
}

updateAdmin().then(() => console.log('Done'));
