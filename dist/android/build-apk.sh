#!/usr/bin/env bash
# 在 Arch / LainOS 上构建 ung220z 的 Android APK
#
# 用法：bash build-apk.sh
# 依赖：sudo（装包）、约 6 GB 磁盘、能访问 github.com（SSH）与 dl.google.com
#
# 这是把实际踩过的坑固化下来的脚本，包含 5 处必要的绕行：
#   1. GitHub HTTPS 走 SSH（git insteadOf），且 HOME 被改时必须同步 .gitconfig
#   2. p4a 下载改用 curl（urllib 不跟随 302，会写出 0 字节包）
#   3. GitHub release 走镜像前缀（P4A_URL_PROXY）
#   4. python3 配方固定 3.12.8（3.14 的 hostpython 编译失败）
#   5. SDL2_image 的 libjxl 子模块打桩（它依赖 skia.googlesource.com，国内不可达；
#      且 SUPPORT_JXL 默认 false，本来就不需要）
#   6. 编译 hostpython 时指向 openssl-3（Arch 的 openssl 4.x 与老 Python 的 _ssl.c 不兼容，
#      报错 'invalid use of incomplete typedef ASN1_IA5STRING'）
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
    echo "不要用 sudo 运行本脚本。它会在需要时自己调用 sudo，"
    echo "以 root 运行会导致 buildozer 装到 /root/.local，与构建用的 HOME 不一致。"
    echo
    echo "正确用法：  bash dist/android/build-apk.sh"
    exit 1
fi

SUDO="sudo"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
REAL_HOME="$HOME"
BUILD="${BUILD_ROOT:-$HOME/ont-apk-build}"
APP="$BUILD/apk"
P4A="$APP/.buildozer/android/platform/python-for-android"

echo "==> 1/6 安装系统依赖"
$SUDO pacman -S --needed --noconfirm \
    git zip unzip jdk17-openjdk autoconf automake libtool pkgconf cmake ccache \
    libffi openssl python-pip

echo "==> 2/6 安装 buildozer（用户级）"
python3 -m pip install --user --break-system-packages -q buildozer cython
export PATH="$HOME/.local/bin:$PATH"

echo "==> 3/6 准备工程目录"
mkdir -p "$APP"
cp -r "$REPO/ung220z.py" "$REPO/ontkit" "$REPO/ung953h1.py" "$APP/" 2>/dev/null || true
cp "$REPO/dist/android/main.py" "$APP/main.py"
cp "$REPO/dist/android/buildozer.spec" "$APP/buildozer.spec"
cp "$REPO/dist/android/extra_manifest_application_arguments.xml" "$APP/extra_manifest_application_arguments.xml"

export HOME="${BUILD_HOME:-$BUILD/home}"
mkdir -p "$HOME"
# 关键：HOME 换了，全局 git 配置不会跟过去
cp "$REAL_HOME/.gitconfig" "$HOME/.gitconfig" 2>/dev/null || cat > "$HOME/.gitconfig" <<'CFG'
[url "git@github.com:"]
	insteadOf = https://github.com/
	insteadOf = ssh://git@github.com/
CFG

export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
export PATH="$HOME/.local/bin:$JAVA_HOME/bin:$PATH"
if [ -d /usr/include/openssl-3 ]; then
    # Arch 默认 openssl 是 4.x，Python 3.12 的 _ssl.c 编不过；系统里另有 openssl-3
    export CPATH="/usr/include/openssl-3${CPATH:+:$CPATH}"
    export LIBRARY_PATH="/usr/lib/openssl-3${LIBRARY_PATH:+:$LIBRARY_PATH}"
    export LDFLAGS="-L/usr/lib/openssl-3${LDFLAGS:+ $LDFLAGS}"
    echo "    openssl-3 已就绪：使用 /usr/include/openssl-3 编译 hostpython"
else
    echo "    警告：未找到 /usr/include/openssl-3；若 hostpython 编译报 ASN1_IA5STRING，"
    echo "          请安装 openssl-3（sudo pacman -S openssl-3）"
fi

export P4A_URL_PROXY="${P4A_URL_PROXY:-https://gh-proxy.com}"
export P4A_USE_CURL=1
export PIP_BREAK_SYSTEM_PACKAGES=1

echo "==> 4/6 首次运行（会下载 SDK/NDK，并克隆 p4a；预期会在下载阶段失败）"
cd "$APP"
buildozer -v android debug || true

echo "==> 5/6 给 p4a 打补丁"
[ -d "$P4A" ] || { echo "p4a 未克隆成功，检查网络"; exit 1; }

python3 - "$P4A" <<'PY'
import sys
root = sys.argv[1]

# (a) 下载支持镜像前缀 + curl
p = root + "/pythonforandroid/recipe.py"
s = open(p, encoding="utf-8").read()
if "P4A_URL_PROXY" not in s:
    s = s.replace(
        "        info('Downloading {} from {}'.format(self.name, url))",
        "        _proxy = environ.get(\"P4A_URL_PROXY\")\n"
        "        if _proxy and url.startswith((\"http://\", \"https://\")):\n"
        "            url = _proxy.rstrip(\"/\") + \"/\" + url\n\n"
        "        info('Downloading {} from {}'.format(self.name, url))", 1)
if "P4A_USE_CURL" not in s:
    s = s.replace(
        "                    url_opener.addheaders = [('User-agent', 'Wget/1.0')]",
        "                    if environ.get(\"P4A_USE_CURL\"):\n"
        "                        import subprocess\n"
        "                        subprocess.check_call([\"curl\", \"-fsSL\", \"--retry\", \"3\",\n"
        "                                              \"--connect-timeout\", \"20\", \"-o\", target, url])\n"
        "                    else:\n"
        "                        url_opener.addheaders = [('User-agent', 'Wget/1.0')]", 1)
open(p, "w", encoding="utf-8").write(s)

# (b) 固定 3.12.8
for rel, old, new in [
    ("/pythonforandroid/recipes/python3/__init__.py", "version = '3.14.2'", "version = '3.12.8'"),
    ("/pythonforandroid/recipes/hostpython3/__init__.py", 'version = "3.14.2"', 'version = "3.12.8"'),
]:
    fp = root + rel
    t = open(fp, encoding="utf-8").read()
    if old in t:
        open(fp, "w", encoding="utf-8").write(t.replace(old, new, 1))
print("p4a 补丁完成")
PY

# (c) libjxl 打桩（跳过 skia.googlesource.com）
JL="$APP/.buildozer/android/platform/build-arm64-v8a/build/bootstrap_builds/sdl2/jni/SDL2_image/external/libjxl"
mkdir -p "$JL"
echo "SUPPORT_JXL=false, skipped" > "$JL/README.stub"

echo "==> 6/6 正式构建"
cd "$APP"
buildozer -v android debug

echo
echo "产物：$APP/bin/*.apk"
