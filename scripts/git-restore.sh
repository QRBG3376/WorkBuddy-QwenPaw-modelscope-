#!/bin/bash
# ============================================================
# QwenPaw Git 远程恢复脚本
# 容器启动时从 GitHub 仓库恢复配置
#
# 环境变量:
#   GIT_BACKUP_REPO  - 必填，如 git@github.com:user/qwenpaw-backup.git
#   GIT_BACKUP_TOKEN - GitHub Personal Access Token
#   GIT_BACKUP_BRANCH - 分支名（默认 main）
# ============================================================

BACKUP_SRC="/root/.qwenpaw"
BACKUP_REPO="${GIT_BACKUP_REPO}"
BACKUP_TOKEN="${GIT_BACKUP_TOKEN}"
BACKUP_BRANCH="${GIT_BACKUP_BRANCH:-main}"
BACKUP_DIR="/tmp/qwenpaw-git-backup"

echo "[git-restore] ========== Git 远程恢复 =========="

if [ -z "$BACKUP_REPO" ]; then
    echo "[git-restore] 未设置 GIT_BACKUP_REPO，跳过恢复"
    exit 0
fi

# 转换 URL
BACKUP_URL="$BACKUP_REPO"
if [ -n "$BACKUP_TOKEN" ]; then
    BACKUP_URL=$(echo "$BACKUP_REPO" | sed "s|github.com|${BACKUP_TOKEN}@github.com|")
    BACKUP_URL=$(echo "$BACKUP_URL" | sed "s|git@github.com:|https://${BACKUP_TOKEN}@github.com/|")
fi

echo "[git-restore] 仓库: $BACKUP_REPO"

# 克隆远程备份
rm -rf "$BACKUP_DIR"
if git clone -b "$BACKUP_BRANCH" --depth 1 "$BACKUP_URL" "$BACKUP_DIR" 2>/dev/null; then
    echo "[git-restore] 克隆成功，恢复配置..."
    
    # 不覆盖 config.json 和 secrets（保留当前容器的新设置）
    rsync -a --ignore-existing \
        "$BACKUP_DIR/" "$BACKUP_SRC/"
    
    echo "[git-restore] ✅ 恢复完成"
else
    echo "[git-restore] ⚠️ 克隆失败，可能是首次部署（无备份数据）"
fi

echo "[git-restore] ========== 完成 =========="
