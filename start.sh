#!/bin/bash
set -e
cd "$(dirname "$0")"

echo "🐾 QwenPaw 本地部署"
echo ""

if ! command -v docker &>/dev/null; then
    echo "❌ 请先安装 Docker"
    exit 1
fi

COMPOSE_CMD=$(command -v docker-compose || echo "docker compose")

# 检查 .env 是否存在
if [ ! -f .env ]; then
    echo "⚠️  未找到 .env 文件，从模板创建..."
    cp .env.example .env
    echo "❗ 请编辑 .env 填入 MODELSCOPE_API_KEY 后重新运行"
    exit 1
fi

echo "📥 拉取基础镜像..."
docker pull ghcr.io/tunmax/openclaw_computer:qwenpaw_latest

echo "🔨 构建自定义镜像..."
docker build -t qwenpaw-desktop:latest .

echo "🚀 启动..."
# 本地部署使用 docker-compose.local.yml（127.0.0.1 绑定，无高权限）
$COMPOSE_CMD -f docker-compose.local.yml up -d

NOVNC_PORT=$(grep -E '^NOVNC_PORT=' .env 2>/dev/null | cut -d= -f2 || echo "")
NOVNC_PORT="${NOVNC_PORT:-7860}"

echo ""
echo "============================================"
echo "  🐾 QwenPaw 已启动"
echo "  🌐 noVNC 远程桌面: http://localhost:${NOVNC_PORT}/vnc.html"
echo ""
echo "  停止: docker compose down"
echo "  日志: docker compose logs -f"
echo "============================================"
