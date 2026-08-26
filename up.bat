@echo off
echo Starting Backend...
start cmd /k "cd backend-node && npm run dev"

echo Starting Admin Web...
start cmd /k "cd web-react && npm run dev"

echo Starting Flutter App...
start cmd /k "cd mobile_flutter && flutter run -d chrome --web-browser-flag=--ignore-certificate-errors"

echo All services started!
