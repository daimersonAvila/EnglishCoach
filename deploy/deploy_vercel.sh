#!/usr/bin/env bash
# Compila la version web y la sube a Vercel (Mac/Linux).
set -e
flutter build web --release
cp deploy/vercel.json build/web/vercel.json
cd build/web
vercel --prod
