import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding database...');

  const course = await prisma.course.create({
    data: {
      title: 'Introduction to Marketables',
      description: 'Learn the basics of our platform.',
      modules: {
        create: [
          {
            title: 'Getting Started',
            orderIndex: 1,
            videos: {
              create: [
                {
                  title: 'Welcome Video',
                  videoUrlOrId: 'dummy_url_1',
                  orderIndex: 1,
                  scheduledDate: new Date(),
                  isFree: true,
                },
                {
                  title: 'Platform Overview',
                  videoUrlOrId: 'dummy_url_2',
                  orderIndex: 2,
                  scheduledDate: new Date(new Date().getTime() + 24 * 60 * 60 * 1000), // tomorrow
                  isFree: true,
                }
              ]
            }
          }
        ]
      }
    }
  });

  console.log(`Created dummy course with ID: ${course.id}`);
}

main()
  .catch((e) => {
    console.error(e);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
