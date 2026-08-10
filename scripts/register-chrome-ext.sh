#!/bin/bash
# ============================================================
# 注册预装的 Chrome 扩展
# 用 --load-extension 启动一次 Chrome 无头模式，
# Chrome 会自动把扩展写入 Secure Preferences，下次正常启动即识别
# ============================================================

EXT_SRC="/opt/chrome-extensions/dokobot"
CHROME_CONFIG="/root/.config/google-chrome"
EXT_ID="dlbiigchkpmpijahmlofleeemiomaneo"
PREFS_FILE="$CHROME_CONFIG/Default/Preferences"

echo "[register-ext] ========== 注册 Chrome 扩展 =========="

# 检查扩展源
if [ ! -f "$EXT_SRC/manifest.json" ]; then
    echo "[register-ext] 扩展文件不存在，跳过"
    exit 0
fi

# 检查是否已经注册过
if [ -f "$PREFS_FILE" ]; then
    if grep -q "$EXT_ID" "$PREFS_FILE" 2>/dev/null; then
        echo "[register-ext] DokoBot 扩展已注册，跳过"
        exit 0
    fi
fi

echo "[register-ext] 触发 Chrome 加载扩展..."

# 用 Xvfb 虚拟显示跑一次 Chrome 无头模式，加载扩展
# Chrome 会自动写入 Secure Preferences
export DISPLAY="${DISPLAY:-:99}"
Xvfb "$DISPLAY" -screen 0 1280x720x24 &>/dev/null &
XVFB_PID=$!
sleep 1

# 启动 Chrome 加载扩展，打开 about:blank 然后退出
timeout 15 google-chrome \
    --no-sandbox \
    --disable-gpu \
    --disable-dev-shm-usage \
    --user-data-dir="$CHROME_CONFIG" \
    --load-extension="$EXT_SRC" \
    --no-first-run \
    --no-default-browser-check \
    about:blank &>/dev/null &
CHROME_PID=$!

# 等 Chrome 完成初始化
sleep 5

# 关闭 Chrome
kill $CHROME_PID 2>/dev/null
wait $CHROME_PID 2>/dev/null
sleep 2

# 关闭 Xvfb
kill $XVFB_PID 2>/dev/null
wait $XVFB_PID 2>/dev/null

# 验证注册结果
if [ -f "$PREFS_FILE" ] && grep -q "$EXT_ID" "$PREFS_FILE" 2>/dev/null; then
    echo "[register-ext] ✅ DokoBot 扩展注册成功"
else
    echo "[register-ext] ⚠️ 自动注册可能失败，请手动通过 noVNC 加载扩展"
fi

echo "[register-ext] ========== 完成 =========="
