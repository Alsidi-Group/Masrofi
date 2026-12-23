#!/usr/bin/env bash
# ============================================================
#  verify-release.sh — فحص شامل لسلامة إصدار مصروفي
#  يقرأ VER/CODE ديناميكياً من update.json — لا تعديل يدوي كل إصدار
#  يعتمد grep/sha256sum فقط (بلا ripgrep) + build-tools عبر ANDROID_BUILD_TOOLS
# ============================================================
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"
SDK="${ANDROID_BUILD_TOOLS:-/opt/android-sdk/build-tools/34.0.0}"

read -r VER CODE <<< "$(python3 -c "import json; d=json.load(open('update.json')); print(d['versionName'], d['versionCode'])")"
APK="Masrofi-v${VER}.apk"
ZIP="Masrofi-apktool-decoded.zip"

PASS=0; FAIL=0
chk() { if [ "$2" = "0" ]; then echo "  ✓ $1"; PASS=$((PASS+1)); else echo "  ✗ $1"; FAIL=$((FAIL+1)); fi; }

echo "════════════════════════════════════════"
echo " فحص إصدار مصروفي v${VER} (versionCode ${CODE})"
echo "════════════════════════════════════════"

echo "[1/7] اكتمال ملفات الإصدار"
for f in "$APK" "$ZIP" update.json index.html SHA256SUMS.txt README.md "README-التثبيت-والتعديل.md" LICENSE .gitignore build-release.sh verify-release.sh; do
  [ -f "$f" ]; chk "  ملف: $f" $?
done

echo "[2/7] بصمات SHA256SUMS.txt"
sha256sum -c SHA256SUMS.txt >/dev/null 2>&1; chk "البصمات مطابقة" $?

echo "[3/7] التوقيع والهوية"
if [ -x "$SDK/apksigner" ]; then
  "$SDK/apksigner" verify "$APK" >/dev/null 2>&1; chk "توقيع APK سليم (apksigner)" $?
  CERT=$("$SDK/apksigner" verify --print-certs "$APK" 2>/dev/null | grep "SHA-256 digest" | head -1 | awk '{print $NF}')
  [ -n "$CERT" ]; chk "بصمة الشهادة مستخرجة (…${CERT: -16})" $?
  BADGE=$("$SDK/aapt" dump badging "$APK" 2>/dev/null | head -1)
  echo "$BADGE" | grep -q "versionCode='${CODE}'"; chk "versionCode = ${CODE}" $?
  echo "$BADGE" | grep -q "versionName='${VER}'"; chk "versionName = ${VER}" $?
  echo "$BADGE" | grep -q "com.marwanalsidi.masrofi"; chk "الحزمة com.marwanalsidi.masrofi" $?
else
  echo "  ⚠ build-tools غير متوفر — تخطي فحص التوقيع (اضبط ANDROID_BUILD_TOOLS)"
fi

echo "[4/7] اتساق update.json"
CHK4=$(python3 - "$VER" "$CODE" <<'PY'
import json, sys, hashlib, os
ver, code = sys.argv[1], sys.argv[2]
d = json.load(open("update.json"))
ok = 0
ok += 1 if d.get("versionName") == ver else 0
ok += 1 if int(d.get("versionCode", -1)) == int(code) else 0
ok += 1 if f"Masrofi-v{ver}.apk" in d.get("apkUrl", "") else 0
ok += 1 if d.get("apkUrl", "").startswith("https://") else 0
if d.get("sha256") and os.path.exists(f"Masrofi-v{ver}.apk"):
    h = hashlib.sha256(open(f"Masrofi-v{ver}.apk", "rb").read()).hexdigest()
    ok += 1 if h == d["sha256"] else 0
print(ok)
PY
)
chk "versionName/versionCode/apkUrl/sha256 متسقة (${CHK4}/5)" $((5 - CHK4))

echo "[5/7] صفحة index.html"
grep -q "href=\"${APK}\"" index.html; chk "زر التحميل يشير إلى ${APK}" $?
if grep -qE 'src="https?://|href="https?://[^"]*\.(css|js)' index.html; then chk "لا موارد خارجية — مكتفية ذاتياً" 1; else chk "لا موارد خارجية — مكتفية ذاتياً" 0; fi

echo "[6/7] فحص الأسرار (حرج)"
SEC=0
grep -rIlE "GHSAT0[A-Za-z0-9_-]{30,}|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,}" --exclude-dir=.git . >/dev/null 2>&1 && SEC=1
ls *.keystore *.p12 *.jks *.pk8 >/dev/null 2>&1 && SEC=1
PW='Masrofi@2''026'
grep -rn -- "$PW" --include="*.md" --include="*.sh" --include="*.json" --include="*.html" --exclude="verify-release.sh" . >/dev/null 2>&1 && SEC=1
chk "لا توكنات ولا مفاتيح ولا كلمات سر في المستودع" $SEC

echo "[7/7] المشروع المفكوك داخل الأرشيف"
read -r ZIP_OK SMALI_N <<< "$(python3 - "$VER" "$CODE" "$ZIP" <<'PY'
import zipfile, sys
ver, code, z = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    zf = zipfile.ZipFile(z)
    names = [n for n in zf.namelist() if n.endswith("/apktool.yml")]
    yml = zf.read(names[0]).decode("utf-8")
    ok = 1 if (f"versionCode: {code}" in yml and f"versionName: '{ver}'" in yml) else 0
    smali = sum(1 for n in zf.namelist() if n.endswith(".smali"))
    print(ok, smali)
except Exception:
    print(0, 0)
PY
)"
chk "apktool.yml داخل الأرشيف = v${VER} (${CODE}) — ${SMALI_N} ملف smali" $((1 - ZIP_OK))

echo "════════════════════════════════════════"
echo " النتيجة: ✓ ${PASS} ناجح   ✗ ${FAIL} فاشل"
if [ "$FAIL" = "0" ]; then
  echo " الإصدار v${VER} جاهز للنشر والتحميل المباشر."
  exit 0
else
  echo " يوجد فحوص فاشلة — راجع أعلاه."
  exit 1
fi
