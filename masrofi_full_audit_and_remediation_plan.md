# التقرير الهندسي الشامل وخطة الإصلاح والتحسين — مشروع مصروفي (`Alsidi-Group/Masrofi`)

**الإصدار المفحوص:** `v2.2.1` (`versionCode 26`)  
**الحزمة:** `com.marwanalsidi.masrofi`  
**تاريخ الفحص:** 23 ديسمبر 2026  
**نطاق الفحص:** المستودع العام على GitHub، جميع ملفات الـAPK العشرين (`v1.4.0` – `v2.2.1`)، السكربتات والتوثيق و`index.html`، جميع ملفات الـSmali الـ160 داخل `Masrofi-apktool-decoded.zip`، ملفات الموارد `res/values*/` و`res/layout/` و`res/xml/` و`AndroidManifest.xml` و`apktool.yml`.

> [!CAUTION]
> **أعلى أولوية فورية:** مفتاح التوقيع النشط [masrofi.keystore](file:///home/antigravity/Alsidi-Group/Masrofi/masrofi.keystore) وكلمة سره موجودان علناً في مستودع GitHub **عام**، إضافةً إلى وجود توكن GitHub داخل 3 إصدارات APK تاريخية (`v1.4.0` و`v1.5.0` و`v1.6.0`). ابدأ بالمرحلة 0 قبل أي تعديل برمجي.

---

## 1. الملخص التنفيذي وبطاقة التقييم

| المحور | الحالة الحالية | عدد الملاحظات | الأولوية |
|---|---|---:|---|
| الأمان وسلسلة التوريد (Secrets / Signing / Update) | 🔴 حرج | 5 | فورية (المرحلة 0) |
| صحة المنطق البرمجي (Smali / Android Lifecycle) | 🟠 يحتاج إصلاح | 9 | عالية (المرحلة 1) |
| قاعدة البيانات والأداء (SQLite / Data Integrity) | 🟠 يحتاج إصلاح | 5 | عالية (المرحلة 1–4) |
| الأمان الدفاعي وإدارة الموارد (I/O / CSV / Crypto) | 🟡 متوسط | 5 | متوسطة (المرحلة 1) |
| التعريب والواجهات (13 لغة / XML / Smali strings) | 🟡 ناقص | 4 | متوسطة (المرحلة 3) |
| السكربتات والبناء والتوثيق وهيكلة المستودع | 🟠 غير متسق | 8 | عالية (المرحلة 2) |
| **ما اجتاز الفحص بنجاح** | ✅ سليم | — | `verify-release.sh` (14/14)، بصمات `SHA256SUMS.txt` و`index.html`، صفر مخالفات في `invoke-*`، صفر وصول مباشر لحقول `private` عبر الكلاسات، `CalcEngine` يتحقق من `NaN`/`Infinity`، `usesCleartextTraffic="false"` و`allowBackup="false"`. |

---

## 2. الجدول الرئيسي الشامل لجميع الأخطاء والثغرات

| المعرّف | الفئة | الخطورة | الملف والموقع | الوصف الدقيق للخطأ / الثغرة | الأثر الفعلي | المرحلة |
|---|---|---|---|---|---|---|
| **SEC-01** | أمان / سلسلة توريد | 🔴 حرجة | [masrofi.keystore](file:///home/antigravity/Alsidi-Group/Masrofi/masrofi.keystore) + [build-release.sh:16](file:///home/antigravity/Alsidi-Group/Masrofi/build-release.sh#L16) + [README.md:273](file:///home/antigravity/Alsidi-Group/Masrofi/README.md#L273) + [README-التثبيت-والتعديل.md:296](file:///home/antigravity/Alsidi-Group/Masrofi/README-التثبيت-والتعديل.md#L296) | رفع مفتاح التوقيع النشط (`DE:00:58:A8:...:5A:15:2C`) مع كلمة سره بنص صريح في مستودع عام | أي شخص يمكنه توقيع APK خبيث وتثبيته كتحديث رسمي فوق تطبيق المستخدمين الحاليين | P0 |
| **SEC-02** | أمان / تسريب أسرار | 🔴 حرجة | `Masrofi-v1.4.0.apk`, `Masrofi-v1.5.0.apk`, `Masrofi-v1.6.0.apk` (`resources.arsc`) | توكن GitHub مدمج بالصيغة `token=GHSAT0...JR5A (len=48)` في 3 ملفات APK (التوثيق يذكر `v1.6.0` فقط) | خطر استغلال التوكن إن كان لا يزال فعالاً أو يعطي وصولاً للمستودع/الحساب | P0 |
| **SEC-03** | أمان / تحديثات | 🟠 عالية | `UpdateChecker$2.smali:54-68` | فتح `info.apkUrl` عبر `Intent.ACTION_VIEW` دون فحص البروتوكول (`https://`) أو النطاق الموثوق | توجيه المستخدمين لروابط خبيثة أو مخططات غير آمنة عند اختراق/تزوير `update.json` | P1 |
| **SEC-04** | أمان / تشفير | 🟠 عالية | `Crypto.smali:64-146` | جولة واحدة من `SHA-256` فقط لتجزئة كلمات المرور، والبديل في `catch` يرجع `String.valueOf(input.hashCode())` | سهولة التخمين السريع عند تسرب DB، وسقوط صامت إلى hash غير تشفيري (32-bit) | P1 |
| **SEC-05** | أمان / مصادقة | 🟡 متوسطة | `LoginActivity.smali:128-165` | طول اسم المستخدم الأدنى 2 وكلمة المرور 4 أحرف فقط، ولا يوجد قفل/تأخير بعد المحاولات الفاشلة | ضعف حماية الحساب المحلي ضد التخمين | P1 |
| **SEC-06** | أمان / تصدير CSV | 🟡 متوسطة | `DataActivity.smali:209-259` | دالة `csv(String)` تهرب `,` و`"` فقط دون تحييد بادئات الصيغ (`=`, `+`, `-`, `@`, `\t`, `\r`) أو اقتباس `\n`/`\r` | ثغرة CSV Formula Injection عند فتح الملف في Excel/LibreOffice، وكسر صفوف CSV عند الملاحظات متعددة الأسطر | P1 |
| **SEC-07** | أمان / ContentProvider | 🟢 منخفضة | `ReceiptProvider.smali:83-180` | يفحص `..` و`/` فقط دون `\` و`\0` ودون `getCanonicalPath()`، ولا يتحقق من null لـ `getContext()` و`getExternalFilesDir(null)`، و`getType()` يعيد دائماً `image/jpeg` | احتمال Path Traversal نظري لو مُنح URI، وانهيار NPE عند فصل التخزين الخارجي (`exported="false"` يقلل الخطر) | P1 |
| **SEC-08** | خصوصية / تنظيف بيانات | 🟢 منخفضة | `DBHelper.smali:2136-2159` + `AboutActivity$3.smali:25` | `wipeAll()` يحذف `expenses` و`salary_log` فقط ولا يحذف صور الإيصالات أو `profile.png`؛ ورابط مجموعة واتساب نص صريح رغم وصفه بأنه «مخفي» | بقاء ملفات حساسة على الجهاز بعد «مسح كل البيانات»، وكشف رابط الدعوة للعموم | P2 |
| **BUG-01** | منطق / خدمات الخلفية | 🟠 عالية | `NotificationService.smali` (`onStartCommand`) | يُرجع `const/4 p0, 0x0` (`START_STICKY_COMPATIBILITY = 0`) بينما التوثيق و`update.json` يدّعيان `START_NOT_STICKY` (`0x2`) | عدم تطابق السلوك الفعلي مع الإصلاح المعلن في `v2.2.1` | P1 |
| **BUG-02** | قاعدة بيانات / توقيت | 🟠 عالية | `DBHelper.smali:629, 739, 1484, 1550` | استعلامات `countToday` و`expensesForMonth` و`sumDay` و`sumMonth` تستخدم `strftime(..., ts/1000, 'unixepoch')` بدون `'localtime'` | في ليبيا (`UTC+2`) تُنسب مصروفات `00:00–01:59` لليوم أو الشهر السابق | P1 |
| **BUG-03** | واجهة / دورة حياة | 🟡 متوسطة | `SplashActivity.smali` + `$1` + `$2` | مؤقت `Handler.postDelayed(1100ms)` لا يُخزّن ولا يُلغى عند الضغط على زر «ابدأ» أو في `onDestroy()` | فتح نسختين من `MainActivity`/`LoginActivity` أو إعادة فتح التطبيق بعد الرجوع | P1 |
| **BUG-04** | إشعارات / موارد | 🟡 متوسطة | `NotifyUpdater.smali:370-395` | `cancel()` يلغي الإشعار `0xb` فقط ولا يلغي `0x16` (تنبيه الراتب) ولا `0x15` (اليومي) ولا يستدعي `stopService` ولا يلغي منبه منتصف الليل | بقاء خدمة المقدمة والمنبه يعملان بعد إيقاف الإشعارات من الإعدادات | P1 |
| **BUG-05** | معالجة أخطاء / UX | 🟡 متوسطة | `SalaryActivity$5.smali`, `DataActivity$9.smali`, `AddExpenseActivity.smali:1179` | فشل `Double.parseDouble` (مثل `,` أو أرقام عربية أو نص فارغ) يُرسل إلى `CrashLog.capture`؛ و`SalaryActivity$5` لا يظهر toast، ولا يتم فحص `Double.isFinite`؛ و`AboutActivity$3` يرسل غياب المتصفح/واتساب إلى `CrashLog.capture` | ظهور حوار تقرير انهيار للمستخدم بسبب خطأ إدخال بسيط أو عدم توفر واتساب، وقبول `Infinity` | P1 |
| **BUG-06** | تعدّد خيوط | 🟡 متوسطة | `Fmt.smali:7-11, 69-233` | متغيرات `static final` من `SimpleDateFormat` (`DAY`, `FULL`) و`DecimalFormat` (`NF`) غير محمية بالتزامن أو `ThreadLocal` | تلف المخرجات أو `ArrayIndexOutOfBoundsException` عند الاستدعاء المتزامن من الخدمة/المستقبل والواجهة | P1 |
| **BUG-07** | إشعارات / UX | 🟢 منخفضة | `NotificationService.smali:38` | `notifyDaily()` يستخدم `buildNotif()` الذي يفعّل `setOngoing(true)`، ويشترك `requestCode 0x14` بين إشعارين مع `FLAG_UPDATE_CURRENT` | الإشعار اليومي غير قابل للإزالة بالسحب، وتداخل `PendingIntent` بين الإشعارات | P1 |
| **BUG-08** | مستقبل إقلاع | 🟢 منخفضة | `BootReceiver.smali:18-62` | لا يتحقق من `intent != null`، ويستدعي `startForegroundService` عند `BOOT_COMPLETED` (مقيّد على أندرويد 12+ لنوع `specialUse`) | احتمال NPE أو فشل صامت لإعادة تشغيل الخدمة عند إقلاع الجهاز | P1 |
| **BUG-09** | إعدادات / إذن | 🟢 منخفضة | `SettingsActivity$12.smali:46-68` | يستدعي `requestNotifications()` ثم `startForegroundService()` فوراً قبل انتظار منح إذن `POST_NOTIFICATIONS` على أندرويد 13+ | بدء الخدمة بدون إذن عرض إشعارات فعّال | P2 |
| **DB-01** | قاعدة بيانات / عزل | 🟡 متوسطة | `DBHelper.smali:1000-1027` | جداول `expenses` و`salary_log` و`stores` بلا عمود `user_id` | كل الحسابات المسجلة محلياً تشترك في نفس الرواتب والمصروفات والمتاجر | P4 |
| **DB-02** | قاعدة بيانات / دقة مالية | 🟡 متوسطة | `DBHelper.smali` (عمود `amount REAL`) | تخزين المبالغ بصيغة `REAL`/`double` بدل وحدات صحيحة صغرى (`INTEGER` دراهم/سنتات) | تراكم أخطاء التقريب العشري في `SUM(amount)` وحساب الرصيد | P4 |
| **DB-03** | قاعدة بيانات / أداء | 🟢 منخفضة | `DBHelper.smali:1000-1027` | غياب فهارس (Indexes) على `expenses(ts)` و`salary_log(ts)` | مسح كامل للجدول (Full Table Scan) عند نمو البيانات | P4 |
| **IO-01** | إدارة موارد / تسريب FD | 🟢 منخفضة | `DataActivity.smali:418-809`, `ProfileActivity.smali:1195-1207`, `CrashLog.smali`, `GoogleAuth$1.smali:297-331` | إغلاق `FileOutputStream` / `OutputStreamWriter` / `FileWriter` / `Scanner` / `BufferedReader` خارج كتلة `finally` | تسريب واصفات الملفات (File Descriptors) عند حدوث `IOException` قبل `.close()` | P1 |
| **I18N-01** | تعريب | 🟡 متوسطة | `res/values-{de,es,fr,hi,it,ja,ko,pt,ru,tr,zh}/strings.xml` | نقص **30 نصاً** في 11 لغة غير عربية/إنجليزية (262 نصاً مقابل 292 في `values` و288 في `values-en`) | ظهور شاشات التعديل/الحذف والترخيص وواتساب بالعربية لمستخدمي تلك اللغات | P3 |
| **I18N-02** | تعريب | 🟢 منخفضة | `CrashLog.smali`, `AddExpenseActivity$12.smali`, `CalcEngine.smali`, `DBHelper.smali`, `ReceiptProvider.smali`, `Prefs.smali:51` | نصوص عربية مكتوبة مباشرة داخل ملفات Smali، و`Prefs.THEME_NAMES[0]` ما زال `"زمردي"` بدل `"بنفسجي مصروفي"` | عدم تغيّر رسائل الخطأ والتأكيد والاسم الاحتياطي بتغيير لغة التطبيق | P3 |
| **I18N-03** | تعريب / XML | 🟢 منخفضة | `res/layout/activity_{about,salary,add_expense,data,main,login}.xml` | نصوص وتلميحات عربية مبرمجة مباشرة في XML (مثل `android:text="الإصدار —"`، `android:hint="مبلغ الراتب"`، `android:text="0 د.ل"`) | وميض نص عربي قبل التحديث البرمجي وعدم تعريب التلميحات الأولية | P3 |
| **BLD-01** | بناء / سكربت | 🟠 عالية | [build-release.sh](file:///home/antigravity/Alsidi-Group/Masrofi/build-release.sh#L23-L26) | يتوقع المجلد `decoded-v2.2.1/` بينما `Masrofi-apktool-decoded.zip` يُفك إلى `decoded-v2.2.0/`؛ ويستخدم مسارات ثابتة `/home/z/my-project/...` | فشل البناء مباشرةً لأي مطور أو بيئة CI بعد فك الأرشيف | P2 |
| **BLD-02** | فحص / سكربت | 🟢 منخفضة | [verify-release.sh](file:///home/antigravity/Alsidi-Group/Masrofi/verify-release.sh#L24) | مسار SDK مختلف عن `build-release.sh` (`/home/z/my-project/android/sdk/...`)، واعتماد على `rg` و`--pcre2` | فشل الفحص على الأنظمة التي لا يتوفر فيها ripgrep | P2 |
| **BLD-03** | بناء / صامت | 🟢 منخفضة | [build-release.sh](file:///home/antigravity/Alsidi-Group/Masrofi/build-release.sh#L68-L71) | السكربت يخفي أخطاء `sha256sum` عبر `|| true`، ولا يحدّث `index.html` رغم تعليق السطر 68 | احتمال إصدار بصمات قديمة أو ناقصة دون تنبيه | P2 |
| **DOC-01** | توثيق / خصوصية | 🟡 متوسطة | [index.html](file:///home/antigravity/Alsidi-Group/Masrofi/index.html#L261) + [README.md](file:///home/antigravity/Alsidi-Group/Masrofi/README.md#L211) | الادعاء بأن `update.json` هو «الاتصال الوحيد بالإنترنت» رغم اتصال `GoogleAuth$1.smali:201` بـ `googleapis.com/oauth2/v3/userinfo` | تضليل في بيان الخصوصية وعدم تطابق مع السلوك الفعلي | P2 |
| **DOC-02** | توثيق / اتساق | 🟢 منخفضة | [README.md](file:///home/antigravity/Alsidi-Group/Masrofi/README.md#L1-L201) + [README-التثبيت-والتعديل.md](file:///home/antigravity/Alsidi-Group/Masrofi/README-التثبيت-والتعديل.md#L222-L291) | `README.md` ما زال على `v2.2.0` (`25`)، والملفان يحتويان إشارات قديمة لـ `v1.9.4` و`decoded-v2.0.0/` | ارتباك المطورين والمستخدمين عند اتباع خطوات التثبيت أو البناء | P2 |
| **REPO-01** | هيكلة مستودع | 🟢 منخفضة | جذر المستودع | 20 ملف APK (~8.5 MB) + ملفا `.docx`/`.pdf` داخل Git، مع غياب `.gitignore` و`LICENSE` و`.github/workflows/` | تضخم حجم المستودع (~17 MB) وغياب الأتمتة وملف الترخيص في الجذر | P2 |
| **DEAD-01** | كود ميت | 🟢 منخفضة | `AlarmUtil.smali` + `res/xml/file_paths.xml` | كلاس `AlarmUtil` غير مستدعى في أي مكان، و`file_paths.xml` خاص بـ`FileProvider` غير المعرّف في `AndroidManifest.xml` | تشويش وزيادة حجم المشروع بلا فائدة | P3 |

---

## 3. الدليل التنفيذي الدقيق لإغلاق كل ثغرة وإصلاح كل خطأ

### المرحلة P0 — إجراءات أمنية طارئة (تنفّذ اليوم)

#### 1) إغلاق `SEC-01` — تدوير مفتاح التوقيع وإزالته من Git نهائياً
> [!WARNING]
> بمجرد تدوير المفتاح لن يتمكن المستخدمون الحاليون من الترقية المباشرة من `v2.2.1`؛ لذا يجب نشر تنويه واضح للمستخدمين بتصدير الإيصالات وحذف النسخة القديمة قبل تثبيت `v2.3.0` (بنفس الآلية التي نُفّذت في `v2.1.0`).

```bash
# 1) توليد مفتاح توقيع جديد خارج مجلد المستودع (كلمة سر قوية عشوائية 24+ محرفاً)
mkdir -p ~/.android-keys
keytool -genkeypair -v \
  -keystore ~/.android-keys/masrofi-release-2027.p12 \
  -storetype PKCS12 \
  -alias masrofi \
  -keyalg RSA -keysize 4096 \
  -validity 10950

# 2) إزالة المفتاح القديم من المستودع وتاريخ Git (يفضّل عمل نسخة احتياطية قبل التنفيذ)
git filter-repo --invert-paths --path masrofi.keystore \
  --path Masrofi-v1.4.0.apk \
  --path Masrofi-v1.5.0.apk \
  --path Masrofi-v1.6.0.apk

# 3) إزالة كلمة السر من README.md وREADME-التثبيت-والتعديل.md وbuild-release.sh ثم الدفع القسري
git push --force origin main
```

#### 2) إغلاق `SEC-02` — إلغاء توكن GitHub القديم
1. افتح `GitHub → Settings → Developer settings → Personal access tokens` وتحقق من إلغاء/حذف أي توكن يبدأ بـ `GHSAT0` (سواء fine-grained أو classic).
2. لا ترفع ملفات APK القديمة إلى المستودع؛ انقلها إلى **GitHub Releases** كمرفقات (Assets) ثم احذفها من شجرة `main`.
3. فعّل **Secret Scanning + Push Protection** في `Repo Settings → Code security and analysis`.

---

### المرحلة P1 — إصلاحات الكود والمنطق والأمان (الإصدار `v2.2.2` أو `v2.3.0`)

#### 1) إصلاح `BUG-01` — `NotificationService.smali` (`START_NOT_STICKY`)
في `NotificationService.smali` داخل `.method public onStartCommand(Landroid/content/Intent;II)I`، استبدل الموضعين `const/4 p0, 0x0` بـ `0x2`:
```smali
# BEFORE (START_STICKY_COMPATIBILITY = 0)
    const/4 p0, 0x0
    return p0

# AFTER (START_NOT_STICKY = 2)
    const/4 p0, 0x2
    return p0
```

#### 2) إصلاح `BUG-07` — فصل `PendingIntent` ومنع `setOngoing(true)` للإشعار اليومي
في `NotificationService.smali`:
- اجعل `notifyDaily()` يبني الإشعار بـ `setOngoing(false)` و`setAutoCancel(true)` و`requestCode = 0x17` (23) منفصل عن `0x14` (20).
- في `NotifyUpdater.smali` (`checkSalaryAlert`)، استخدم `requestCode = 0x18` (24) بدل `0x14`.

#### 3) إصلاح `BUG-02` — المنطقة الزمنية في `DBHelper.smali`
عدّل جميع استعلامات `strftime` الأربعة (الأسطر 629، 739، 1484، 1550) بإضافة معامل `'localtime'`:

| الدالة | السطر | قبل | بعد |
|---|---:|---|---|
| `countToday` | 629 | `strftime('%Y-%m-%d', ts/1000, 'unixepoch')=?` | `strftime('%Y-%m-%d', ts/1000, 'unixepoch', 'localtime')=?` |
| `expensesForMonth` | 739 | `strftime('%Y', ts/1000, 'unixepoch')=? AND strftime('%m', ts/1000, 'unixepoch')=?` | `strftime('%Y', ts/1000, 'unixepoch', 'localtime')=? AND strftime('%m', ts/1000, 'unixepoch', 'localtime')=?` |
| `sumDay` | 1484 | `strftime('%Y-%m-%d', ts/1000, 'unixepoch')=?` | `strftime('%Y-%m-%d', ts/1000, 'unixepoch', 'localtime')=?` |
| `sumMonth` | 1550 | `strftime('%Y', ts/1000, 'unixepoch')=? AND strftime('%m', ts/1000, 'unixepoch')=?` | `strftime('%Y', ts/1000, 'unixepoch', 'localtime')=? AND strftime('%m', ts/1000, 'unixepoch', 'localtime')=?` |

#### 4) إغلاق `SEC-03` — التحقق من رابط التحديث `apkUrl` قبل فتحه
في `UpdateChecker$2.smali` (ما يعادله في Java عند التحويل أو عبر دالة مساعدة في Smali):
```java
Uri uri = Uri.parse(u.apkUrl == null ? "" : u.apkUrl.trim());
String scheme = uri.getScheme();
String host = uri.getHost();
boolean allowed = "https".equalsIgnoreCase(scheme)
    && host != null
    && (host.equalsIgnoreCase("github.com")
        || host.equalsIgnoreCase("raw.githubusercontent.com")
        || host.equalsIgnoreCase("objects.githubusercontent.com"));
if (!allowed) {
    Toast.makeText(act, act.getString(R.string.upd_bad_url), Toast.LENGTH_SHORT).show();
    return;
}
act.startActivity(new Intent(Intent.ACTION_VIEW, uri));
```
> إضافةً إلى ذلك: يُنصح بتضمين حقل `sha256` داخل `update.json` وعرضه للمستخدم في حوار التحديث.

#### 5) إغلاق `SEC-04` — تقوية `Crypto.java` / `Crypto.smali`
- **بدلاً من جولة SHA-256 واحدة وبديل `hashCode()`:** استخدم `PBKDF2WithHmacSHA256` (مثلاً `120000` تكرار ومفتاح 256-bit) مع `MessageDigest.isEqual(...)` للمقارنة ثابتة الزمن.
- **في حال الإخفاق:** أعد رمي `IllegalStateException` ولا تعد أبداً `String.valueOf(input.hashCode())`.
- **التوافق مع الحسابات القديمة:** خزّن البادئة `pbkdf2$120000$<salt>$<hash>`، وعند نجاح تسجيل الدخول بحساب قديم (SHA-256 فقط) أعد تجزئته تلقائياً إلى PBKDF2 وحفظه.

```java
public static String hashPassword(String password, String salt) {
    try {
        PBEKeySpec spec = new PBEKeySpec(
            password.toCharArray(),
            salt.getBytes(StandardCharsets.UTF_8),
            120_000,
            256
        );
        SecretKeyFactory skf = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256");
        byte[] hash = skf.generateSecret(spec).getEncoded();
        return toHex(hash);
    } catch (Exception e) {
        throw new IllegalStateException("Password hashing unavailable", e);
    }
}
```

#### 6) إغلاق `SEC-05` — سياسة كلمة مرور وقفل محاولات في `LoginActivity`
- رفع الحد الأدنى لكلمة المرور من `4` إلى `8` أحرف (على الأقل عند **إنشاء حساب جديد** حتى لا يتعطل تسجيل الدخول للحسابات القديمة).
- إضافة عدّاد محاولات فاشلة في `Prefs` (`login_fail_count` + `login_lock_until`): بعد 5 محاولات خاطئة يُجمّد زر الدخول 30 ثانية ثم تتضاعف المدة.

#### 7) إغلاق `SEC-06` — حماية `DataActivity.csv(String)` من CSV Formula Injection
استبدل منطق `csv(String)` بهذا السلوك الآمن:
```java
private String csv(String s) {
    if (s == null) return "";
    // تحييد بادئات الصيغ لمنع تنفيذ الأوامر عند الفتح في Excel/Calc
    if (!s.isEmpty()) {
        char c = s.charAt(0);
        if (c == '=' || c == '+' || c == '-' || c == '@' || c == '\t' || c == '\r') {
            s = "'" + s;
        }
    }
    if (s.contains(",") || s.contains("\"") || s.contains("\n") || s.contains("\r")) {
        return "\"" + s.replace("\"", "\"\"") + "\"";
    }
    return s;
}
```

#### 8) إصلاح `BUG-03` — منع فتح `SplashActivity` مرتين
أضف حقلين في `SplashActivity`: `handler` (`android.os.Handler`) و`go` (`java.lang.Runnable`) و`launched` (`boolean`):
```java
private final Handler handler = new Handler(Looper.getMainLooper());
private boolean launched = false;
private final Runnable go = this::openNext;

private void openNext() {
    if (launched || isFinishing() || isDestroyed()) return;
    launched = true;
    handler.removeCallbacks(go);
    Class<?> target = Prefs.loggedIn(this) ? MainActivity.class : LoginActivity.class;
    startActivity(new Intent(this, target));
    finish();
}

@Override
protected void onDestroy() {
    handler.removeCallbacks(go);
    super.onDestroy();
}
```
استدعِ `openNext()` من زر «ابدأ» ومن `handler.postDelayed(go, 1100)`.

#### 9) إصلاح `BUG-04` و`BUG-08` و`BUG-09` — دورة حياة الإشعارات والخدمات
- في **`NotifyUpdater.cancel(Context ctx)`**:
  ```java
  nm.cancel(11); // ID المستمر
  nm.cancel(21); // الإشعار اليومي
  nm.cancel(22); // تنبيه الراتب
  ctx.stopService(new Intent(ctx, NotificationService.class));
  // إلغاء PendingIntent الخاص بـ MidnightReceiver (requestCode 30)
  ```
- في **`BootReceiver.onReceive`**: أضف `if (intent == null) return;` واستخدم جدولة `MidnightReceiver.schedule(context)` بدل `startForegroundService` من الخلفية (أو احصر بدء الخدمة في مقدمة التطبيق).
- في **`SettingsActivity$12`**: لا تستدعِ `startForegroundService` إلا بعد التحقق من `Perm.notificationsGranted(act)` (وإلا انتظر `onRequestPermissionsResult`).

#### 10) إصلاح `BUG-05` — معالجة أخطاء الإدخال الرقمي دون تلويث `CrashLog`
في `SalaryActivity$5.smali` و`DataActivity$9.smali` و`AddExpenseActivity.smali`:
1. طبعن الإدخال أولاً: تحويل الأرقام العربية (`٠-٩` → `0-9`) واستبدال `,` بـ `.` ثم `trim()`.
2. تحقق من `Double.isFinite(val) && val > 0.0`.
3. افصل `catch (NumberFormatException e)` عن `catch (Throwable t)` وأظهر للمستخدم `Toast` واضحاً **دون** استدعاء `CrashLog.capture(...)`.
4. في `AboutActivity$3.smali`: عند `ActivityNotFoundException` أظهر Toast مناسباً ("لا يوجد تطبيق لفتح الرابط") بدل `CrashLog.capture(...)`.

#### 11) إصلاح `BUG-06` — أمان الخيوط في `Fmt.smali`
استبدل الحقول `static final SimpleDateFormat/DecimalFormat` إما بـ `ThreadLocal<SimpleDateFormat>` / `ThreadLocal<DecimalFormat>` أو بإنشاء نسخة داخل الدالة (منخفض التكلفة جداً في أندرويد لعدد الصفوف المحدود).

#### 12) إصلاح `SEC-07` و`IO-01` — `ReceiptProvider` وإغلاق الموارد في `finally`
- في `ReceiptProvider.openFile()`:
  1. تحقق من `getContext() != null` و`baseDir != null`.
  2. ارفض الأسماء التي تحتوي `..` أو `/` أو `\` أو `\0`.
  3. تحقق أن `file.getCanonicalPath().startsWith(dir.getCanonicalPath() + File.separator)`.
  4. حدّد `getType()` حسب الامتداد (`.png` → `image/png`، `.jpg`/`.jpeg` → `image/jpeg`).
- في `DataActivity.smali` و`ProfileActivity.smali` و`CrashLog.smali` و`GoogleAuth$1.smali`: أغلق كل `Stream`/`Writer`/`Reader`/`Scanner` داخل كتلة `finally` (أو `try-with-resources` عند الانتقال لـJava/Kotlin).

---

### المرحلة P2 — إصلاح السكربتات والتوثيق وهيكلة المستودع

#### 1) إصلاح `BLD-01` و`BLD-03` — [build-release.sh](file:///home/antigravity/Alsidi-Group/Masrofi/build-release.sh)
```bash
#!/usr/bin/env bash
set -euo pipefail

VER="${1:-2.2.2}"
VERSION_CODE="${2:-27}"
ALIAS="${KS_ALIAS:-masrofi}"
KS="${KS:?اضبط متغير البيئة KS بمسار مفتاح التوقيع خارج المستودع}"
KS_PASS="${KS_PASS:?اضبط متغير البيئة KS_PASS بكلمة سر المفتاح}"
KEY_PASS="${KEY_PASS:-$KS_PASS}"

HERE="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_BUILD_TOOLS:-/opt/android-sdk/build-tools/34.0.0}"
APKTOOL="${APKTOOL:-$(command -v apktool || echo "$HERE/tools/apktool.jar")}"
OUT="$HERE/Masrofi-v${VER}.apk"

# اكتشاف مجلد المشروع المفكوك تلقائياً (يدعم decoded/ أو decoded-v*)
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

if [ -n "${SRC:-}" ] && [ -d "$SRC" ]; then
  BUILD_SRC="$SRC"
else
  unzip -q "$HERE/Masrofi-apktool-decoded.zip" -d "$TMP/src"
  BUILD_SRC="$(find "$TMP/src" -maxdepth 2 -name apktool.yml -printf '%h\n' | head -n 1)"
  [ -n "$BUILD_SRC" ] || { echo "✗ لم يُعثر على apktool.yml داخل الأرشيف"; exit 1; }
fi

# التحقق من الأدوات
for t in aapt apksigner zipalign; do
  [ -x "$SDK/$t" ] || { echo "✗ أداة ناقصة: $SDK/$t"; exit 1; }
done
[ -f "$KS" ] || { echo "✗ مفتاح التوقيع غير موجود: $KS"; exit 1; }

# تحديث الإصدار في apktool.yml
python3 - "$BUILD_SRC/apktool.yml" "$VER" "$VERSION_CODE" <<'PY'
import re, sys
p, ver, code = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding="utf-8").read()
s = re.sub(r"versionCode:\s*\d+", f"versionCode: {code}", s)
s = re.sub(r"versionName:\s*['\"]?[\d.]+['\"]?", f"versionName: '{ver}'", s)
open(p, "w", encoding="utf-8").write(s)
PY

# البناء + المحاذاة + التوقيع (يدعم jar أو أمر apktool مباشرة)
if [ -f "$APKTOOL" ]; then
  java -jar "$APKTOOL" b "$BUILD_SRC" -o "$TMP/unsigned.apk" --use-aapt2
else
  "$APKTOOL" b "$BUILD_SRC" -o "$TMP/unsigned.apk" --use-aapt2
fi

"$SDK/zipalign" -f -p 4 "$TMP/unsigned.apk" "$TMP/aligned.apk"
"$SDK/apksigner" sign --ks "$KS" --ks-key-alias "$ALIAS" \
  --ks-pass "env:KS_PASS" --key-pass "env:KEY_PASS" \
  --out "$OUT" "$TMP/aligned.apk"

"$SDK/apksigner" verify "$OUT"
(cd "$HERE" && sha256sum "Masrofi-v${VER}.apk" "Masrofi-apktool-decoded.zip" "update.json" > SHA256SUMS.txt)
echo "✓ تم بناء وتوقيع وفحص $OUT"
```
> لاحظ استخدام `--ks-pass "env:KS_PASS"` بدلاً من `pass:` حتى لا تظهر كلمة السر في قائمة العمليات (`ps aux`).

#### 2) إصلاح `BLD-02` — [verify-release.sh](file:///home/antigravity/Alsidi-Group/Masrofi/verify-release.sh)
- توحيد مسار البحث عن `build-tools` مع `build-release.sh`.
- استبدال جميع أوامر `rg` بـ `grep -E` / `grep -o` (متوفرة افتراضياً على كل نظام) واستخدام Python لفحص الروابط الخارجية في `index.html`.
- قراءة `VER` و`CODE` ديناميكياً من `update.json` حتى لا يحتاج المطور لتعديلهما في ملفين كل إصدار.

#### 3) إصلاح `DOC-01` و`DOC-02` — التوثيق وبيان الخصوصية
- حدّث [README.md](file:///home/antigravity/Alsidi-Group/Masrofi/README.md) ليطابق الإصدار الحالي، أو اجعله يوجّه لملف واحد فقط (تجنّب التكرار بين `README.md` و`README-التثبيت-والتعديل.md`).
- أزل جميع الإشارات القديمة لـ `v1.9.4` و`decoded-v2.0.0/`، وأزل أي ذكر لكلمة سر الـkeystore.
- عدّل قسم الخصوصية في [index.html](file:///home/antigravity/Alsidi-Group/Masrofi/index.html#L256-L263) و`README.md` ليذكر بوضوح:
  1. الاتصال بخدمة `update.json` عبر GitHub / jsDelivr للتحقق من التحديثات.
  2. الاتصال بـ `https://www.googleapis.com/oauth2/v3/userinfo` **فقط** عند اختيار تسجيل الدخول عبر Gmail للتحقق من البريد الإلكتروني.
  3. فتح رابط مجموعة واتساب في المتصفح/واتساب **فقط** عند نقر المستخدم على «تواصل الآن».
- عدّل `wipeAll()` أو أضف خياراً منفصلاً لمسح صور الإيصالات (`getExternalFilesDir/receipts/`) وصورة الملف الشخصي (`profile.png`).

#### 4) إغلاق `REPO-01` — ملفات معيارية مقترحة للمستودع

**`.gitignore`:**
```gitignore
# Android signing secrets — NEVER commit
*.keystore
*.jks
*.p12
*.pk8
*.pem
keystore.properties

# Build outputs & decoded working folders
decoded-v*/
build/
dist/
*.apk
*.aab
*.idsig
tmp/

# OS / IDE
.DS_Store
Thumbs.db
.idea/
.vscode/
*.swp
```

- **نسخ `assets/LICENSE` إلى جذر المستودع باسم `LICENSE`** ليتعرّف عليه GitHub تلقائياً (`licenseInfo: MIT`).
- **إنشاء `.github/workflows/verify.yml`** لتشغيل الفحص التلقائي على كل Push/PR (التحقق من `update.json` و`SHA256SUMS.txt`، وفحص عدم وجود أسرار/مفاتيح، وتدقيق الـSmali عبر `audit_invokes.py`).

---

### المرحلة P3 — التعريب وتنظيف الكود الميت

| المهمة | الملفات المعنية | التنفيذ الدقيق |
|---|---|---|
| إضافة **30 نصاً مفقوداً** في 11 لغة | `res/values-{de,es,fr,hi,it,ja,ko,pt,ru,tr,zh}/strings.xml` | ترجمة وإضافة المفاتيح: `act_amount`, `act_delete`, `act_item`, `act_save`, `amt_hint`, `del_confirm_msg`, `del_yes`, `edit_saved`, `ex_del_done`, `ex_del_title`, `items_btn`, `items_empty`, `items_title`, `lic_body`, `lic_ok`, `lic_title`, `note_hint`, `row_menu_title`, `sal_del_confirm`, `sal_del_done`, `sal_edit_done`, `sal_menu_title`, `set_license`, `set_license_d`, `wa_btn`, `wa_contact` (+ التأكد من وراثة `app_name` و`update_url*` من `values/`). |
| نقل النصوص العربية من Smali إلى `strings.xml` | `CrashLog.smali` (3 نصوص)، `AddExpenseActivity$12.smali` (1)، `CalcEngine.smali` (1)، `DBHelper.smali` (1)، `ReceiptProvider.smali` (1) | استبدال `const-string` بـ `Context.getString(R.string.*)`. |
| تحديث اسم المظهر الافتراضي الاحتياطي | `Prefs.smali:51` | تغيير `"زمردي"` إلى `"بنفسجي مصروفي"`. |
| تعريب نصوص وتلميحات XML | `activity_{about,salary,add_expense,data,main,login}.xml` | استبدال النصوص والتلميحات الصلبة بـ `@string/...`. |
| حذف الملفات الميتة | `AlarmUtil.smali` و`res/xml/file_paths.xml` | التحقق مرة أخيرة بعدم وجود أي مرجع ثم حذفهما قبل البناء التالي. |

---

## 4. مقترحات تحسينات استراتيجية للمشروع (Roadmap)

| الأولوية | التحسين المقترح | الفائدة للمشروع والمستخدم | الجهد التقديري |
|---|---|---|---|
| **عالية** | **الهجرة من تعديل Smali إلى مشروع Android Studio (Kotlin + Gradle)** | ينهي جذرياً أخطاء `VerifyError` و`IllegalAccessError` ويجعل الصيانة والاختبارات الآلية والمراجعات أسرع بـ 10 أضعاف، ويتيح تفعيل R8/ProGuard. | متوسط–كبير |
| **عالية** | **تخزين المبالغ المالية بوحدات صحيحة (`INTEGER` دراهم/سنتات) + `BigDecimal`** | يقضي تماماً على أخطاء التقريب العشري في التقارير والرصيد التراكمي. | متوسط |
| **عالية** | **إضافة فهارس SQLite وعزل `user_id`** | فهرسا `CREATE INDEX idx_expenses_ts ON expenses(ts)` و`idx_salary_ts ON salary_log(ts)` لتسريع الاستعلامات، وعمود `user_id` لعزل الحسابات المتعددة. | صغير–متوسط |
| **عالية** | **نسخ احتياطي واستعادة مشفّرة (JSON/ZIP عبر Storage Access Framework)** | يحمي بيانات المستخدمين عند تغيير الهاتف أو تغيير شهادة التوقيع (خاصة عند الانتقال بعد تدوير المفتاح!). | متوسط |
| **متوسطة** | **استبدال `ForegroundService (specialUse)` بـ `WorkManager` لإشعار منتصف الليل** | يضمن توافقاً مستقبلياً كاملاً مع قيود أندرويد 14/15/16 ويوفر البطارية ويمنع `ForegroundServiceStartNotAllowedException` نهائياً. | متوسط |
| **متوسطة** | **قفل بيومتري (بصمة/وجه) للتطبيق عبر `BiometricPrompt`** | حماية إضافية لخصوصية البيانات المالية على جهاز المستخدم. | صغير |
| **متوسطة** | **اختبارات آلية + CI (`audit_invokes` + Unit Tests)** | اختبار `DBHelper` (بما فيها حدود منتصف الليل UTC+2)، `CalcEngine`، `Crypto`، و`csv()` تلقائياً في كل PR. | متوسط |
| **تحسين UX** | **ميزانيات وتقارير ورسوم بيانية شهرية وتصنيف المصروفات** | تحديد سقف شهري لكل فئة، مقارنة الشهر الحالي بالسابق، بحث وتصفية حسب المتجر أو طريقة الدفع. | متوسط |
| **تحسين UX** | **التمييز بين رمزي اليوان الصيني والين الياباني** | في `Prefs.smali:224-235` كلاهما يستخدم الرمز `¥` — يفضّل استخدام `CN¥` و`JP¥` أو رموز ISO (`CNY`/`JPY`). | صغير |

---

## 5. قائمة تحقق تنفيذية (Checklist)

- [ ] **P0:** توليد keystore جديد خارج المستودع + إزالة `masrofi.keystore` وAPKs القديمة (`v1.4.0`–`v1.6.0`) من Git والتاريخ.
- [ ] **P0:** إلغاء توكن `GHSAT0...` في إعدادات GitHub وتفعيل Secret Scanning.
- [ ] **P1:** إصلاح `NotificationService.onStartCommand` (`0x2` = `START_NOT_STICKY`).
- [ ] **P1:** إضافة `'localtime'` لاستعلامات `strftime` الأربعة في `DBHelper.smali`.
- [ ] **P1:** تقييد `apkUrl` في `UpdateChecker$2.smali` بـ `https://` ونطاقات GitHub الموثوقة.
- [ ] **P1:** ترقية `Crypto` إلى PBKDF2 وإزالة بديل `hashCode()`.
- [ ] **P1:** إصلاح race condition في `SplashActivity` و`cancel()` في `NotifyUpdater` وحماية `Fmt.smali`.
- [ ] **P1:** حماية `DataActivity.csv()` وفصل `NumberFormatException` عن `CrashLog` وفحص `Double.isFinite`.
- [ ] **P1:** تحصين `ReceiptProvider` و`BootReceiver` وإغلاق جميع التدفقات في `finally`.
- [ ] **P2:** إصلاح `build-release.sh` و`verify-release.sh`، وإضافة `.gitignore` و`LICENSE` وCI workflow، وتحديث التوثيق وبيان الخصوصية.
- [ ] **P3:** استكمال 30 نصاً في 11 لغة، نقل نصوص Smali وXML إلى `strings.xml`، وحذف `AlarmUtil.smali` و`file_paths.xml`.
- [ ] **P4:** التخطيط للهجرة إلى مشروع Gradle/Kotlin مع نسخ احتياطي مشفّر وعزل `user_id` وفهارس SQLite و`WorkManager`.
