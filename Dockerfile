##############################################################
# WorkBuddy-QwenPaw-modelscope-
# 在 openclaw_computer 上打的旧版本补丁
# 叠加: QwenPaw 最新版 + Chrome 最新版 + DokoBot
#
# 公开仓库: https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-
# 备份仓库: QRBG3376/QwenPaw-backup (Private)
# ⚠️ 本项目不保证稳定运行，仅供学习和实验用途
# 🤖 由 WorkBuddy AI 辅助创建
##############################################################

FROM ghcr.io/tunmax/openclaw_computer:qwenpaw_latest

LABEL maintainer="QRBG"
LABEL description="QwenPaw 最新版 + 桌面 + Chrome + DokoBot + noVNC + Git 远程备份"
LABEL deploy-version="3.1.0"
LABEL ai-assisted="true"
LABEL repo="https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-"
LABEL based-on="ghcr.io/tunmax/openclaw_computer:qwenpaw_latest"

USER root
ENV DEBIAN_FRONTEND=noninteractive

# ============================================================
# 0. 修复 apt 源（基础镜像用清华源，ModelScope 香港构建机 403）
# ============================================================
RUN sed -i 's|http://mirrors.tuna.tsinghua.edu.cn|http://mirrors.aliyun.com|g' /etc/apt/sources.list && \
    sed -i 's|https://mirrors.tuna.tsinghua.edu.cn|http://mirrors.aliyun.com|g' /etc/apt/sources.list && \
    rm -f /etc/apt/sources.list.d/*tuna* 2>/dev/null; \
    apt-get update

# ============================================================
# 1. 升级 Google Chrome 到最新稳定版
# ============================================================
RUN wget -q -O /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb && \
    apt-get install -y /tmp/chrome.deb || apt-get install -yf && \
    rm -f /tmp/chrome.deb && \
    rm -rf /var/lib/apt/lists/*

# ============================================================
# 2. 升级 QwenPaw 到官方最新版
# ============================================================
RUN curl -fsSL https://qwenpaw.agentscope.io/install.sh | bash
ENV PATH="/root/.local/bin:$PATH"

# ============================================================
# 3. 安装 Git (远程备份用)
# ============================================================
RUN apt-get update && \
    apt-get install -y --no-install-recommends git rsync && \
    rm -rf /var/lib/apt/lists/*

# ============================================================
# 4. 安装 DokoBot CLI + Native Bridge
#    使用 npmmirror 国内镜像源
# ============================================================
RUN npm i -g @dokobot/cli@latest --registry=https://registry.npmmirror.com && \
    npx dokobot install-bridge 2>/dev/null || true

# ============================================================
# 5. 下载 DokoBot Chrome 扩展 CRX + 注册到 Chrome
#    Chrome 官方机制 (Linux only):
#    /usr/share/google-chrome/extensions/<ID>.json
#    指定 external_crx 路径 + external_version
#    Chrome 启动时自动安装，无需改 Secure Preferences
# ============================================================
RUN mkdir -p /opt/chrome-extensions /usr/share/google-chrome/extensions && \
    curl -sL --connect-timeout 15 --max-time 120 \
        -o /opt/chrome-extensions/dokobot.crx \
        "https://c2.crxsoso.com/crx/blobs/AUU14H_LsuYzZ_rjIWdgSy8k5gcv0FHVcW-dh3PKwFfDFh2Oi7vPULKDxF04EyBc_2DJqW7meViUkvlV09fqbbcDS6rb5G0ssWXpTgAQOblDZJjAPqh4aKpkZX4LxusH6joAxlKa5fMZiK-sCjnEtIb7punEFOcsr7dK/DLBIIGCHKPMPIJAHMLOFLEEEMIOMANEO_0_3_1_0.crx" && \
    echo '{"external_crx":"/opt/chrome-extensions/dokobot.crx","external_version":"0.3.1"}' \
        > /usr/share/google-chrome/extensions/dlbiigchkpmpijahmlofleeemiomaneo.json && \
    chmod 644 /usr/share/google-chrome/extensions/dlbiigchkpmpijahmlofleeemiomaneo.json && \
    echo "DokoBot CRX downloaded + Chrome external extension registered"

# ============================================================
# 6. 复制增强脚本
# ============================================================
COPY scripts/ /opt/qwenpaw-scripts/
RUN chmod +x /opt/qwenpaw-scripts/*.sh

# ============================================================
# 7. 接入 openclaw_computer 启动流程
#    通过 /root/bz-startup/main.sh 自动执行
# ============================================================
RUN mkdir -p /root/bz-startup && \
    echo '#!/bin/bash' > /root/bz-startup/main.sh && \
    echo '# WorkBuddy 增强脚本 (自动生成)' >> /root/bz-startup/main.sh && \
    echo '' >> /root/bz-startup/main.sh && \
    echo '# 修复 Chrome 个人资料错误 (SingletionLock/Local State)' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/fix-chrome-profile.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    echo '' >> /root/bz-startup/main.sh && \
    echo '# Git 远程备份' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/git-restore.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/git-backup-daemon.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    chmod +x /root/bz-startup/main.sh

EXPOSE 7860

# 沿用原镜像 entrypoint (内置桌面+noVNC+备份恢复)
ENTRYPOINT ["/entrypoint.sh"]
