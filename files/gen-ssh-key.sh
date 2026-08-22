#!/bin/bash
# gen-ssh-key.sh — 生成"无密码"ed25519 SSH key，用于 GitHub 认证
#
# 为什么需要这个脚本：
#   Windows 的 PowerShell 会把 ssh-keygen 的空字符串参数（-N ""）吃掉或改坏，
#   导致生成一把"带密码"的 key（私钥被 aes256-ctr 加密，ssh 无法解锁，认证永远失败）。
#   用脚本文件执行可彻底避免该问题（bash 原生解析参数）。
#
# 用法：
#   1. 用记事本打开本文件，把下面的 "你的邮箱" 改成 GitHub 注册邮箱
#   2. 打开 Git Bash，执行： bash /f/你的路径/gen-ssh-key.sh
#      （Windows 路径 F:\xxx 在 bash 里写作 /f/xxx）
#   3. 看到 "OK: key is passphrase-free" 即成功，最后一行是公钥，复制到 GitHub

set -e

# === 修改这里 ===
GITHUB_EMAIL="你的邮箱"

# 删除旧 key（若已存在），保证全新生成
rm -f ~/.ssh/id_ed25519 ~/.ssh/id_ed25519.pub

# 生成 ed25519 key，-N "" 表示无密码（空 passphrase）
ssh-keygen -t ed25519 -C "$GITHUB_EMAIL" -N "" -f ~/.ssh/id_ed25519 </dev/null

# 验证：用空密码能解密私钥，说明确实无密码
if ssh-keygen -y -P "" -f ~/.ssh/id_ed25519 </dev/null > /dev/null 2>&1; then
    echo "OK: key is passphrase-free"
else
    echo "ERROR: key still has a passphrase — generation failed, please re-run"
    exit 1
fi

echo ""
echo "=== 公钥（复制这一行到 GitHub: Settings → SSH and GPG keys → New SSH key）==="
cat ~/.ssh/id_ed25519.pub
