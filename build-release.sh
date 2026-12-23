#!/usr/bin/env bash
# ============================================================
#  build-release.sh — بناء وتوقيع إصدار مصروفي (v2.3.0+)
#  الاستخدام:  bash build-release.sh [versionName] [versionCode]
#  الأسرار عبر متغيرات البيئة فقط — لا كلمات سر داخل هذا الملف:
#    KS       مسار مفتاح التوقيع (يجب أن يكون خارج المستودع)
#    KS_PASS  كلمة سر المفتاح (تُمرَّر لـ apksigner عبر env: فلا تظهر في ps aux)
#    SRC      (اختياري) مجلد المشروع المفكوك مباشرة، وإلا يُكتشف تلقائياً
#    ANDROID_BUILD_TOOLS  (اختياري) مسار build-tools
#  مثال:
#    KS=~/.android-keys/masrofi.p12 KS_PASS='...' bash build-release.sh 2.3.0 27
# ============================================================
set -euo pipefail

VER="${1:-2.3.0}"
VERSION_CODE="${2:-27}"
ALIAS="${KS_ALIAS:-masrofi}"
KS="${KS:?اضبط KS بمسار مفتاح التوقيع خارج المستودع}"
KS_PASS="${KS_PASS:?اضبط KS_PASS بكلمة سر المفتاح}"
KEY_PASS="${KEY_PASS:-$KS_PASS}"
export KS_PASS KEY_PASS

HERE="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_BUILD_TOOLS:-/opt/android-sdk/build-tools/34.0.0}"
APKTOOL="${APKTOOL:-$HERE/tools/apktool.jar}"
OUT="$HERE/Masrofi-v${VER}.apk"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ── اكتشاف مجلد المشروع المفكوك تلقائياً (يدعم decoded-v*/ أو فك الأرشيف) ──
if [ -n "${SRC:-}" ] && [ -d "$SRC" ]; then
  BUILD_SRC="$SRC"
elif compgen -G "$HERE/decoded-v*/apktool.yml" >/dev/null 2>&1; then
  BUILD_SRC="$(dirname "$(ls "$HERE"/decoded-v*/apktool.yml | sort -V | tail -n 1)")"
elif [ -f "$HERE/Masrofi-apktool-decoded.zip" ]; then
  unzip -q "$HERE/Masrofi-apktool-decoded.zip" -d "$TMP/src"
  BUILD_SRC="$(dirname "$(find "$TMP/src" -maxdepth 2 -name apktool.yml | head -n 1)")"
else
  echo "✗ لا يوجد مشروع مفكوك (decoded-v*/ أو Masrofi-apktool-decoded.zip)"; exit 1
fi
[ -n "$BUILD_SRC" ] || { echo "✗ لم يُعثر على apktool.yml داخل المشروع المفكوك"; exit 1; }
echo "── المشروع: $BUILD_SRC"

# ── فحص الأدوات والمفتاح ──
for t in aapt apksigner zipalign; do
  [ -x "$SDK/$t" ] || { echo "✗ أداة ناقصة: $SDK/$t (اضبط ANDROID_BUILD_TOOLS)"; exit 1; }
done
[ -f "$KS" ] || { echo "✗ مفتاح التوقيع غير موجود: $KS"; exit 1; }
if [ -f "$APKTOOL" ]; then
  BUILD_CMD=(java -jar "$APKTOOL")
elif command -v apktool >/dev/null 2>&1; then
  BUILD_CMD=(apktool)
else
  echo "✗ apktool غير متوفر (اضبط APKTOOL=مسار الجار)"; exit 1
fi

# ── مطابقة أرقام الإصدار في apktool.yml ──
python3 - "$BUILD_SRC/apktool.yml" "$VER" "$VERSION_CODE" <<'PY'
import re, sys
p, ver, code = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding="utf-8").read()
s = re.sub(r"versionCode:\s*\d+", f"versionCode: {code}", s)
s = re.sub(r"versionName:\s*['\"]?[\d.]+['\"]?", f"versionName: '{ver}'", s)
open(p, "w", encoding="utf-8").write(s)
PY
echo "── apktool.yml ← versionCode ${VERSION_CODE} / versionName ${VER}"

# ── البناء ثم المحاذاة ثم التوقيع ──
echo "── بناء مصروفي v${VER} (versionCode ${VERSION_CODE})"
"${BUILD_CMD[@]}" b "$BUILD_SRC" -o "$TMP/unsigned.apk" --use-aapt2 >/dev/null
echo "  ✓ apktool b — بناء ناجح"
"$SDK/zipalign" -f -p 4 "$TMP/unsigned.apk" "$TMP/aligned.apk"
"$SDK/apksigner" sign --ks "$KS" --ks-key-alias "$ALIAS" \
  --ks-pass "env:KS_PASS" --key-pass "env:KEY_PASS" \
  --out "$OUT" "$TMP/aligned.apk"
echo "  ✓ التوقيع: $KS (alias ${ALIAS})"

# ── تحقق نهائي ──
"$SDK/apksigner" verify "$OUT"
"$SDK/aapt" dump badging "$OUT" | head -1 | sed 's/^/  ✓ /'
sha256sum "$OUT"
echo "── تم: $OUT جاهز"
echo "  لا تنسَ: حدّث update.json (versionName/versionCode/apkUrl/sha256) وindex.html وSHA256SUMS.txt"
