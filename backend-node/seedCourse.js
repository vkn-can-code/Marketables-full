const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function main() {
  let course = await prisma.course.findFirst();
  if (!course) {
    console.log("No course found! Creating a dummy course...");
    course = await prisma.course.create({
      data: {
        title: "Trading Mastery Program",
        description: "Learn to trade from scratch.",
        modules: {
          create: [
            {
              title: "Module 1: The Basics",
              orderIndex: 0,
              videos: {
                create: [
                  {
                    title: "Introduction to Trading",
                    videoType: "YOUTUBE",
                    videoUrlOrId: "dQw4w9WgXcQ", // Rick Roll placeholder for testing
                    orderIndex: 0,
                    isFree: true,
                    scheduledDate: new Date()
                  },
                  {
                    title: "Candlesticks Explained",
                    videoType: "YOUTUBE",
                    videoUrlOrId: "dQw4w9WgXcQ",
                    orderIndex: 1,
                    isFree: true,
                    scheduledDate: new Date() // Same day
                  }
                ]
              }
            }
          ]
        }
      }
    });
    console.log("Course created:", course.title);
  } else {
    console.log("Course already exists:", course.title);
  }
}

main().finally(() => prisma.$disconnect());
