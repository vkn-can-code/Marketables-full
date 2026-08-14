const fs = require('fs');
const path = require('path');

const files = [
  'src/pages/student/StudentLayout.tsx',
  'src/layouts/AdminLayout.tsx',
  'src/pages/DownloadApp.tsx',
  'src/pages/PaymentSuccess.tsx',
  'src/pages/student/SubscriptionCheckout.tsx',
  'src/pages/student/VideoPlayerView.tsx',
  'src/utils/alert.ts',
  'index.html'
];

for (const file of files) {
  const fullPath = path.join('c:/Users/vivek/Documents/Era Projects/marketables/Latest Maketables/web-react', file);
  if (fs.existsSync(fullPath)) {
    let content = fs.readFileSync(fullPath, 'utf8');
    content = content.replace(/LearnPro/g, 'Marketable');
    content = content.replace(/Marketables/g, 'Marketable');
    content = content.replace(/marketables:\/\//g, 'marketable://');
    content = content.replace(/<title>web-react<\/title>/g, '<title>Marketable</title>');
    fs.writeFileSync(fullPath, content);
    console.log('Updated ' + file);
  }
}
