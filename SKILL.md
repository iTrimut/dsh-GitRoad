---
name: dsh-GitRoad
description: 让普通用户一步步把 Obsidian 笔记库与 GitHub 仓库关联，实现多设备自动同步（Obsidian Git 插件 + SSH over 443）。当用户想把 Obsidian 笔记同步/备份到 GitHub、配置 Git 同步、关联 GitHub Desktop、或遇到 "Git is not ready"、SSH 连不上、22 端口被墙、GitHub Desktop 不显示等报错时使用。包含从零到自动同步的完整安装流程、验证清单与实战踩坑排查表，全部步骤经真实环境验证。
---

# 🛣️ dsh-GitRoad：Obsidian ↔ GitHub 自动同步安装指南

> 一句话：照着做，30-40 分钟，Obsidian 里写笔记自动推送到 GitHub 私有仓库，多设备自动同步，全程免费。
> 本技能所有步骤都在 Windows 真实环境验证过，遇到的所有坑都有解法（见文末排查表）。

## 何时使用

- 想把 Obsidian 笔记库同步/备份到自己的 GitHub 仓库
- 想在多台电脑/手机上同步同一个笔记库
- 已经装好 Obsidian Git 插件但报 "Git is not ready"、SSH 连不上、push 失败
- 想让 GitHub Desktop 也能看到 Obsidian 仓库的同步状态

## 最终效果

| 环节 | 结果 |
|---|---|
| Obsidian 写笔记 | 自动 commit + push（默认 10 分钟间隔，可改） |
| 打开 Obsidian | 自动从 GitHub 拉取最新（pull on boot） |
| 多设备 | 每台设备都自动同步同一个仓库 |
| 费用 | 0 元（GitHub 私有仓库免费） |

---

## 第 0 步：前置检查（3 分钟）

1. **Git 已安装**：按 `Win+R` → 输入 `cmd` → 回车，执行 `git --version`，有输出（如 `git version 2.x.x`）即通过。没有就去 https://git-scm.com/downloads 安装（安装时勾选 "Add to PATH"）。
2. **Obsidian 已安装**，且能正常打开你的笔记库（Vault）。
3. **有 GitHub 账号**（https://github.com 注册）。
4. **找到 Vault 的真实路径**：Obsidian 里按 `Ctrl+P` → 输入 `show vault` → 执行 "Show vault in system file explorer"，弹出的文件夹路径就是你的 Vault 根目录（记下来，下面要用）。

## 第 1 步：在 GitHub 创建私有空仓库（2 分钟）

1. 浏览器登录 GitHub → 右上角 **+** → **New repository**
2. Repository name：填一个英文名（如 `my-obsidian-vault`）
3. **Visibility 必须选 Private**（笔记是隐私）
4. **不要勾选** "Add a README file"、"Add .gitignore"、"Choose a license"（保持空仓库，避免后面冲突）
5. 点 **Create repository**，页面会显示仓库地址（形如 `https://github.com/你的用户名/仓库名.git`），记下来

## 第 2 步：把 Vault 初始化为 Git 仓库（5 分钟）

1. 打开文件资源管理器，进入 Vault 根目录，在地址栏输入 `cmd` 回车（或右键 → "Git Bash Here"）
2. **先创建 `.gitignore`**（重要，避免把 Obsidian 的布局缓存同步上去）：在 Vault 根目录新建文件 `.gitignore`，内容：
   ```
   .obsidian/workspace.json
   .obsidian/workspace-mobile.json
   .trash/
   ```
3. 依次执行（分号隔开可一次粘贴）：
   ```bash
   git init -b main
   git add .
   git commit -m "vault backup: init"
   ```
4. 验证：`git status` 应显示 `nothing to commit`，`git log --oneline` 应看到一条提交

## 第 3 步：安装 Obsidian Git 插件（3 分钟）

1. Obsidian 左下角 **设置（齿轮）** → **第三方插件（Community plugins）**
2. 关闭 **受限模式（Restricted mode）**（首次会提示，点允许）
3. 点 **浏览（Browse）**，搜索 **`Obsidian Git`**，确认作者是 **vinzent**（蓝底 Git 图标，别装成同名仿冒插件）
4. 点 **安装（Install）→ 启用（Enable）**

## 第 4 步：配置插件自动同步（5 分钟）

1. **设置 → 第三方插件 → Obsidian Git → 选项**（齿轮/Options 按钮）
2. ⚠️ **关键**：2.x 版本的设置页是**分页的**，顶部有切换器（下拉/标签）。默认停在 "Main settings"，自动备份/拉取配置在**别的页**：
   - **Automatic backup settings** 页：`Auto backup after last commit (minutes)` 填 `10`（自动备份间隔）
   - **Automatic pull settings** 页：`Auto pull interval (minutes)` 填 `10`（自动拉取间隔）；`Pull on startup` 开启
3. 如果设置页顶部显示 **"Git is not ready"**（红色提示）→ 说明 Vault 还不是 git 仓库，回到第 2 步，完成后**完全退出 Obsidian 再重开**（托盘图标也退出）
4. 改完设置建议重启一次 Obsidian

## 第 5 步：生成 SSH Key（3 分钟）

> ⚠️ 别在 PowerShell 里直接敲 `ssh-keygen -N ""`——空字符串参数会被 PowerShell 吃掉，导致生成带密码的 key（下文排查表 #3 就是这个坑）。**用脚本文件最稳**。

1. 把本技能 `files/` 目录下的 **`gen-ssh-key.sh`** 保存到任意位置
2. 用记事本打开，把 `你的邮箱` 改成你的 GitHub 注册邮箱
3. 打开 "Git Bash"（开始菜单搜索 Git Bash；没有就去开始菜单找 Git 文件夹），执行：
   ```bash
   bash /f/你的路径/gen-ssh-key.sh
   ```
   （Windows 路径 `F:\xxx` 在 bash 里写成 `/f/xxx`）
4. 脚本会输出：
   - `OK: key is passphrase-free`（确认无密码）
   - 一行 `ssh-ed25519 AAAA... 你的邮箱`（这是**公钥**，下一步用）

## 第 6 步：把公钥添加到 GitHub（2 分钟）

1. 浏览器打开 https://github.com/settings/keys
2. 点 **New SSH key**
3. 填写：
   - **Title**：随便填（如 `my-pc`）
   - **Key type**：**Authentication Key**（选 Signing Key 会导致认证失败）
   - **Key**：粘贴第 5 步输出的那行 `ssh-ed25519 ...` 公钥
4. 点 **Add SSH key**

## 第 7 步：配置 SSH over 443（5 分钟，重要）

> 很多网络环境（尤其国内）到 GitHub 的 22 端口被墙，或系统 hosts 把 github.com 指向本地代理，导致 `ssh github.com:22` 连不上。GitHub 官方提供 **ssh.github.com:443** 作为 SSH 通道，配置后一切正常。本步骤用 SSH 配置文件统一处理，**不修改系统 hosts、不影响浏览器**。

1. 打开文件 `C:\Users\你的用户名\.ssh\config`（没有就新建，注意无扩展名）
2. 粘贴以下内容：
   ```
   # GitHub SSH over 443 (bypasses port 22 blocks / hosts redirects)
   Host github.com
       Hostname ssh.github.com
       Port 443
       User git
       IdentityFile ~/.ssh/id_ed25519
       IdentitiesOnly yes
   ```
3. 测试（cmd 或 PowerShell）：
   ```bash
   ssh -T git@github.com
   ```
   看到 `Hi 你的用户名! You've successfully authenticated...` 即通过 ✅

## 第 8 步：关联远程仓库并推送（3 分钟）

1. 在 Vault 根目录的 cmd/Git Bash 里执行（把地址换成你的仓库）：
   ```bash
   git remote add origin git@github.com:你的用户名/仓库名.git
   git push -u origin main
   ```
2. 如果第 1 步建仓库时误勾选了初始化文件（README 等），push 会报错，先合并再推：
   ```bash
   git pull --rebase origin main
   git push -u origin main
   ```
3. 完成：浏览器打开你的仓库页面，能看到 `vault backup: init` 等提交 ✅

## 第 9 步（可选）：关联 GitHub Desktop

1. 打开 GitHub Desktop → **File → Add Local Repository**（或左上角 **+** → Add Local Repository）
2. 路径选择你的 Vault 根目录 → **Add Repository**
3. 界面说明（**GitHub Desktop 不显示文件夹树，这是正常的**）：
   - **Changes 页签**：未提交的变更（Obsidian 插件自动提交后这里通常是空的，正常）
   - **History 页签**：提交历史，能看到所有 `vault backup: ...` 提交
   - 右上角 **Fetch origin**：手动拉取；显示 "Up to date" 即与 GitHub 同步

---

## ✅ 验证清单（做完逐项打勾）

- [ ] `ssh -T git@github.com` 显示 `Hi 你的用户名! You've successfully authenticated`
- [ ] Obsidian Git 设置页**没有** "Git is not ready" 红色提示
- [ ] Obsidian Git 设置页能看到 Automatic backup / Automatic pull 页且间隔为 10
- [ ] 在 Obsidian 里随便写一句笔记，等 10 分钟内（或手动 `Ctrl+P` → `Obsidian Git: Backup`）
- [ ] GitHub 仓库页面出现新提交 `vault backup: ...` ✅ 全部打通

## ⚠️ 常见问题排查表（全部实战验证）

| # | 现象 | 原因 | 解法 |
|---|---|---|---|
| 1 | 插件设置页红字 "Git is not ready" | Vault 不是 git 仓库 | `git init` 后重启 Obsidian |
| 2 | 找不到自动备份/拉取配置项 | 2.x 设置页分页，默认停在 Main | 顶部切换器切到 Automatic backup / Automatic pull 页 |
| 3 | SSH 报 `Permission denied (publickey)` 且 `ssh-keygen -y -P ""` 提示 incorrect passphrase | 私钥被加密（生成时 -N 参数被 PowerShell 吞掉） | 用本技能 `gen-ssh-key.sh` 脚本重新生成，并在 GitHub 删除旧 key 加新 key |
| 4 | 公钥添加后仍 `Permission denied` | Key type 选成了 Signing Key | 删除重加，Key type 选 **Authentication Key** |
| 5 | `ssh github.com` 报 `Connection refused` / 超时 | 22 端口被墙，或 hosts 把 github.com 指到 127.0.0.1 | 按第 7 步配 SSH over 443（`ssh.github.com:443`），不依赖 22 端口 |
| 6 | `git remote -v` 显示的地址和自己配的不一样（SSH 变 HTTPS） | 全局 `.gitconfig` 里有 `url.https://github.com/.insteadof=git@github.com:` 强制改写 | `git config --global --unset-all url.https://github.com/.insteadof` |
| 7 | HTTPS push 报 SSL/连接错误 | 本地代理/加速器转发 github.com 不稳定 | 换 SSH 协议（本技能默认就是 SSH） |
| 8 | Git 报 `Host key verification failed` 但手动 ssh 正常 | git 用的 ssh 与系统 ssh 不一致 | 仓库内执行 `git config core.sshCommand "C:/Windows/System32/OpenSSH/ssh.exe"` |
| 9 | GitHub Desktop 看不到 Obsidian 的更新 | Desktop 关联的是另一个副本路径，不是 Vault | File → Add Local Repository 添加 Vault 真实路径，Remove 掉无效旧条目 |
| 10 | GitHub Desktop "没有文件夹显示" | Desktop 本来就不显示文件夹树 | 看 History 页签的提交；文件用 Obsidian/资源管理器看 |
| 11 | push 报 `non-fast-forward` | 远程有本地没有的提交 | `git pull --rebase origin main` 再 `git push` |
| 12 | 改动已提交但没推送到 GitHub | 插件 `autoPushInterval=0` 且 `differentIntervalCommitAndPush` 关闭时行为不同 | 检查 Automatic backup 页的 Push 相关设置，或手动 `Obsidian Git: Push` |

## 📱 多设备同步（第二台电脑/手机）

1. 新设备装 Git、Obsidian，配置同样的 `.ssh/config`（第 7 步）和 SSH key（第 5、6 步，可复用同一把 key 或新建）
2. 执行 `git clone git@github.com:你的用户名/仓库名.git`
3. Obsidian 里 "Open folder as vault" 选择 clone 出的文件夹
4. 装 Obsidian Git 插件并配置（第 3、4 步），之后每台设备自动同步
5. 注意：同一时间尽量只在一台设备编辑同一个文件，避免冲突；冲突时 Git 生成 `<<<<<<<` 标记，手动处理即可
