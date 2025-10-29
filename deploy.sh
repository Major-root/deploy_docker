#!/bin/bash

set -e

echo "🚀 Starting Blue/Green Deployment..."

# Check if .env file exists
if [ ! -f .env ]; then
    echo "❌ Error: .env file not found!"
    exit 1
fi

# Load environment variables
source .env

echo "📦 Pulling Docker images..."
docker pull $BLUE_IMAGE
docker pull $GREEN_IMAGE

echo "🧹 Cleaning up old containers..."
docker compose down --remove-orphans

echo "🏗️  Building and starting services..."
docker compose up -d

echo "⏳ Waiting for services to be healthy..."
sleep 10

# Check if services are running
echo "🔍 Checking service health..."
if ! docker ps | grep -q app_blue; then
    echo "❌ Blue service failed to start"
    exit 1
fi

if ! docker ps | grep -q app_green; then
    echo "❌ Green service failed to start"
    exit 1
fi

if ! docker ps | grep -q nginx_lb; then
    echo "❌ Nginx failed to start"
    exit 1
fi

echo "✅ All services are running!"

# Test the deployment
echo "🧪 Testing deployment..."
RESPONSE=$(curl -s -w "\n%{http_code}" http://localhost:8080/version)
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_CODE" != "200" ]; then
    echo "❌ Health check failed with status: $HTTP_CODE"
    exit 1
fi

echo "✅ Service is responding correctly!"
echo "Response: $BODY"

echo ""
echo "🎉 Deployment Complete!"
echo "================================"
echo "📍 Service Endpoints:"
echo "   - Main (via Nginx): http://localhost:8080"
echo "   - Blue (direct):    http://localhost:8081"
echo "   - Green (direct):   http://localhost:8082"
echo ""
echo "🔧 Useful Commands:"
echo "   - View logs:        docker-compose logs -f"
echo "   - Check status:     docker-compose ps"
echo "   - Stop services:    docker-compose down"
echo "   - Restart Nginx:    docker-compose restart nginx"
echo "================================"
