#!/bin/bash
# ============================================================
# QwenPaw 自动备份脚本
# 备份 /app/working → /app/working.backups/
# 保留最近 N 份（默认 7）
# ============================================================

BACKUP_SRC="/app/working"
BACKUP_DST="/app/working.backups"
KEEP="${BACKUP_KEEP:-7}"

# 源目录不存在就跳过
if [ ! -d "$BACKUP_SRC" ]; then
    echo "[backup] 源目录不存在: $BACKUP_SRC，跳过"
    exit 0
fi

mkdir -p "$BACKUP_DST" 2>/dev/null || true

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DST}/qwenpaw-backup-${TIMESTAMP}.tar.gz"

echo "[backup] 创建备份: ${BACKUP_FILE}"
tar -czf "$BACKUP_FILE" -C "$(dirname "$BACKUP_SRC")" "$(basename "$BACKUP_SRC")" 2>/dev/null

if [ $? -eq 0 ]; then
    echo "[backup] 完成"
else
    echo "[backup] ⚠️ 备份失败"
    rm -f "$BACKUP_FILE" 2>/dev/null
    exit 0
fi

# 清理旧备份
cd "$BACKUP_DST" 2>/dev/null || exit 0
ls -t qwenpaw-backup-*.tar.gz 2>/dev/null | tail -n +$((KEEP + 1)) | xargs -r rm -f
echo "[backup] 保留 $(ls qwenpaw-backup-*.tar.gz 2>/dev/null | wc -l) 份备份"
