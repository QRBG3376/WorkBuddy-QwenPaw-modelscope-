#!/bin/bash
# ============================================================
# QwenPaw 容器入口 (云部署包 1.0.0-rc2)
# 启动: Xvfb → XFCE4 → x11vnc → noVNC → QwenPaw
# ============================================================

echo "[entrypoint] === 初始化 ==="

# ---------- root 密码 ----------
/home/qwenpaw/scripts/set-root-password.sh 2>/dev/null || true

# ---------- 清理残留 ----------
rm -f /tmp/.X*-lock /tmp/.X11-unix/X* 2>/dev/null || true

# ---------- machine-id ----------
dbus-uuidgen --ensure 2>/dev/null || true

# ============================================================
# 1. D-Bus
# ============================================================
echo "[entrypoint] 启动 D-Bus..."
mkdir -p /run/dbus 2>/dev/null || true
dbus-daemon --system --fork 2>/dev/null || true
export $(dbus-launch 2>/dev/null) || true

# ============================================================
# 2. Xvfb
# ============================================================
echo "[entrypoint] 启动 Xvfb..."
export DISPLAY=:99
SCREEN_SIZE="${VNC_RESOLUTION:-1280x720}"
SCREEN_DEPTH="${VNC_DEPTH:-24}"
Xvfb :99 -screen 0 "${SCREEN_SIZE}x${SCREEN_DEPTH}" +extension RANDR -noreset &
sleep 2

# ============================================================
# 3. XFCE4 桌面
# ============================================================
echo "[entrypoint] 启动 XFCE4..."
export XDG_CURRENT_DESKTOP=XFCE
export DESKTOP_SESSION=xfce
startxfce4 > /tmp/xfce.log 2>&1 &
XFCE_PID=$!
sleep 3

if ! kill -0 $XFCE_PID 2>/dev/null; then
    echo "[entrypoint] ⚠️ XFCE4 启动失败，日志:"
    tail -10 /tmp/xfce.log 2>/dev/null || true
fi

# ============================================================
# 4. x11vnc
# ============================================================
echo "[entrypoint] 启动 x11vnc..."
x11vnc -display :99 -forever -shared -nopw -quiet -xkb -rfbport 5900 > /tmp/x11vnc.log 2>&1 &
sleep 1

# ============================================================
# 5. noVNC (端口 7860)
# ============================================================
echo "[entrypoint] 启动 noVNC (7860)..."
websockify --web /usr/share/novnc 7860 localhost:5900 > /tmp/novnc.log 2>&1 &
sleep 1

# ============================================================
# 6. QwenPaw 控制台 (端口 8088)
# ============================================================
echo "[entrypoint] 从 Git 恢复配置（如已配置）..."
bash /home/qwenpaw/scripts/git-restore.sh 2>/dev/null || true

echo "[entrypoint] 启动 QwenPaw..."
export PATH="/root/.local/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
cd /app/working 2>/dev/null || cd ~

yes | qwenpaw init --defaults 2>/dev/null || true

qwenpaw app --host 0.0.0.0 --port 8088 > /tmp/qwenpaw.log 2>&1 &
QWENPAW_PID=$!
echo "[entrypoint] QwenPaw PID: $QWENPAW_PID"

# 等 QwenPaw 就绪后自动用 Chrome 打开
echo "[entrypoint] 等待 QwenPaw 就绪..."
for i in $(seq 1 30); do
    if curl -s http://localhost:8088 > /dev/null 2>&1; then
        echo "[entrypoint] QwenPaw 就绪，自动打开 Chrome..."
        DISPLAY=:99 google-chrome --no-sandbox --start-maximized \
            --disable-gpu --disable-dev-shm-usage --disable-software-rasterizer \
            http://localhost:8088 > /tmp/chrome.log 2>&1 &
        break
    fi
    sleep 1
done

# ============================================================
# 7. 自动备份 (本地 + Git 远程)
# ============================================================
BACKUP_INTERVAL="${BACKUP_INTERVAL:-0 */6 * * *}"
BACKUP_SCRIPT="/home/qwenpaw/scripts/auto-backup.sh"
GIT_BACKUP_SCRIPT="/home/qwenpaw/scripts/git-backup.sh"

echo "[entrypoint] 配置自动备份 (本地 + Git)..."
# 每6小时: 本地备份 + Git 远程同步
echo "${BACKUP_INTERVAL} ${BACKUP_SCRIPT} >> /tmp/backup.log 2>&1 && ${GIT_BACKUP_SCRIPT} >> /tmp/git-backup.log 2>&1" | crontab - 2>/dev/null || true
cron 2>/dev/null || true

# 首次备份
bash "$BACKUP_SCRIPT" 2>/dev/null || true
bash "$GIT_BACKUP_SCRIPT" 2>/dev/null || true

# ============================================================
# 状态
# ============================================================
echo ""
echo "============================================"
echo "  QwenPaw 云部署包 1.0.0-rc2"
echo "  QwenPaw 官方版: $(qwenpaw --version 2>/dev/null || echo 'unknown')"
echo "  XFCE4 桌面"
echo "  noVNC: http://0.0.0.0:7860/vnc.html"
echo "  QwenPaw: http://0.0.0.0:8088"
echo "  分辨率: ${SCREEN_SIZE}"
echo "  root 密码: ${ROOT_PASSWORD:-123456}"
echo "============================================"

while true; do sleep 3600; done
