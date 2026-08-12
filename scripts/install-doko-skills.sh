#!/bin/bash
# 运行时用官方命令正式注册 DokoBot skill
# 官方安装命令: dokobot install-skill --id <id> --agent openclaw
# 该命令要求本地 bridge 已连(或远程设备在线)才能执行(就绪检查), 因此在容器运行时、
# Chrome+扩展已启动、bridge 已连之后执行; 对每个 skill 重试最多 30 次(间隔 10s), 成功即停。
# 若始终无法就绪(无 bridge / 未设 DOKO_API_KEY), 兜底把构建期预置的 vendored 副本
# 直接拷贝到两个候选加载目录, 保证 QwenPaw/OpenClaw 至少有一个能扫描到。

export PATH="/usr/local/bin:$PATH"
VENDORED=/opt/doko-skills-vendored
# 基础候选加载目录
TARGETS="/root/qwenpaw/skill_pool /root/.openclaw/skills"
# ⚠️ 关键: QwenPaw agent 实际从 workspaces/{agent_id}/skills/ 加载 skill,
#    NOT 从 skill_pool/ (skill_pool 只是全局池子, agent 不主动扫它)。
#    rc3 只注入了 skill_pool + ~/.openclaw/skills, 漏掉 workspaces → 表现为"装了跟没装一样"。
#    agent_id 不固定, 故用 find 动态发现所有 workspace 的 skills 目录。
WS_TARGETS=$(find /root/qwenpaw/workspaces -maxdepth 4 -type d -name skills 2>/dev/null)
# 兜底: QwenPaw HOME (~/.qwenpaw) 下也可能有 skills 目录
QP_TARGETS=$(find /root/.qwenpaw -maxdepth 6 -type d -name skills 2>/dev/null)
ALL_TARGETS="$TARGETS $WS_TARGETS $QP_TARGETS"
IDS="173023672318164992 173023680392200192 173023701535686656 173023722402349056 173023743399034880"

# ── 第一步(同步, 秒级): 先把 vendored 副本注入所有候选加载目录 ──
# 放在 install-skill 重试之前, 即使本脚本被后台拉起, 也能在 agent 启动时序前就位,
# 规避 "拷贝晚于 agent 扫描 skills" 的竞态。workspaces 不存在时 find 结果为空, 跳过即可。
for d in "$VENDORED"/*/; do
  [ -f "$d/SKILL.md" ] || continue
  b=$(basename "$d")
  for t in $ALL_TARGETS; do
    [ -n "$t" ] || continue
    mkdir -p "$t"
    cp -rf "$d" "$t/$b"
  done
  echo "ensured vendored skill $b in: $ALL_TARGETS"
done

# ── 第二步(后台重试): 用官方命令正式注册 (需 bridge 就绪) ──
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
    echo "WARN: dokobot install-skill failed for $id (no bridge / no API key); vendored fallback already in place"
  fi
done
echo "dokobot skill registration done"
