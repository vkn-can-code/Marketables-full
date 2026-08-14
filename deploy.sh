#!/bin/bash

# Extract files
mkdir -p /root/marketables
cd /root
tar -xzf marketables.tar.gz -C /root/marketables/

# Backend Setup
echo "Building backend..."
cd /root/marketables/backend-node
npm install
npx prisma generate
npm run build
pm2 delete backend || true
pm2 start build/index.js --name "backend"

# Frontend Setup
echo "Building frontend..."
cd /root/marketables/web-react
npm install
npm run build
pm2 delete frontend || true
pm2 serve dist 6667 --name "frontend" --spa

pm2 save
