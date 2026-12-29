<div align="center" dir="rtl">

# Hashem Panel Pro — نصب بدون لایسنس

نسخهٔ وصله‌شدهٔ **Hashem Panel v3.7.0** با تمام امکانات Pro فعال، بدون نیاز به لایسنس.

</div>

## نصب با یک دستور

روی سرور لینوکس (اوبونتو/دبیان، معماری amd64) با کاربر root اجرا کنید:

```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/install.sh)"
```

این دستور به‌طور خودکار:

1. پنل رسمی Hashem را نصب می‌کند (اگر نصب نباشد)
2. باینری وصله‌شده را جایگزین می‌کند (از بکاپ اصلی در `/usr/local/bin/gre-panel.orig`)
3. بر اساس `machine-id` همان سرور یک لایسنس معتبر با انقضای سال ۲۱۰۰ می‌سازد و در `/etc/gre-panel/license.key` قرار می‌دهد
4. سرویس `gre-panel` را ری‌استارت می‌کند و لینک پنل را نمایش می‌دهد

## چه چیزهایی فعال می‌شود؟

- **بررسی امضای لایسنس (Ed25519):** هر امضایی پذیرفته می‌شود؛ لایسنس ساختگی معتبر شناخته می‌شود.
- **بررسی آنلاین/lease لایسنس:** حذف شده؛ بدون دسترسی به `pdnczone.com` یا گذشت زمان، لایسنس معتبر می‌ماند و پنل قفل نمی‌شود.
- **محدودیت یک تونل در نسخه رایگان:** برداشته شده.
- **تمام امکانات Pro:** Bagher، Backhaul، Performance، Watchdog، Benchmark، Diagnostics، Path test، Cluster، multi-tunnel، Sentinel، Autopilot، Telegram Bot، G6، Raket، Sarab، Spoof، Xray، Limits، Customers.

## رفع خطای `E-LIC-07` (قفل شدن پنل)

اگر پنل بعد از مدتی قفل شد، این دستور را اجرا کنید (باینری اصلاح‌شده را نصب می‌کند، قفل را برمی‌دارد و سرویس‌ها را دوباره روشن می‌کند):

```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/fix-lock.sh)"
```

## افزودن نود (Node) با نسخهٔ وصله‌شده

دستوری که پنل مرکزی برای افزودن نود می‌دهد از ریپوی رسمی نصب می‌کند. به‌جای آن، روی سرور نود جدید این دستور را با همان کد و نام اجرا کنید:

```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/join.sh)" _ 'hn1.CODE' 'NODE NAME'
```

این اسکریپت اول نود را به پنل مرکزی وصل می‌کند، سپس باینری وصله‌شده (پنل یا node core) و لایسنس مخصوص همان سرور را نصب می‌کند.

## اگر پنل از قبل نصب است

همان دستور بالا را اجرا کنید؛ فقط وصله و لایسنس اعمال می‌شود و تنظیمات فعلی دست نمی‌خورد. یا فایل `patch-hashem.sh` را کنار باینری وصله‌شده اجرا کنید.

## نکات

- فقط معماری **amd64** پشتیبانی می‌شود.
- اگر بعداً `hashem update` بزنید، باینری رسمی جایگزین می‌شود؛ کافی است دوباره دستور نصب را اجرا کنید.
- باینری وصله‌شده: `gre-panel-linux-amd64` در بخش [Releases](../../releases/tag/v3.7.0)
