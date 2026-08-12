# WorkBuddy-QwenPaw-modelscope-

基于 `openclaw_computer:qwenpaw_latest` 的 QwenPaw 补丁镜像，目标：把 DokoBot 浏览器插件
（dokobot CLI + Chrome 扩展 + skill）打进镜像，使其开箱即用。

## 已验证正确的部分
- **dokobot CLI 路径**：必须装到 `/usr/local/bin`（否则 `dokobot: not found`）。
- **skill.json 登记机制**：QwenPaw 通过 `skill_pool/skill.json` 这个全局清单加载技能——
  光把 `SKILL.md` 丢进子目录不够，必须在 skill.json 的 `skills` 对象里登记
  （`source:"customized"`，含 `description`/`requirements` 等字段）。这是我们之前"装了跟没装一样"的历史真凶之一。
- 相关代码在 `Dockerfile` step8 + `scripts/merge-doko-manifest.js`（幂等合并 doko 条目进 skill.json）。

## 当前阻塞（未解决）
**QwenPaw 容器启动时，会从持久化卷 `/mnt/workspace/root` 恢复 `/root/qwenpaw`（含 `skill_pool/`），
把镜像里注入的 doko（SKILL.md 文件 / skill.json 登记）覆盖掉。**

我们没有可靠的"启动期注入点"——构建期 `COPY` 和运行时 `bz-startup` 钩子，
都会被这次恢复覆盖或来不及生效。即"没法在启动时装进去"。

> rc3 构建因该阻塞被移除（见下）。

## 可行的替代方案（待定）
- **手动 zip 导入**：在 QwenPaw 控制台用 "Upload via Zip" 把技能导入（老大的方法，已实测可用），
  绕开镜像构建与启动恢复。
- **长期内置**：由平台/基础镜像侧（老大）把 doko 直接打包进 `skill_pool`，而非靠补丁层。
- **换思路**：需找到平台允许的原生安装钩子或在基础镜像构建期 bake 进去。

## 版本记录
- rc1 基础镜像；rc2 Chrome 钉版 + 本地 CRX + apt 修复；
- rc3~多次尝试注入 doko skill（PATH 修复 → COPY skill_pool → 官方 install-skill → workspaces 注入
  → 方案B：skill.json 登记 + 重启-proof），均卡在"启动恢复覆盖"这一根本障碍。
- 最新代码提交 `34d1c2c`（方案B，含 skill.json 登记），但**仍无法克服启动恢复覆盖**，rc3 已移除。
- 本仓库保留：代码与结论作为后续换思路的参考，**未废弃**。
