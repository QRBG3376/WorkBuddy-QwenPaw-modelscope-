#!/bin/bash
# 运行时用官方命令正式注册 DokoBot skill
# 官方安装命令: dokobot install-skill --id <id> --agent openclaw
# 该命令要求本地 bridge 已连(或远程设备在线)才能执行(就绪检查), 因此在容器运行时、
# Chrome+扩展已启动、bridge 已连之后执行; 对每个 skill 重试最多 30 次(间隔 10s), 成功即停。
# 若始终无法就绪(无 bridge / 未设 DOKO_API_KEY), 兜底把构建期预置的 vendored 副本
# 直接拷贝到两个候选加载目录, 保证 QwenPaw/OpenClaw 至少有一个能扫描到。

export PATH="/usr/local/bin:$PATH"
VENDORED=/opt/doko-skills-vendored
TARGETS="/root/qwenpaw/skill_pool /root/.openclaw/skills"
IDS="173023672318164992 173023680392200192 173023701535686656 173023722402349056 173023743399034880"

for id in $IDS; do
  ok=0
  for attempt in $(seq 1 30); do
    if dokobot install-skill --id "$id" --agent openclaw >/dev/null 2>&1; then
      ok=1
      echo "installed skill $id via dokobot install-skill (attempt $attempt)"
      break
    fi
    sleep 10
  done
  if [ "$ok" -eq 0 ]; then
    echo "WARN: dokobot install-skill failed for $id (no bridge / no API key); will use vendored fallback"
  fi
done

# 兜底: 无论 install-skill 是否成功, 都确保 vendored 副本存在于两个候选加载目录,
# 保证 QwenPaw 至少能从其中一个目录扫描到 skill (构建期已 COPY, 此处为保险)
for d in "$VENDORED"/*/; do
  [ -f "$d/SKILL.md" ] || continue
  b=$(basename "$d")
  for t in $TARGETS; do
    mkdir -p "$t"
    cp -rf "$d" "$t/$b"
  done
  echo "ensured vendored skill $b in $TARGETS"
done
echo "dokobot skill registration done"
