# دنده آخر

**دنده آخر** یک بازی آفلاین دوبعدی مسابقهٔ درگ از نمای جانبی است؛ ماشین را
تعمیر می‌کنید، قطعه می‌خرید، دقیق تیون می‌کنید و در مسابقه‌های کوتاه با رقیب
محلی رقابت می‌کنید. تمام رابط کاربر فارسی و راست‌به‌چپ است. نسخهٔ اول هیچ
حساب، سرور، تبلیغ، خرید درون‌برنامه‌ای یا تحلیل‌گر ندارد.

## وضعیت

این مخزن در مرحلهٔ **M0 — زیرساخت** است: پروژهٔ Godot، دادهٔ اولیه، خط تولید
دارایی تکرارپذیر، آزمون headless و گردش‌کار CI آماده می‌شوند. قابلیت‌های
مسابقه و گاراژ در milestoneهای بعدی اضافه خواهند شد.

## ساخت و نصب

ساخت Android روی سرور توسعه انجام نمی‌شود. به بخش **Actions** مخزن بروید و
گردش‌کار **CI** را اجرا کنید؛ پس از سبز شدن، فایل `dandeh-akhar-debug-apk`
را از Artifacts همان اجرا دانلود کنید. روی دستگاه Android فایل APK را باز کنید
و نصب از منابع ناشناس را فقط برای مدیر دستگاه فعال کنید. ساخت release تا زمان
ثبت keystore در Secrets فعال نیست.

نسخهٔ موتور در حال حاضر Godot `4.8.stable` است و شناسهٔ بستهٔ پیشنهادی
`com.amin.dandehakhar` در `docs/BUILD.md` ثبت شده است.

## مجوزها

کد با MIT منتشر شده است. وضعیت حقوق قلم، موتور و دارایی‌های تولیدشده در
[`docs/LICENSES.md`](docs/LICENSES.md) ثبت شده است.

ساختهٔ امین — @mozrd

## English

Dandeh Akhar is an offline Persian RTL 2D side-view drag-racing game about car
restoration, readable deep tuning, and short repeatable races. The repository
is currently at M0 foundations. Use GitHub Actions to build the debug APK;
release signing is intentionally gated until a keystore is configured.
