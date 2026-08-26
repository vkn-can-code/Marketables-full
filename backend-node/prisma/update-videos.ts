import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  console.log('Updating video URLs to valid test streams...');

  await prisma.video.updateMany({
    data: {
      videoUrlOrId: 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
      videoType: 'CLOUDFLARE'
    }
  });

  console.log('Successfully updated video URLs.');
}

main()
  .catch((e) => {
    console.error(e);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
