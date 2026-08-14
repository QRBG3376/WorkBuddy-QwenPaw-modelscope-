##############################################################
# WorkBuddy-QwenPaw-modelscope-
# 在 openclaw_computer 上打的旧版本补丁
# 叠加: QwenPaw 最新版 + Chrome 固定版(151.0.7922.108-1)
#
# 公开仓库: https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-
# ⚠️ 本项目不保证稳定运行，仅供学习和实验用途
# 🤖 由 WorkBuddy AI 辅助创建
##############################################################

FROM ghcr.io/tunmax/openclaw_computer:qwenpaw_latest

LABEL maintainer="QRBG"
LABEL description="QwenPaw 最新版 + 桌面 + Chrome + noVNC"
LABEL deploy-version="1.0.0-rc3"
LABEL ai-assisted="true"
LABEL repo="https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-"
LABEL based-on="ghcr.io/tunmax/openclaw_computer:qwenpaw_latest"

USER root
ENV DEBIAN_FRONTEND=noninteractive

# ============================================================
# 0. 修复 apt 源（基础镜像可能在 /etc/apt/sources.list 或 sources.list.d/*.sources (deb822)）
#    ModelScope 香港构建机无法访问清华源 (403)，统一替换为阿里云镜像
# ============================================================
RUN apt_source_files=$(find /etc/apt -type f \( -name '*.list' -o -name '*.sources' \) 2>/dev/null); \
    for f in $apt_source_files; do \
      sed -i 's|mirrors.tuna.tsinghua.edu.cn|mirrors.aliyun.com|g' "$f" 2>/dev/null || true; \
    done; \
    apt-get update

# ============================================================
# 1. 升级 Google Chrome 到固定版本 (151.0.7922.108-1)
#    使用 apt 仓库 pool 中的具体版本 deb，保证构建可复现
# ============================================================
ARG CHROME_VERSION=151.0.7922.108-1
RUN wget -q -O /tmp/chrome.deb "https://dl.google.com/linux/chrome/deb/pool/main/g/google-chrome-stable/google-chrome-stable_${CHROME_VERSION}_amd64.deb" && \
    apt-get install -y /tmp/chrome.deb || apt-get install -yf && \
    rm -f /tmp/chrome.deb && \
    rm -rf /var/lib/apt/lists/*

# ============================================================
# 2. 升级 QwenPaw 到指定版本 (固定版本，保证构建可复现)
#    最新版本查询: https://pypi.org/pypi/qwenpaw/json
# ============================================================
ARG QWENPAW_VERSION=2.1.0
RUN curl -fsSL https://qwenpaw.agentscope.io/install.sh | bash -s -- --version ${QWENPAW_VERSION}
ENV PATH="/root/.local/bin:$PATH"

# ============================================================
# 3. 安装 rsync (Chrome 配置修复用)
# ============================================================
RUN apt-get update && \
    apt-get install -y --no-install-recommends rsync && \
    rm -rf /var/lib/apt/lists/*

# ============================================================
# 4. 复制增强脚本
# ============================================================
COPY scripts/ /opt/qwenpaw-scripts/
RUN chmod +x /opt/qwenpaw-scripts/*.sh

# ============================================================
# 5. 接入 openclaw_computer 启动流程
#    通过 /root/bz-startup/main.sh 自动执行
# ============================================================
RUN mkdir -p /root/bz-startup && \
    echo '#!/bin/bash' > /root/bz-startup/main.sh && \
    echo '# WorkBuddy 增强脚本 (自动生成)' >> /root/bz-startup/main.sh && \
    echo '' >> /root/bz-startup/main.sh && \
    echo '# 修复 Chrome 个人资料错误 (SingletonLock/Local State)' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/fix-chrome-profile.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    echo '# 设置 root 密码 (读取 ROOT_PASSWD 环境变量, 默认 123456)' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/set-root-password.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    chmod +x /root/bz-startup/main.sh

EXPOSE 7860

# 沿用原镜像 entrypoint (内置桌面+noVNC+备份恢复)
ENTRYPOINT ["/entrypoint.sh"]
