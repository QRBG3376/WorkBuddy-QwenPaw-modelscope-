#!/bin/bash
# 容器内一键自检：验证 DokoBot 注入 skill_pool 是否成功 + root 密码是否生效。
# 用法：bash /opt/qwenpaw-scripts/verify-injection.sh
# 退出码：全部通过=0，有失败=1（便于 CI / 自动化判断）。

set -u
POOL=/root/qwenpaw/skill_pool
MANIFEST="$POOL/skill.json"
NAMES="dokobot doko-search doko-research doko-summarize doko-translate"

OK=0
FAIL=0
check() { if [ "$2" = "0" ]; then echo "  [OK]   $1"; OK=$((OK+1)); else echo "  [FAIL] $1"; FAIL=$((FAIL+1)); fi; }

echo "=== 1. skill_pool 清单文件 ==="
if [ -f "$MANIFEST" ]; then echo "  [OK]   存在: $MANIFEST"; OK=$((OK+1)); else echo "  [FAIL] 缺失: $MANIFEST"; FAIL=$((FAIL+1)); fi

echo "=== 2. 5 个 doko skill 目录就位 ==="
for s in $NAMES; do
  if [ -d "$POOL/$s" ] && [ -f "$POOL/$s/SKILL.md" ]; then
    echo "  [OK]   $s/ 含 SKILL.md"
    OK=$((OK+1))
  else
    echo "  [FAIL] $s/ 缺失或缺少 SKILL.md"
    FAIL=$((FAIL+1))
  fi
done

echo "=== 3. skill.json 中 5 条 doko 登记 ==="
if [ -f "$MANIFEST" ]; then
  for s in $NAMES; do
    if grep -q "\"$s\"" "$MANIFEST"; then
      echo "  [OK]   已登记: $s"
      OK=$((OK+1))
    else
      echo "  [FAIL] 未登记: $s"
      FAIL=$((FAIL+1))
    fi
  done
else
  echo "  [SKIP] 清单文件缺失，跳过登记检查"
fi

echo "=== 4. 持久化卷源是否也带 doko（决定重启后是否存活） ==="
VOL_SRC=/mnt/workspace/root/qwenpaw/skill_pool
if [ -d "$VOL_SRC" ]; then
  for s in $NAMES; do
    if [ -d "$VOL_SRC/$s" ] && [ -f "$VOL_SRC/$s/SKILL.md" ]; then
      echo "  [OK]   卷源含: $s"
      OK=$((OK+1))
    else
      echo "  [FAIL] 卷源缺失: $s（重启后会被冲掉）"
      FAIL=$((FAIL+1))
    fi
  done
else
  echo "  [SKIP] 未挂载持久化卷 ($VOL_SRC)，跳过载源检查"
fi

echo "=== 5. root 密码是否生效 ==="
# passwd -S 第二列 'P' = 已设密码, 'NP' = 无密码, 'L' = 锁定
if command -v passwd >/dev/null 2>&1; then
  STATE=$(passwd -S root 2>/dev/null | awk '{print $2}')
  case "$STATE" in
    P) echo "  [OK]   root 已设置密码 (passwd -S => P)"; OK=$((OK+1));;
    NP) echo "  [WARN] root 无密码 (passwd -S => NP)。若设置了 ROOT_PASSWD 却仍 NP，说明 set-root-password.sh 未运行"; FAIL=$((FAIL+1));;
    L) echo "  [WARN] root 账户被锁定 (passwd -S => L)"; FAIL=$((FAIL+1));;
    *) echo "  [WARN] 无法判定 root 密码状态 (state=$STATE)";;
  esac
else
  echo "  [SKIP] 无 passwd 命令，跳过"
fi

echo ""
echo "=== 汇总: OK=$OK  FAIL=$FAIL ==="
if [ "$FAIL" -eq 0 ]; then
  echo "✔ 全部通过"
  exit 0
else
  echo "✘ 存在失败项，请检查"
  exit 1
fi
