@echo off
REM Compila la version web y la sube a Vercel (Windows).
REM Requisitos: Flutter, Node.js y "npm i -g vercel" + "vercel login" (una sola vez).
call flutter build web --release || exit /b 1
copy /Y deploy\vercel.json build\web\vercel.json
cd build\web
call vercel --prod
