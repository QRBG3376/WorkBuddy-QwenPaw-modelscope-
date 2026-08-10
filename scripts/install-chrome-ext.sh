#!/bin/bash
# ============================================================
# 离线安装 Chrome 扩展
# 国内无法访问 Chrome Web Store，通过 crxsoso 镜像源下载 CRX
# ============================================================

EXT_DIR="/opt/chrome-extensions"
CHROME_EXT_DIR="/root/.config/google-chrome/Default/Extensions"

echo "[chrome-ext] ========== Chrome 扩展离线安装 =========="

mkdir -p "$EXT_DIR" "$CHROME_EXT_DIR"

# ----------------------------------------------------------
# 安装单个扩展
# ----------------------------------------------------------
install_extension() {
    local ext_id="$1"
    local ext_name="$2"
    local crx_url="$3"
    local crx_file="$EXT_DIR/${ext_id}.crx"
    local ext_path="$CHROME_EXT_DIR/$ext_id"

    # 已安装则跳过
    if [ -d "$ext_path" ] && [ "$(ls -A "$ext_path" 2>/dev/null)" ]; then
        echo "[chrome-ext] $ext_name 已安装，跳过"
        return 0
    fi

    echo "[chrome-ext] 下载 $ext_name ..."
    curl -sL --connect-timeout 15 --max-time 120 -o "$crx_file" "$crx_url" 2>/dev/null

    if [ -s "$crx_file" ]; then
        echo "[chrome-ext] 解压安装 $ext_name ..."
        mkdir -p "$ext_path"
        unzip -o "$crx_file" -d "$ext_path" 2>/dev/null || true
        echo "[chrome-ext] ✅ $ext_name 安装完成"
    else
        echo "[chrome-ext] ❌ $ext_name 下载失败"
    fi

    rm -f "$crx_file"
}

# ----------------------------------------------------------
# DokoBot v0.3.1 — crxsoso 国内镜像
# Chrome Web Store ID: dlbiigchkpmpijahmlofleeemiomaneo
# ----------------------------------------------------------
DOKOBOT_CRX="https://c2.crxsoso.com/crx/blobs/AUU14H_LsuYzZ_rjIWdgSy8k5gcv0FHVcW-dh3PKwFfDFh2Oi7vPULKDxF04EyBc_2DJqW7meViUkvlV09fqbbcDS6rb5G0ssWXpTgAQOblDZJjAPqh4aKpkZX4LxusH6joAxlKa5fMZiK-sCjnEtIb7punEFOcsr7dK/DLBIIGCHKPMPIJAHMLOFLEEEMIOMANEO_0_3_1_0.crx"

install_extension "dlbiigchkpmpijahmlofleeemiomaneo" "DokoBot" "$DOKOBOT_CRX"

# ----------------------------------------------------------
# Chrome 扩展策略（允许离线扩展运行）
# ----------------------------------------------------------
POLICY_DIR="/etc/opt/chrome/policies/managed"
mkdir -p "$POLICY_DIR"

cat > "$POLICY_DIR/extension_policy.json" << 'POLICYEOF'
{
    "ExtensionInstallForcelist": [],
    "ExtensionInstallSources": ["*"],
    "DeveloperToolsAvailability": 1
}
POLICYEOF

echo "[chrome-ext] ========== 完成 =========="
