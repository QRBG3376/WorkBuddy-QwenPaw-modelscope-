#!/bin/bash
# ============================================================
# Git 备份守护进程
# 每6小时自动 push QwenPaw 配置到 GitHub
# ============================================================

BACKUP_SRC="/root/.qwenpaw"
BACKUP_REPO="${GIT_BACKUP_REPO}"
BACKUP_TOKEN="${GIT_BACKUP_TOKEN}"
BACKUP_BRANCH="${GIT_BACKUP_BRANCH:-main}"
BACKUP_DIR="/tmp/qwenpaw-git-backup"
INTERVAL="${GIT_BACKUP_INTERVAL:-21600}"  # 默认6小时

# 没配置仓库就跳过
if [ -z "$BACKUP_REPO" ]; then
    exit 0
fi

# 转换 URL
BACKUP_URL="$BACKUP_REPO"
if [ -n "$BACKUP_TOKEN" ]; then
    BACKUP_URL=$(echo "$BACKUP_REPO" | sed "s|github.com|${BACKUP_TOKEN}@github.com|")
    BACKUP_URL=$(echo "$BACKUP_URL" | sed "s|git@github.com:|https://${BACKUP_TOKEN}@github.com/|")
fi

git config --global user.name "QwenPaw Backup Bot"
git config --global user.email "bot@qwenpaw.local"

# 后台循环
while true; do
    sleep "$INTERVAL"

    if [ ! -d "$BACKUP_SRC" ]; then
        continue
    fi

    # 克隆或更新
    if [ -d "$BACKUP_DIR/.git" ]; then
        cd "$BACKUP_DIR"
        git fetch origin "$BACKUP_BRANCH" 2>/dev/null && \
            git reset --hard "origin/${BACKUP_BRANCH}" 2>/dev/null || true
    else
        rm -rf "$BACKUP_DIR"
        git clone -b "$BACKUP_BRANCH" "$BACKUP_URL" "$BACKUP_DIR" 2>/dev/null || {
            mkdir -p "$BACKUP_DIR"
            cd "$BACKUP_DIR"
            git init
            git checkout -b "$BACKUP_BRANCH" 2>/dev/null || true
            git remote add origin "$BACKUP_URL" 2>/dev/null || true
        }
    fi

    cd "$BACKUP_DIR"

    # 同步配置 (排除大文件)
    rsync -a --delete \
        --exclude '.git' \
        --exclude '__pycache__' \
        --exclude '*.pyc' \
        --exclude '.venv' \
        --exclude 'venv' \
        --exclude 'node_modules' \
        --exclude '.cache' \
        --exclude '*.log' \
        "$BACKUP_SRC/" "$BACKUP_DIR/"

    # 提交并推送
    git add -A 2>/dev/null || true
    if ! git diff --cached --quiet 2>/dev/null; then
        git commit -m "Auto backup $(date '+%Y-%m-%d %H:%M:%S')" 2>/dev/null || true
        git push origin "$BACKUP_BRANCH" 2>/dev/null || true
    fi
done
