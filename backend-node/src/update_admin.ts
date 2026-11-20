import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcrypt';

const prisma = new PrismaClient();

async function main() {
  const hashedPassword = await bcrypt.hash('admin123', 10);
  const user = await prisma.user.update({
    where: { phoneNumber: '+919400357308' },
    data: {
      email: 'admin@edustream.io',
      password: hashedPassword
    }
  });
  console.log('Updated user:', user.email);
}

main().catch(console.error).finally(() => prisma.$disconnect());
