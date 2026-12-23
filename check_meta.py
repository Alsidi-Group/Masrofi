#!/usr/bin/env python3
"""فحص اتساق update.json + SHA256SUMS.txt — سير عمل CI"""
import json, hashlib, sys, os
d = json.load(open("update.json"))
ver = d["versionName"]
errs = []
if not d["apkUrl"].startswith("https://"):
    errs.append("apkUrl ليس https")
if f"Masrofi-v{ver}.apk" not in d["apkUrl"]:
    errs.append("apkUrl لا يطابق الإصدار")
if d.get("sha256"):
    if not os.path.exists(f"Masrofi-v{ver}.apk"):
        errs.append("APK غير موجود في المستودع للتحقق من sha256")
    else:
        h = hashlib.sha256(open(f"Masrofi-v{ver}.apk", "rb").read()).hexdigest()
        if h != d["sha256"]:
            errs.append("sha256 لا يطابق APK")
lines = open("SHA256SUMS.txt").read().strip().splitlines()
for ln in lines:
    h, name = ln.split()
    if not os.path.exists(name):
        errs.append(f"SHA256SUMS: {name} غير موجود")
    elif hashlib.sha256(open(name, "rb").read()).hexdigest() != h:
        errs.append(f"SHA256SUMS: بصمة {name} غير مطابقة")
if errs:
    print("✗", *errs, sep="\n  ")
    sys.exit(1)
print(f"✓ اتساق البيانات الوصفية للإصدار v{ver}")
