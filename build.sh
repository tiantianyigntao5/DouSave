#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"

ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
ANDROID_JAR="$ANDROID_HOME/platforms/android-35/android.jar"
BUILD_TOOLS="$ANDROID_HOME/build-tools/35.0.0"
D8="$BUILD_TOOLS/d8"
TERMUX_PREFIX="${TERMUX_PREFIX:-/opt/termux/data/data/com.termux/files/usr}"
AAPT2="$TERMUX_PREFIX/bin/aapt2"
ORIGINAL_APK="${ORIGINAL_APK:-$ROOT/input/original.apk}"
KEYSTORE="${KEYSTORE:-$ROOT/keys/dousave-md3.keystore}"
STORE_PASS="${STORE_PASS:-dousave123}"
KEY_ALIAS="${KEY_ALIAS:-dousave}"
KEY_PASS="${KEY_PASS:-dousave123}"

for f in "$ANDROID_JAR" "$D8" "$AAPT2"; do
  if [ ! -f "$f" ]; then
    echo "缺少构建工具: $f" >&2
    exit 2
  fi
done
if [ ! -f "$ORIGINAL_APK" ]; then
  cat >&2 <<MSG
找不到原版 APK: $ORIGINAL_APK

本仓库只开源 MD3 界面层，不包含原版闭源应用的业务代码。
请把你合法获取的原版 '无水印下载-11-1.3.3.apk' 放到:
  input/original.apk
或者用环境变量指定:
  ORIGINAL_APK=/path/to/original.apk ./build.sh
MSG
  exit 2
fi

mkdir -p build/gen build/stubs build/classes build/dex build/original build/assets keys
rm -rf build/res.zip build/app-unsigned.apk build/app2.apk build/app2-aligned.apk build/classes build/stubs build/dex build/original build/assets
mkdir -p build/gen build/stubs build/classes build/dex build/original build/assets

# 1. Extract only the original business DEX + third-party license assets from
#    the user-supplied APK. None of these files are stored in this repository.
python3 - "$ORIGINAL_APK" <<'PY'
import os, sys, zipfile
apk = sys.argv[1]
with zipfile.ZipFile(apk) as z:
    if "classes.dex" not in z.namelist():
        raise SystemExit("输入 APK 中没有 classes.dex")
    open("build/original/classes.dex", "wb").write(z.read("classes.dex"))
    for name in z.namelist():
        if not name.startswith("assets/") or name.endswith("/"):
            continue
        rel = name[len("assets/"):].replace("\\", "/")
        target = os.path.join("build/assets", rel)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as f:
            f.write(z.read(name))
print("已提取原版 classes.dex 和 assets")
PY

# 2. Compile API stubs first. They are never put into the output APK.
javac -source 8 -target 8 -encoding UTF-8 \
  -classpath "$ANDROID_JAR" \
  -d build/stubs \
  $(find stubs -name '*.java')

# 3. Compile resources. -A keeps the original THIRD_PARTY_NOTICES and license texts.
env LD_LIBRARY_PATH="$TERMUX_PREFIX/lib" "$AAPT2" compile --dir res -o build/res.zip
env LD_LIBRARY_PATH="$TERMUX_PREFIX/lib" "$AAPT2" link \
  -o build/app-unsigned.apk \
  -I "$ANDROID_JAR" \
  --manifest AndroidManifest.xml \
  -R build/res.zip \
  --java build/gen \
  -A build/assets \
  --auto-add-overlay

# 4. Compile the new MD3 UI. The original classes are available at compile time
#    only through the stubs; at runtime the original classes2.dex supplies them.
javac -source 8 -target 8 -encoding UTF-8 \
  -classpath "$ANDROID_JAR:$ROOT/build/stubs" \
  -d build/classes \
  $(find src build/gen -name '*.java')
jar cf build/classes.jar -C build/classes .

# 5. DEX only the new UI, then add the original DEX as classes2.dex.
"$D8" --lib "$ANDROID_JAR" --min-api 26 --output build/dex build/classes.jar
cp build/original/classes.dex build/classes2.dex
cp build/app-unsigned.apk build/app2.apk
python3 - <<'PY'
import zipfile
with zipfile.ZipFile('build/app2.apk', 'a', zipfile.ZIP_DEFLATED) as z:
    z.write('build/dex/classes.dex', 'classes.dex')
    z.write('build/classes2.dex', 'classes2.dex')
PY

# 6. Align and sign.
zipalign -f -p 4 build/app2.apk build/app2-aligned.apk
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -keystore "$KEYSTORE" -alias "$KEY_ALIAS" \
    -keyalg RSA -keysize 4096 -validity 10000 \
    -storepass "$STORE_PASS" -keypass "$KEY_PASS" \
    -dname "CN=DouSave MD3, O=DouSave MD3, C=CN"
fi
apksigner sign \
  --v1-signing-enabled false --v2-signing-enabled true \
  --v3-signing-enabled true --v4-signing-enabled false \
  --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
  --ks-pass "pass:$STORE_PASS" --key-pass "pass:$KEY_PASS" \
  --out "$ROOT/无水印下载-MD3-1.0.apk" build/app2-aligned.apk

echo "已生成: $ROOT/无水印下载-MD3-1.0.apk"
sha256sum "$ROOT/无水印下载-MD3-1.0.apk"
