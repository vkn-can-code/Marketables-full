const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();
prisma.video.findMany({ take: 5 }).then(console.log).finally(() => prisma.$disconnect());
