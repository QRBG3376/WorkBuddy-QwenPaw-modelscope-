# WorkBuddy-QwenPaw-modelscope-（已废弃 / ABANDONED）

⛔ 本项目已废弃，请勿使用。

## 为什么废弃
目标：把 DokoBot 浏览器插件（dokobot CLI + Chrome 扩展 + skill）打进 QwenPaw 补丁镜像，使其开箱即用。

**结论：此路不通。** 根因是 QwenPaw 容器启动时，会从持久化卷 `/mnt/workspace/root` 恢复
`/root/qwenpaw`（含 `skill_pool/`），把镜像里烘焙进去的任何注入（SKILL.md 文件 / skill.json 登记）覆盖掉。
我们没有可靠的"启动期注入点"——无论是构建期 `COPY` 还是运行时 `bz-startup` 钩子，都会被这次恢复冲掉或来不及。
**即"没法在启动时装进去"。**

已验证正确的部分（但不足以拯救方案）：
- dokobot CLI 必须装到 `/usr/local/bin`（否则 `dokobot: not found`）。
- QwenPaw 通过 `skill_pool/skill.json` 这个全局清单加载技能：光放 `SKILL.md` 子目录不够，必须在 skill.json 的 `skills` 对象里登记（`source:"customized"`）。这是"装了跟没装一样"的历史真凶之一。

## 可行的替代方案
- **手动 zip 导入**：在 QwenPaw 控制台用 "Upload via Zip" 把技能导入（老大的方法，已实测可用），绕开镜像构建与启动恢复。
- **长期内置**：需由平台/基础镜像侧（老大）把 doko 直接打包进 `skill_pool`，而非靠补丁层。

## 历史
- rc1 基础镜像；rc2 Chrome 钉版 + 本地 CRX + apt 修复；
- rc3~多次尝试注入 doko skill（PATH 修复 → COPY skill_pool → 官方 install-skill → workspaces 注入 → 方案B：skill.json 登记 + 重启-proof），
  均因"启动恢复覆盖"这一根本障碍失败。
- 最终提交 `34d1c2c`（方案B），仍无法克服启动恢复覆盖，故废弃。
