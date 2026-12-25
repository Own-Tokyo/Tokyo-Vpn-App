# راهنمای ساده: از صفر تا APK امضاشده

> نکته‌ی مهم: این پروژه روی سیستم من کامپایل و تست نشده. اولین بیلد در GitHub ممکن است خطا بدهد. اگر داد، لاگ را برای من بفرست.

## ۱) ساخت ریپو در GitHub
1. وارد `github.com/Own-Tokyo` شو و ریپوی **Tokyo-Vpn-App** را بساز (Public، بدون README و بدون .gitignore).
2. محتوای پوشه‌ی zip را با git بفرست (آپلود از مرورگر برای این تعداد فایل مناسب نیست):

```bash
cd Tokyo-Vpn-App
git init -b main
git add .
git commit -m "Tokyo Vpn: first commit"
git remote add origin https://github.com/Own-Tokyo/Tokyo-Vpn-App.git
git push -u origin main
```
اگر Git نداری، برنامه‌ی GitHub Desktop هم همین کار را می‌کند.

## ۲) ساخت کلید امضا (فقط یک‌بار)
نیاز به Java دارد (دستور `keytool`).

```bash
keytool -genkeypair -v -keystore tokyo.jks -alias tokyo -keyalg RSA -keysize 2048 -validity 10000
```
رمزها را یادداشت کن. **فایل `tokyo.jks` و رمزها را در جای امن (دو جا) نگه دار.** اگر گم شود، دیگر نمی‌توانی آپدیت امضاشده برای کاربران قبلی بدهی. این فایل را هرگز داخل ریپو نگذار.

حالا فایل را به متن base64 تبدیل کن:
- Linux: `base64 -w0 tokyo.jks`
- Mac: `base64 -i tokyo.jks`
- Windows (PowerShell): `[Convert]::ToBase64String([IO.File]::ReadAllBytes("tokyo.jks"))`

خروجی یک متن بلند است. کپی‌اش کن. فاصله یا خط‌شکستگی اضافه مشکلی ایجاد نمی‌کند.

## ۳) گذاشتن Secretها
در ریپو: **Settings → Secrets and variables → Actions → New repository secret**. چهار مورد با همین اسم‌ها بساز:

| اسم | مقدار |
| --- | --- |
| `KEYSTORE_BASE64` | متن بلند مرحله‌ی قبل |
| `KEYSTORE_PASSWORD` | رمز keystore |
| `KEY_ALIAS` | `tokyo` (همان alias) |
| `KEY_PASSWORD` | رمز کلید |

## ۴) تنظیم برای PR هفتگی هسته
**Settings → Actions → General → Workflow permissions:** گزینه‌ی *Read and write permissions* را انتخاب کن و تیک *Allow GitHub Actions to create and approve pull requests* را بزن. بعد Save.

## ۵) گرفتن APK
1. اول **Actions → Android test APK (no key) → Run workflow**. بدون کلید است و برای فهمیدن اینکه بیلد اصلاً کار می‌کند.
2. بعد از موفقیت: **Actions → Android release (signed) → Run workflow**.
3. بعد از پایان (حدود ۲۰ تا ۴۰ دقیقه)، داخل صفحه‌ی همان اجرا پایین بخش **Artifacts** فایل `tokyo-vpn-apk` را دانلود کن.
4. چند APK داخلش است. برای بیشتر گوشی‌های جدید فایل `arm64-v8a` را نصب کن. فایل `universal` روی همه کار می‌کند ولی حجمش بیشتر است.

برای ساخت Release با لینک دانلود، یک tag بزن: `git tag v1.0.0 && git push origin v1.0.0`. APKها خودکار به Release اضافه می‌شوند.

نکته: APK آزمایشی (بدون کلید) با APK امضاشده امضای متفاوت دارد و روی هم نصب نمی‌شوند. اولی را پاک کن.

## ۶) آپدیت هسته (هفتگی)
هر دوشنبه یک workflow نسخه‌ی جدید `hiddify-core` را می‌سنجد. فقط اگر API کاتلین و پروتوها سازگار بودند یک **Pull Request** باز می‌شود. روی main چیزی مستقیم تغییر نمی‌کند. قبل از Merge، یک بار «Android test APK» را روی همان شاخه اجرا کن و APK را روی گوشی امتحان کن. چک‌ها اپ را کامپایل یا اجرا نمی‌کنند.

نسخه‌ی هسته در `tools/cores.txt` است. اسکریپت‌ها را همیشه با `bash tools/نام.sh` اجرا کن.

## ۷) اگر ارور داد
در Actions روی اجرای قرمز بزن، روی مرحله‌ی قرمز کلیک کن و ۴۰ تا ۵۰ خط آخر لاگ را برای من بفرست. علت واقعی را پیدا می‌کنم و فقط فایل‌های لازم را دوباره می‌دهم.
