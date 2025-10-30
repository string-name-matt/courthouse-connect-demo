#!/bin/bash

# --- Config ---
VERSION="1.0.1"
VERSION_JSON_PATH="./version.json"
BUILD_DIR="./build/web"
APP_NAME="Courthouse Connect"

echo "🚀 Starting $APP_NAME web deployment..."

# --- Step 1: Update version.json ---
echo "{ \"version\": \"$VERSION\" }" > $VERSION_JSON_PATH
echo "📦 version.json updated to $VERSION"

# --- Step 2: Build Flutter Web ---
echo "🏗️  Building Flutter web app with version: $VERSION"
flutter build web --dart-define=APP_VERSION=$VERSION

# --- Step 3: Copy version.json into web build output ---
cp $VERSION_JSON_PATH $BUILD_DIR/version.json
echo "📄 version.json copied to $BUILD_DIR"

# --- Step 4: Deploy to Firebase ---
#echo "🚀 Deploying to Firebase Hosting..."
#firebase deploy --only hosting

echo "✅ Deployment complete! Deployed version: $VERSION"
