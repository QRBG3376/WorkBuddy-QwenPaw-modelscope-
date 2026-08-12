# WorkBuddy辅助部署的云QwenPaw（modelscope）

🐾 由 WorkBuddy AI 辅助 @QRBG3376 且基于https://github.com/TunMax/openclaw_computer 和 https://dokobot.ai/ 修复的 QwenPaw 云端版本。

> ⚠️ **本项目不保证稳定运行，仅供学习和实验用途。**

因为受不了openclaw_computer原作者的更新速度，所以我让workbuddy帮忙写了一个补丁，且进行了多次测试并添加了dokobot插件。

---

## 📰 最新消息（2026-08-12）

关于"把 DokoBot 插件烘焙进镜像"这条补丁路线，目前遇到一个**尚未绕过的阻塞点**，记录如下，等后续有思路再继续：

- **QwenPaw 加载技能的机制**：靠 `/root/qwenpaw/skill_pool/skill.json` 这份全局清单登记，光把 `SKILL.md` 丢进子目录、没在 skill.json 登记，agent 一律不认。（已验证：老大的技能池里 5 个 doko 既有 `SKILL.md` 文件、也在 skill.json 登记为 `source:"customized"`。）
- **启动期会被卷恢复覆盖**：容器每次启动都会从持久化卷 `/mnt/workspace/root` 恢复 `/root/qwenpaw`（含 skill_pool）。我们在构建期注入的 doko 文件 / skill.json 登记，在启动后会被这份旧快照覆盖掉，导致"装了跟没装一样"。
- **现状**：PATH 修复（`@dokobot/cli` 装到 `/usr/local/bin`）、skill.json 登记逻辑、写回卷源、守护补回都试过，仍绕不开"启动恢复覆盖"这道墙。补丁镜像方案**当前无法可靠地把 DokoBot 装进去**，仓库保留未废弃，待换思路（如手动 zip 导入 skill_pool / 让 DokoBot 进基础镜像）。

> 普通补丁功能（Chrome 扩展持久化、桌面环境、noVNC、备份等）不受影响，照常可用。

---

## 📦 内置组件

| 组件 | 说明 |
|------|------|
| QwenPaw | 官方最新版（构建时一键脚本升级） |
| Google Chrome | 最新稳定版 + 扩展持久化 |
| DokoBot | CLI + Native Bridge + Chrome 扩展（预装） |
| 桌面环境 | 类 Windows 桌面 + 中文拼音输入法 |
| noVNC | 浏览器远程桌面，端口 7860 |
| 远程备份 | 上游内置 S3 / WebDAV（见下方配置教程） |

> **关于备份功能**：本项目最初设计了一套 Git 远程备份方案（定时将配置 push 到 GitHub），但对比后发现上游 openclaw_computer 已内置更完善的备份机制——inotifywait 实时监控 + rsync 即时同步 + S3/WebDAV 远程存储 + E2E 加密，比我们的定时 Git 方案强得多，因此取消了这个设计，直接使用上游方案。

## 🚀 使用教程

### 方式一：ModelScope 创空间部署（推荐）

1. 在 ModelScope 创建创空间，选择 Docker 部署方式
2. 将本仓库所有文件上传到创空间
3. 在「设置」中配置环境变量（见下方[配置教程](#-配置教程)）
4. 点击「深度重启」，等待镜像构建完成
5. 构建完成后访问 `https://<你的创空间地址>/vnc.html` 进入桌面

### 方式二：本地 Docker 部署

```bash
# 1. 克隆仓库
git clone https://github.com/QRBG3376/WorkBuddy-QwenPaw-modelscope-.git
cd WorkBuddy-QwenPaw-modelscope-

# 2. 配置环境变量
cp .env.example .env
# 编辑 .env 填入你的配置（见下方配置教程）

# 3. 一键启动
bash start.sh

# 或手动启动
docker build -t qwenpaw-desktop:latest .
docker compose up -d
```

启动后打开浏览器访问 **http://localhost:7860/vnc.html** 即可进入远程桌面。

### 进入桌面后

| 操作 | 说明 |
|------|------|
| `Ctrl+Shift` | 切换中英文输入法 |
| 屏幕左侧工具栏 | 调出剪贴板，输入/粘贴文字后可在容器内粘贴 |
| root 密码 | 默认 `123456`，可通过 `ROOT_PASSWD` 环境变量修改 |

Chrome 会自动打开 QwenPaw 控制台（端口 8088），DokoBot 扩展已预装，无需额外操作。

## 🔧 配置教程

### 环境变量一览

| 变量名 | 必填 | 默认值 | 说明 |
|--------|------|--------|------|
| `ROOT_PASSWD` | 否 | `123456` | root 用户密码，用于系统锁屏解锁 |
| `MODELSCOPE_API_KEY` | 否 | - | ModelScope API 密钥，QwenPaw 模型推理用，不填无法正常使用 AI 功能 |
| `SKIP_RESTORE` | 否 | `0` | 设为 `1` 纯净启动（不恢复备份） |
| `VNC_RESOLUTION` | 否 | `1280x720` | 桌面分辨率 |
| `VNC_DEPTH` | 否 | `24` | 颜色深度 |

### 配置 ModelScope API Key

1. 登录 [ModelScope](https://modelscope.cn)
2. 进入「账号设置 → API 密钥」
3. 创建或复制已有密钥
4. 填入环境变量 `MODELSCOPE_API_KEY`

### 配置远程备份（废稿）
我们本来打算要进行搞备份的，但是看到原项目已经有了，且达到了效果，所以我们取消了这个选项（但还是可见）

### 配置 .env 文件（本地部署用）

```bash
# root 密码
ROOT_PASSWD=123456

# ModelScope API Key
MODELSCOPE_API_KEY=your_key_here

# 远程备份（S3 示例）
# S3_BUCKET=your_bucket
# S3_KEY_ID=your_key_id
# S3_ACCESS_KEY=your_access_key
# S3_ENDPOINT=https://s3.cstcloud.cn

# 纯净启动（不恢复备份）
# SKIP_RESTORE=1
```

> ⚠️ `.env` 已在 `.gitignore` 中排除，不会被提交到公开仓库。

## 🛠️ 常用运维命令

```bash
# 查看容器状态
docker compose ps

# 查看实时日志
docker compose logs -f

# 进入容器
docker exec -it qwenpaw bash

# 手动修复 Chrome 个人资料
docker exec qwenpaw bash /opt/qwenpaw-scripts/fix-chrome-profile.sh

# 停止容器
docker compose down

# 重新构建并启动
docker compose up -d --build
```

## 📂 项目结构

```
QwenPaw/
├── Dockerfile              # 补丁构建文件
├── docker-compose.yml      # 容器编排配置
├── start.sh                # 本地一键启动脚本
├── .env.example            # 环境变量模板
├── .gitignore              # Git 忽略规则
├── .dockerignore           # Docker 构建忽略规则
└── scripts/
    ├── fix-chrome-profile.sh   # 修复 Chrome 个人资料错误（补丁新增）
    ├── install-chrome-ext.sh   # 离线安装 Chrome 扩展（补丁新增）
    └── register-chrome-ext.sh  # 注册 Chrome 扩展（补丁新增）
```

## ❓ 常见问题

<details>
<summary>Chrome 提示"个人资料错误"？</summary>

容器启动时会自动清理 `SingletonLock` 等锁文件。如果仍然出现，进入终端手动执行：

```bash
bash /opt/qwenpaw-scripts/fix-chrome-profile.sh
```
然后重新打开 Chrome。
</details>

<details>
<summary>容器重启后扩展丢了？</summary>

扩展通过 Chrome external_extensions 机制注册 + volume 持久化双重保障。确认 `docker-compose.yml` 中 `chrome-root-config` volume 没被删除：

```bash
docker volume ls | grep chrome
```
</details>

<details>
<summary>ModelScope 部署后镜像不更新？</summary>

ModelScope 的「深度重启」有时不拉最新镜像，需要删除创空间后重新创建（已知 bug）。
</details>

---

*🤖 本项目由 WorkBuddy AI 辅助创建*
