#!/bin/bash
# ============================================================
# QwenPaw Git 远程备份脚本
# 将 QwenPaw 配置同步到 GitHub 仓库
#
# 环境变量:
#   GIT_BACKUP_REPO  - 必填，如 git@github.com:user/qwenpaw-backup.git
#   GIT_BACKUP_USER  - Git 用户名（默认 QwenPaw Backup Bot）
#   GIT_BACKUP_EMAIL - Git 邮箱（默认 bot@qwenpaw.local）
#   GIT_BACKUP_TOKEN - GitHub Personal Access Token（HTTPS 认证用）
#   GIT_BACKUP_BRANCH - 分支名（默认 main）
# ============================================================

BACKUP_SRC="/root/.qwenpaw"
BACKUP_REPO="${GIT_BACKUP_REPO}"
BACKUP_USER="${GIT_BACKUP_USER:-QwenPaw Backup Bot}"
BACKUP_EMAIL="${GIT_BACKUP_EMAIL:-bot@qwenpaw.local}"
BACKUP_TOKEN="${GIT_BACKUP_TOKEN}"
BACKUP_BRANCH="${GIT_BACKUP_BRANCH:-main}"
BACKUP_DIR="/tmp/qwenpaw-git-backup"

echo "[git-backup] ========== Git 远程备份 =========="

# 检查是否配置了仓库
if [ -z "$BACKUP_REPO" ]; then
    echo "[git-backup] 未设置 GIT_BACKUP_REPO，跳过"
    exit 0
fi

# 源目录检查
if [ ! -d "$BACKUP_SRC" ]; then
    echo "[git-backup] 源目录不存在: $BACKUP_SRC"
    exit 0
fi

# 如果提供了 Token，转换 HTTPS URL
BACKUP_URL="$BACKUP_REPO"
if [ -n "$BACKUP_TOKEN" ]; then
    # github.com/user/repo.git → https://TOKEN@github.com/user/repo.git
    BACKUP_URL=$(echo "$BACKUP_REPO" | sed "s|github.com|${BACKUP_TOKEN}@github.com|")
    BACKUP_URL=$(echo "$BACKUP_URL" | sed "s|git@github.com:|https://${BACKUP_TOKEN}@github.com/|")
fi

echo "[git-backup] 仓库: $BACKUP_REPO"
echo "[git-backup] 分支: $BACKUP_BRANCH"
echo "[git-backup] 时间: $(date '+%Y-%m-%d %H:%M:%S')"

# 克隆或更新仓库
if [ -d "$BACKUP_DIR/.git" ]; then
    echo "[git-backup] 更新本地仓库..."
    cd "$BACKUP_DIR"
    git remote set-url origin "$BACKUP_URL" 2>/dev/null
    git fetch origin "$BACKUP_BRANCH" 2>/dev/null && \
        git reset --hard "origin/${BACKUP_BRANCH}" 2>/dev/null || true
else
    echo "[git-backup] 克隆远程仓库..."
    rm -rf "$BACKUP_DIR"
    git clone -b "$BACKUP_BRANCH" "$BACKUP_URL" "$BACKUP_DIR" 2>/dev/null || \
        git clone "$BACKUP_URL" "$BACKUP_DIR" 2>/dev/null || {
        echo "[git-backup] ⚠️ 克隆失败，创建新仓库"
        mkdir -p "$BACKUP_DIR"
        cd "$BACKUP_DIR"
        git init
        git checkout -b "$BACKUP_BRANCH" 2>/dev/null || true
        git remote add origin "$BACKUP_URL" 2>/dev/null || true
    }
fi

cd "$BACKUP_DIR"

# 同步 QwenPaw 配置（只同步小文件，排除大型缓存和 venv）
echo "[git-backup] 同步配置..."
rsync -a --delete \
    --exclude '.git' \
    --exclude '__pycache__' \
    --exclude '*.pyc' \
    --exclude '.venv' \
    --exclude 'venv' \
    --exclude 'node_modules' \
    --exclude '.cache' \
    --exclude '*.log' \
    --exclude 'logs/' \
    "$BACKUP_SRC/" "$BACKUP_DIR/"

# 配置 Git
git config user.name "$BACKUP_USER"
git config user.email "$BACKUP_EMAIL"

# 提交
TIMESTAMP=$(date '+%Y%m%d-%H%M%S')
git add -A 2>/dev/null || true

if git diff --cached --quiet 2>/dev/null; then
    echo "[git-backup] 无变更，跳过提交"
else
    git commit -m "Auto backup ${TIMESTAMP}" 2>/dev/null || true
    echo "[git-backup] 推送到远程..."
    git push origin "$BACKUP_BRANCH" 2>/dev/null && \
        echo "[git-backup] ✅ 推送成功" || \
        echo "[git-backup] ⚠️ 推送失败，请检查 Token/仓库权限"
fi

echo "[git-backup] ========== 完成 =========="
