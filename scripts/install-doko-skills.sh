#!/bin/bash
# 运行时确保 QwenPaw skill_pool 内含完整的 DokoBot 系列 skill（仅 QwenPaw，不含 OpenClaw）。
#
# 关键事实（来自老大技能池验证）:
# - QwenPaw 通过 /root/qwenpaw/skill_pool/skill.json 的 skills 清单加载技能；
#   仅把 SKILL.md 放进子目录、没在清单登记，agent 扫不到 → "装了跟没装一样"。
# - 每次开机都会从持久化卷 /mnt/workspace/root 恢复历史配置，可能把注入的 doko 冲掉。
#
# 本脚本应对策略（重启-proof）:
# 1) 立即把 5 个 doko 的 SKILL.md 和 skill.json 登记补齐；
# 2) 同时写回持久化卷源 /mnt/workspace/root/qwenpaw/skill_pool，
#    这样下次开机恢复时卷里已带 doko，恢复完仍然是满的；
# 3) 守护循环每 60s 再检查补回，兜底任何晚于本脚本的恢复覆盖。
#
# 由 /root/bz-startup/main.sh 以 `&` 后台拉起（不阻塞容器启动）。
#
# ⚠️ 提示：本脚本只负责把 doko 系列技能登记进 QwenPaw 的 skill_pool，
#    并不等同于「已在 QwenPaw 内安装/启用技能」。若构建后 DokoBot 仍不可用，
#    请进入 QwenPaw 控制台手动安装并启用 doko 系列技能。

set -u
export PATH="/usr/local/bin:$PATH"

VENDORED=/opt/doko-skills-vendored
POOL=/root/qwenpaw/skill_pool
MERGER=/opt/qwenpaw-scripts/merge-doko-manifest.js
NAMES="dokobot doko-search doko-research doko-summarize doko-translate"
VOL_SRC=/mnt/workspace/root/qwenpaw/skill_pool

ensure_once() {
  # 1) 容器内 skill_pool
  mkdir -p "$POOL"
  for s in $NAMES; do
    [ -d "$VENDORED/$s" ] || continue
    mkdir -p "$POOL/$s"
    cp -rf "$VENDORED/$s/." "$POOL/$s/"
  done
  node "$MERGER" "$POOL" 2>/dev/null || echo "$(date +%T) WARN merge failed for $POOL"

  # 2) 写回持久化卷源，使后续恢复也带 doko
  if [ -d "$VOL_SRC" ]; then
    for s in $NAMES; do
      [ -d "$VENDORED/$s" ] || continue
      mkdir -p "$VOL_SRC/$s"
      cp -rf "$VENDORED/$s/." "$VOL_SRC/$s/"
    done
    node "$MERGER" "$VOL_SRC" 2>/dev/null || echo "$(date +%T) WARN merge failed for $VOL_SRC"
  fi
}

# 立即补齐一次（秒级，先于 agent 扫描 / 恢复覆盖）
ensure_once
echo "$(date +%T) doko skills ensured (initial)"

# 守护循环：应对开机持久化恢复覆盖（前台阻塞；main.sh 以 & 拉起，故不阻塞容器）
while true; do
  sleep 60
  ensure_once
done
