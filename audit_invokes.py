#!/usr/bin/env python3
"""audit_invokes.py — تدقيق استدعاءات smali: عدد السجلات مقابل التوقيع
القاعدة: العدد المتوقع = مجموع عرض المعاملات (J/D = 2، الباقي = 1) + 1 إذا كانت الطريقة غير ساكنة (this)
"""
import re, sys, os

def audit(path):
    src = open(path, encoding="utf-8").read()
    issues = []
    for ln, line in enumerate(src.split("\n"), 1):
        m = re.match(r"\s*(invoke-\w+(?:/range)?)\s*\{([^}]*)\},\s*(L[^;]+;)->([^(]+)\(([^)]*)\)", line)
        if not m:
            continue
        op, regs, cls, name, params = m.groups()
        regs = regs.strip()
        # عدد السجلات: صيغة range "vX .. vY" = فرق + 1، وإلا عدّ الفواصل
        if ".." in regs:
            mm = re.match(r"([vp]\d+)\s*\.\.\s*([vp]\d+)$", regs)
            n = int(mm.group(2)[1:]) - int(mm.group(1)[1:]) + 1 if mm else 0
        else:
            n = 0 if not regs else len(regs.split(","))
        # عرض كل معامل بالسجلات: المراجع (المصفوفات والكائنات) = 1، وJ/D السقالية = 2
        base = 0
        for arr_obj, arr_prim, scalar, obj in re.findall(r"(\[+L[^;]+;)|(\[+[ZBCSIJFD])|([ZBCSIJFD])|(L[^;]+;)", params):
            if scalar and scalar in ("J", "D"):
                base += 2
            else:
                base += 1
        if op.startswith("invoke-static"):
            ok = (n == base) or ("range" in op and n == base)
        else:
            ok = (n == base + 1) or ("range" in op and n == base + 1)
        if not ok:
            issues.append(f"{path}:{ln}  {op} {{ {regs.strip()} }} ← {name}({params})  السجلات={n} المتوقع={base}{'+1(this)' if not op.startswith('invoke-static') else ''}")
    return issues

if __name__ == "__main__":
    total = 0
    for p in sys.argv[1:]:
        iss = audit(p)
        total += len(iss)
        for i in iss:
            print("✗", i)
    print(f"── التدقيق انتهى: {total} مخالفة في {len(sys.argv)-1} ملف")
    sys.exit(1 if total else 0)
