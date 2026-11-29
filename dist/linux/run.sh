#!/usr/bin/env bash
# Arch / Linux 启动脚本
set -euo pipefail
cd "$(dirname "$0")/../.."

if ! command -v python3 >/dev/null; then
    echo "未找到 python3。Arch 下安装：sudo pacman -S python"
    exit 1
fi

# root 口令比对需要 openssl
if ! command -v openssl >/dev/null; then
    echo "提示：未找到 openssl，root 口令比对会跳过。安装：sudo pacman -S openssl"
fi

# 可选依赖：仅 hsan 引擎需要
python3 - <<'PY' 2>/dev/null || echo "提示：未安装 cryptography，HSAN 引擎不可用。安装：sudo pacman -S python-cryptography"
import cryptography
PY

exec python3 ung220z.py "$@"
