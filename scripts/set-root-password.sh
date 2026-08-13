#!/bin/bash
# ============================================================
# 设置 root 密码
# 环境变量 ROOT_PASSWD 自定义（与 docker-compose / README 保持一致），
# 兼容旧名 ROOT_PASSWORD；默认 123456
# ============================================================

ROOT_PASS="${ROOT_PASSWD:-${ROOT_PASSWORD:-123456}}"
echo "root:${ROOT_PASS}" | chpasswd 2>/dev/null && \
    echo "[set-root-password] root 密码已设置" || \
    echo "[set-root-password] ⚠️ 设置失败"
