#!/bin/bash
# ============================================================
# 修复 Chrome "个人资料错误" 问题
# 容器重启后 SingletionLock / Local State 可能损坏
# ============================================================

CHROME_CONFIG="/root/.config/google-chrome"

echo "[fix-chrome] 检查 Chrome 配置文件..."

if [ ! -d "$CHROME_CONFIG" ]; then
    echo "[fix-chrome] 配置目录不存在，跳过"
    exit 0
fi

# 1. 删除锁文件（最常见的"个人资料错误"原因）
for lockfile in \
    "$CHROME_CONFIG/SingletonLock" \
    "$CHROME_CONFIG/SingletonSocket" \
    "$CHROME_CONFIG/SingletonCookie"; do
    if [ -f "$lockfile" ]; then
        echo "[fix-chrome] 移除锁文件: $lockfile"
        rm -f "$lockfile"
    fi
done

# 2. 修复 Local State（如果 JSON 损坏）
LOCAL_STATE="$CHROME_CONFIG/Local State"
if [ -f "$LOCAL_STATE" ]; then
    if ! python3 -c "import json; json.load(open('$LOCAL_STATE'))" 2>/dev/null; then
        echo "[fix-chrome] Local State 损坏，重置..."
        rm -f "$LOCAL_STATE"
    fi
fi

# 3. 清理可能的残留 socket
find "$CHROME_CONFIG" -maxdepth 1 -name "Singleton*" -delete 2>/dev/null

# 4. 修复 Chrome 安全存储（密钥环问题）
# 容器里没有 gnome-keyring，Chrome 会弹警告，忽略即可
export CHROME_FLAGS="--password-store=basic"

echo "[fix-chrome] ✅ Chrome 配置文件修复完成"
