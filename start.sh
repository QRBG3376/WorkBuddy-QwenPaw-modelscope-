#!/bin/bash
set -e
cd "$(dirname "$0")"

echo "🐾 QwenPaw 云端部署"
echo ""

if ! command -v docker &>/dev/null; then
    echo "❌ 请先安装 Docker"
    exit 1
fi

COMPOSE_CMD=$(command -v docker-compose || echo "docker compose")

echo "📥 拉取基础镜像..."
docker pull ghcr.io/tunmax/openclaw_computer:qwenpaw_latest

echo "🔨 构建自定义镜像..."
docker build -t qwenpaw-desktop:latest .

echo "🚀 启动..."
$COMPOSE_CMD up -d

echo ""
echo "============================================"
echo "  🐾 QwenPaw 已启动"
echo "  🌐 noVNC 远程桌面: http://localhost:7860/vnc.html"
echo "  📋 QwenPaw 控制台: http://localhost:8088"
echo ""
echo "  停止: docker compose down"
echo "  日志: docker compose logs -f"
echo "============================================"
