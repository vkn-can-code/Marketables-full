const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcrypt');

const prisma = new PrismaClient();

async function main() {
  try {
    let users = await prisma.user.findMany({ select: { email: true, role: true } });
    console.log("Current users:", JSON.stringify(users, null, 2));
    
    // Check if there's any superadmin
    if (!users.some(u => u.role === 'SUPERADMIN')) {
      console.log("No SUPERADMIN found. Creating one...");
      const hashedPassword = await bcrypt.hash('admin123', 10);
      await prisma.user.create({
        data: {
          email: 'admin@edustream.io',
          password: hashedPassword,
          role: 'SUPERADMIN'
        }
      });
      console.log("Created admin@edustream.io (admin123)");
    }

    // Check if there's any student
    if (!users.some(u => u.role === 'STUDENT' && u.email)) {
       console.log("No STUDENT with email found. Creating one...");
       const hashedPassword = await bcrypt.hash('student123', 10);
       await prisma.user.create({
         data: {
           email: 'student@edustream.io',
           password: hashedPassword,
           role: 'STUDENT',
           isPremium: true
         }
       });
       console.log("Created student@edustream.io (student123)");
    }
    
    console.log("DONE");
  } catch (e) {
    console.error("ERROR:", e.message);
  } finally {
    await prisma.$disconnect();
  }
}

main();
