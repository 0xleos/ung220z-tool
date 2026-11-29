# Android 使用说明

⚠️ 本目录**没有可直接安装的 APK**——构建 APK 需要 Android SDK / Gradle，
而生成它的机器上都没有。下面给两条可行路径。

---

## 路线 A：Termux（推荐，5 分钟可用）

不需要 APK，直接在手机上跑同一套 Python 代码。

**1. 装 Termux**

从 F-Droid 安装（Google Play 的版本已停止更新）：
https://f-droid.org/packages/com.termux/

**2. 装 Python 和依赖**

```bash
pkg update && pkg upgrade -y
pkg install -y python git
pkg install -y openssl          # root 口令比对要用
```

**3. 拿代码**

```bash
git clone https://github.com/Hut-hzf/ung220z-tool.git
cd ung220z-tool
pip install cryptography
```

**4. 跑**

```bash
python ung220z.py
```

注意事项：

- 手机需连着光猫的 WiFi，且光猫网段是 `192.168.1.x`
- Termux 里 `ip` 命令不可用，脚本里的 `probe_port` 用的是 socket，不受影响
- `webbrowser` 在 Termux 里不可用，加 `--no-browser`
- 存放日志的目录要可写，`cd ~` 后再跑最稳

```bash
python ung220z.py --no-browser
```

---

## 路线 B：打包成 APK（Chaquopy）

Chaquopy 让 Android 应用内嵌 CPython，可以把 `ung220z.py` 直接打进 APK 里跑。
需要 **Android Studio + JDK 17 + Android SDK**，约 2 GB 下载。

### 目录结构

```
MyApp/
├── settings.gradle
├── build.gradle
└── app/
    ├── build.gradle
    └── src/main/
        ├── AndroidManifest.xml
        ├── java/com/example/ont/MainActivity.java
        └── python/
            ├── ung220z.py
            ├── ontkit/
            ├── ung953h1.py
            └── main.py
```

### settings.gradle

```gradle
pluginManagement {
    repositories { google(); mavenCentral(); gradlePluginPortal() }
}
dependencyResolutionManagement {
    repositories { google(); mavenCentral() }
}
rootProject.name = "OntTool"
include ":app"
```

### build.gradle（项目级）

```gradle
plugins {
    id 'com.android.application' version '8.5.0' apply false
    id 'com.chaquo.python' version '15.0.1' apply false
}
```

### app/build.gradle

```gradle
plugins {
    id 'com.android.application'
    id 'com.chaquo.python'
}

android {
    namespace 'com.example.ont'
    compileSdk 34
    defaultConfig {
        applicationId "com.example.ont"
        minSdk 24
        targetSdk 34
        versionCode 1
        versionName "1.0"
        ndk { abiFilters "arm64-v8a", "armeabi-v7a" }
    }
}

chaquopy {
    defaultConfig {
        version "3.11"
        pip {
            install "cryptography"
        }
    }
}
```

### src/main/python/main.py

```python
import sys
import ung220z

def run(argv):
    """供 Java 调用：返回退出码。"""
    sys.argv = ["ung220z.py"] + argv
    return ung220z.main()
```

### MainActivity.java（要点）

```java
Python py = Python.getInstance();
PyObject mod = py.getModule("main");
int rc = mod.callAttr("run", new String[]{"-i", "192.168.1.1", "--no-browser"}).toInt();
```

注意：主线程不能直接跑网络请求，用 `ExecutorService` 在后台线程执行，
再 `runOnUiThread` 更新界面。

### 必须处理的两件事

1. **网络权限**：`AndroidManifest.xml` 里加 `<uses-permission android:name="android.permission.INTERNET"/>`，
   并且 **Android 9+ 禁止明文 HTTP**，需要 `android:usesCleartextTraffic="true"`，否则连光猫的 80 端口会失败。
2. **前台服务/唤醒锁**：抓取过程可能持续十几秒，息屏会断开，建议用前台 Service 或 `WakeLock`。

### 现实评估

这套打包**没有验证过**（本机无 Android SDK）。Chaquopy 对 `cryptography` 这类带 C 扩展的包
需要提供对应 ABI 的 wheel，`arm64-v8a` 一般没问题，`armeabi-v7a` 可能要降版本。
如果只是想用，**路线 A 更省事**——Termux 就是完整的 Linux 环境，代码一行都不用改。

---

## 附：在 Arch Linux 上构建 APK

本机没有 Android SDK，且 `sudo` 需要密码，所以**我没有执行这些步骤**，仅给出命令：

### 方案 1：buildozer（python-for-android）

```bash
sudo pacman -S --needed python-pip openjdk-17-jdk unzip zip
pip install --user buildozer cython

mkdir -p ~/apk && cd ~/apk
# 需要一个 main.py 入口（调用 ung220z.main），以及 buildozer.spec
buildozer -v android debug
```

- 会自动下载 Android SDK + NDK（**约 4~6 GB**），首次编译 20~40 分钟
- 磁盘只剩 8.5 GB，**可能不够**，建议先清理或挂载外置盘

### 方案 2：Android Studio + Chaquopy

```bash
sudo pacman -S --needed jdk-openjdk
# Android Studio 从官网或 AUR 安装（android-studio）
```

然后用上面「路线 B」的 Gradle 配置建工程，`./gradlew assembleDebug`。

### 现实建议

手机上只是「临时用一下」，**Termux 是成本最低的**（路线 A）：不用打包、不用 SDK，
`pkg install python` 之后直接跑，代码一行都不用改。

---

## 已知编译坑：OpenSSL 4 与老 Python 不兼容

Arch 系发行版的 `openssl` 已是 4.x，而 Python 3.12/3.13 的 `Modules/_ssl.c` 仍在访问
OpenSSL 4 已隐藏的结构体字段，`hostpython3` 编译会报：

```
error: invalid use of incomplete typedef 'ASN1_IA5STRING'
```

系统里同时装有 `openssl-3`（头文件 `/usr/include/openssl-3`，库 `/usr/lib/openssl-3`），
构建时指向它即可。`build-apk.sh` 已自动处理；手动构建时加：

```bash
export CPATH=/usr/include/openssl-3
export LIBRARY_PATH=/usr/lib/openssl-3
export LDFLAGS=-L/usr/lib/openssl-3
```

若没有该目录：`sudo pacman -S openssl-3`。

## 其他已绕过的坑（脚本内已固化）

| # | 现象 | 处理 |
|---|---|---|
| 1 | git clone 报 TLS EOF | `insteadOf` 走 SSH，并把 `.gitconfig` 复制到新 HOME |
| 2 | p4a 下载得到 0 字节包 | 改用 `curl -fsSL` |
| 3 | GitHub release 超时 | `P4A_URL_PROXY=https://gh-proxy.com` |
| 4 | Python 3.14 编不过 | 配方固定 3.12.8 |
| 5 | libjxl 依赖 skia.googlesource.com | 打桩跳过（SUPPORT_JXL 默认 false） |
