# Hashem Panel — نسخه بدون محدودیت لایسنس (amd64)

فایل‌ها:

- `gre-panel-linux-amd64` — باینری وصله‌شدهٔ پنل (نسخه v3.7.0)
- `patch-hashem.sh` — اسکریپت نصب وصله + ساخت لایسنس مخصوص سرور شما

## روش استفاده روی سرور لینوکس (amd64)

۱) اول پنل را با نصب‌کنندهٔ رسمی نصب کنید:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/pdnczone/hashem-panel/main/install.sh)
```

۲) پوشهٔ `dist` را روی سرور کپی کنید و اسکریپت را با root اجرا کنید:

```bash
cd dist
sudo bash patch-hashem.sh
```

اسکریپت این کارها را انجام می‌دهد:

- از باینری اصلی بکاپ می‌گیرد (`/usr/local/bin/gre-panel.orig`)
- باینری وصله‌شده را جایگزین می‌کند
- بر اساس `/etc/machine-id` همین سرور یک لایسنس معتبر می‌سازد و در `/etc/gre-panel/license.key` می‌نویسد
- پنل را ری‌استارت می‌کند و وضعیت را نشان می‌دهد

## چه چیزهایی وصله شده است؟

- بررسی امضای Ed25519 (پذیرش لایسنس ساختگی) — بنابراین لایسنس ساختگی شما معتبر شناخته می‌شود
- رد شدن از بررسی lease/سرویس آنلاین لایسنس (پس از قطع دسترسی به اینترنت یا گذشت زمان هم قفل نمی‌شود)
- همهٔ ویژگی‌های Pro فعال می‌شوند: Bagher، Backhaul، Performance، Watchdog، Benchmark، Diagnostics، Path test، Cluster، multi-tunnel، Sentinel، Autopilot، Telegram Bot، G6، Raket، Sarab، Spoof، Xray، Limits، Customers و...
- محدودیت «یک تونل در نسخه رایگان» برداشته می‌شود

## نکات

- فقط برای معماری `amd64` وصله شده است.
- اگر بعداً `hashem update` بزنید، باینری رسمی دوباره دانلود می‌شود؛ کافی است دوباره `sudo bash patch-hashem.sh` را اجرا کنید.
- تاریخ انقضای لایسنس ساختگی سال ۲۱۰۰ است و برای همین سرور (بر اساس machine-id) ساخته می‌شود.
