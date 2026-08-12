#!/bin/bash
# 运行时注册 DokoBot 系列 skill 到 QwenPaw / OpenClaw 所有候选加载目录。
#
# 关键背景:
# - QwenPaw agent 实际从 workspaces/{agent_id}/skills/ 加载 skill，而该目录是
#   agent 初始化(容器启动后)才被创建的，不是构建期就存在。
# - 因此本脚本的注入必须「立即注入一次 + 后台周期性重试」，才能覆盖晚于脚本
#   启动才创建的 workspace 目录，规避 "拷贝晚于 agent 扫描 skills" 的竞态。
# - 备选目录(同样注入, 保证 QwenPaw 至少扫到一个):
#     /root/qwenpaw/skill_pool   (全局池子)
#     /root/.openclaw/skills     (dokobot install-skill --agent openclaw 默认目标)
#     /root/.qwenpaw/**/skills   (QwenPaw HOME 下)
#     /root/qwenpaw/workspaces/*/skills  (agent 真正加载处)
#
# 本脚本由 /root/bz-startup/main.sh 以 `&` 后台方式拉起，故内部阻塞不影响容器启动。

set -u
export PATH="/usr/local/bin:$PATH"

VENDORED=/opt/doko-skills-vendored
STATIC_TARGETS="/root/qwenpaw/skill_pool /root/.openclaw/skills"
IDS="173023672318164992 173023680392200192 173023701535686656 173023722402349056 173023743399034880"

# 把 vendored 副本注入所有当前存在的候选 skills 目录
inject_vendored() {
  local targets="$STATIC_TARGETS"
  # 动态发现所有 workspace 的 skills 目录 (agent_id 不固定, 用 find)
  targets="$targets $(find /root/qwenpaw/workspaces -maxdepth 4 -type d -name skills 2>/dev/null)"
  # 兜底: QwenPaw HOME (~/.qwenpaw) 下也可能有 skills 目录
  targets="$targets $(find /root/.qwenpaw -maxdepth 6 -type d -name skills 2>/dev/null)"
  for d in "$VENDORED"/*/; do
    [ -f "$d/SKILL.md" ] || continue
    local b; b=$(basename "$d")
    for t in $targets; do
      [ -n "$t" ] || continue
      mkdir -p "$t"
      cp -rf "$d" "$t/$b"
    done
    echo "$(date +%T) ensured vendored skill $b"
  done
}

# ── 立即注入一次 (秒级, 先于 agent 扫描) ──
inject_vendored

# ── 后台周期性重试: 每 30s 注入一次, 最多 10 次(覆盖约 5 分钟内才创建的 workspace) ──
( for i in $(seq 1 10); do
    sleep 30
    inject_vendored
  done ) &

# ── 官方命令正式注册 (需 bridge 就绪才成功; 失败忽略, 兜底副本已在位) ──
for id in $IDS; do
  ok=0
  for attempt in $(seq 1 30); do
    if dokobot install-skill --id "$id" --agent openclaw >/dev/null 2>&1; then
      ok=1
      echo "$(date +%T) install-skill ok: $id (attempt $attempt)"
      break
    fi
    sleep 10
  done
  if [ "$ok" -eq 0 ]; then
    echo "$(date +%T) WARN: dokobot install-skill failed for $id (no bridge / no API key); vendored fallback in place"
  fi
done

wait
echo "$(date +%T) dokobot skill registration done"
