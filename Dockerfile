##############################################################
# WorkBuddy-QwenPaw-modelscope-
# 在 openclaw_computer 上打的旧版本补丁
# 叠加: QwenPaw 最新版 + Chrome 固定版(151.0.7922.108-1) + DokoBot
#
# 公开仓库: https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-
# 备份仓库: QRBG3376/QwenPaw-backup (Private)
# ⚠️ 本项目不保证稳定运行，仅供学习和实验用途
# 🤖 由 WorkBuddy AI 辅助创建
##############################################################

FROM ghcr.io/tunmax/openclaw_computer:qwenpaw_latest

LABEL maintainer="QRBG"
LABEL description="QwenPaw 最新版 + 桌面 + Chrome + DokoBot + noVNC"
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
# 2. 升级 QwenPaw 到官方最新版
# ============================================================
RUN curl -fsSL https://qwenpaw.agentscope.io/install.sh | bash
ENV PATH="/root/.local/bin:$PATH"

# ============================================================
# 3. 安装 rsync (Chrome 配置修复用)
# ============================================================
RUN apt-get update && \
    apt-get install -y --no-install-recommends rsync && \
    rm -rf /var/lib/apt/lists/*

# ============================================================
# 4. 安装 DokoBot 核心 (CLI + Native Bridge)
#    这是 OpenClaw 连接浏览器所必需 (skill metadata: openclaw.requires.bins=["dokobot"])
#    注意:
#    - 不能用 || true 掩盖 npm 安装失败，否则二进制未装而构建"成功"
#    - 基础镜像的 node 安装方式非标准，npm -g 默认 prefix 的 bin 目录可能不在
#      PATH 上。rc3 在香港构建机上实测报: /bin/sh: 1: dokobot: not found (exit 127)
#      npm 实际已装成功(added 38 packages)，但二进制不在 PATH → OpenClaw 仍找不到。
#      因此用 --prefix /usr/local 强制装到 /usr/local/bin (一定在 PATH 上)，
#      构建期校验 dokobot --version，运行时 OpenClaw 也能直接调用 dokobot。
#    使用 npmmirror 国内镜像源。
# ============================================================
RUN npm i -g --prefix /usr/local @dokobot/cli --registry=https://registry.npmmirror.com && \
    dokobot install-bridge </dev/null 2>/dev/null || true && \
    dokobot --version && \
    echo "DokoBot CLI + bridge installed: $(dokobot --version)"

# ============================================================
# 5. 安装 DokoBot Chrome 扩展 (使用本地 vendored CRX)
#    Chrome 官方机制 (Linux only):
#    /usr/share/google-chrome/extensions/<ID>.json
#    指定 external_crx 路径 + external_version
#    Chrome 启动时自动安装，无需改 Secure Preferences
#    本地文件由 assets/dokobot-0.3.1.crx 提供，避免第三方
#    blob URL 过期 / 供应链风险；并校验 SHA256 防篡改
# ============================================================
COPY assets/dokobot-0.3.1.crx /opt/chrome-extensions/dokobot.crx
RUN mkdir -p /usr/share/google-chrome/extensions && \
    test -s /opt/chrome-extensions/dokobot.crx && \
    echo "680535ebfcd4fac69ad6d7f367d5d2eb7e90b9d12d54f2dd24ab1dbb0eeeb7ec  /opt/chrome-extensions/dokobot.crx" | sha256sum -c - && \
    echo '{"external_crx":"/opt/chrome-extensions/dokobot.crx","external_version":"0.3.1"}' \
        > /usr/share/google-chrome/extensions/dlbiigchkpmpijahmlofleeemiomaneo.json && \
    chmod 644 /usr/share/google-chrome/extensions/dlbiigchkpmpijahmlofleeemiomaneo.json && \
    echo "DokoBot CRX installed (local) + Chrome external extension registered"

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
    echo '# 修复 Chrome 个人资料错误 (SingletonLock/Local State)' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/fix-chrome-profile.sh 2>/dev/null || true' >> /root/bz-startup/main.sh && \
    echo '# 运行时用官方命令正式注册 DokoBot skill (dokobot install-skill, 需 bridge 就绪)' >> /root/bz-startup/main.sh && \
    echo 'bash /opt/qwenpaw-scripts/install-doko-skills.sh >/var/log/doko-install.log 2>&1 &' >> /root/bz-startup/main.sh && \
    chmod +x /root/bz-startup/main.sh

# ============================================================
# 8. 注入 DokoBot 系列 skill 到 QwenPaw/OpenClaw 加载目录
#    ⚠️ 关键: 之前 rc2~rc5 只装了 @dokobot/cli 二进制和 Chrome 扩展，
#    但 skill 本体没有进入运行时加载目录，OpenClaw/QwenPaw 扫描不到，
#    表现为 "插件装了跟没装一样"、连不上浏览器。
#    三件套齐备才打通: CLI(命令,step4) + 扩展(浏览器桥,step5) + skill(本步)。
#    本步把 5 个 skill 同时放进两个候选加载目录:
#      - /root/qwenpaw/skill_pool/   (QwenPaw 截图里看到的目录)
#      - /root/.openclaw/skills/      (dokobot install-skill --agent openclaw 的官方目标)
#    源: ~/.workbuddy/skills/ (vendored 到构建上下文 doko-skills/)，
#    同时保留一份到 /opt/doko-skills-vendored 供运行时兜底拷贝。
# ============================================================
COPY doko-skills/ /opt/doko-skills-vendored/
RUN mkdir -p /root/qwenpaw/skill_pool /root/.openclaw/skills && \
    for s in dokobot doko-search doko-research doko-summarize doko-translate; do \
      cp -r /opt/doko-skills-vendored/$s /root/qwenpaw/skill_pool/$s && \
      cp -r /opt/doko-skills-vendored/$s /root/.openclaw/skills/$s ; \
    done && \
    echo "DokoBot skills injected into load dirs:" && \
    ( ls -1 /root/qwenpaw/skill_pool/ | grep -E '^doko' ) && \
    ( ls -1 /root/.openclaw/skills/ | grep -E '^doko' )

EXPOSE 7860

# 沿用原镜像 entrypoint (内置桌面+noVNC+备份恢复)
ENTRYPOINT ["/entrypoint.sh"]
