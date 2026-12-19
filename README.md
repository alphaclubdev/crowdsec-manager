
# CrowdSec Manager

**A simple command-line management tool for CrowdSec.**

CrowdSec Manager (`csm`) is a lightweight Bash-based CLI tool designed to simplify the management of the CrowdSec security engine on Ubuntu servers.

It provides an interactive menu for monitoring CrowdSec services, viewing security alerts, managing IP decisions, checking SSH protection, and controlling the Firewall Bouncer.

[English](#english) | [فارسی](#فارسی)

---

<a name="english"></a>
# English Documentation

## Overview

CrowdSec Manager is designed to make common CrowdSec management tasks easier through a simple, interactive command-line interface.

Instead of remembering multiple `cscli` and `systemctl` commands, administrators can use the `csm` command to access the main management functions from one menu.

## Features

- **Service Status:** Check CrowdSec and Firewall Bouncer service status.
- **List Banned IPs:** View active CrowdSec decisions.
- **Security Alerts:** Review detected security alerts.
- **Ban an IP:** Manually block an IPv4 or IPv6 address for a specified duration.
- **Unban an IP:** Remove active decisions for a specified IP address.
- **Bouncer Status:** Check the Firewall Bouncer service and registered bouncers.
- **SSH Protection Status:** Check the SSH detection collection and log acquisition configuration.
- **Update CrowdSec Hub:** Refresh the CrowdSec Hub index.
- **Restart CrowdSec:** Restart the CrowdSec service.
- **Restart Firewall Bouncer:** Restart the firewall integration service.
- **View Logs:** Display recent CrowdSec service logs.

## Requirements

- Ubuntu 22.04 LTS or Ubuntu 24.04 LTS
- Root or sudo access
- Internet connection during installation

The installer installs the following dependencies and components:

- Python 3
- curl
- ca-certificates
- CrowdSec
- CrowdSec Firewall Bouncer for IPTables

## Installation

The recommended installation method is to use the official installation script.

Run the following command on your Ubuntu server:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/install.sh | sudo bash
```

The installer performs the following operations:

1. Checks root privileges and the supported Ubuntu version.
2. Updates the package index and installs required dependencies.
3. Adds the official CrowdSec repository.
4. Installs CrowdSec and the IPTables Firewall Bouncer.
5. Installs the `crowdsecurity/sshd` collection.
6. Configures SSH log acquisition when `/var/log/auth.log` is available and no existing configuration is detected.
7. Enables and starts CrowdSec and the Firewall Bouncer.
8. Downloads and validates `manager.sh` and `security.sh`.
9. Installs both application files in `/usr/local/lib/crowdsec-manager/`.
10. Creates the `csm` command launcher in `/usr/local/bin/`.

After installation, the `csm` command will be available.

## Launching CrowdSec Manager

Run:

```bash
sudo csm
```

The application requires root privileges to perform management operations.

## Main Menu

CrowdSec Manager provides the following options:

| Option | Function |
|---|---|
| 1 | Service Status |
| 2 | List Banned IPs |
| 3 | View Security Alerts |
| 4 | Ban an IP |
| 5 | Unban an IP |
| 6 | Bouncer Status |
| 7 | SSH Protection Status |
| 8 | Update CrowdSec Hub Index |
| 9 | Restart CrowdSec |
| 10 | Restart Firewall Bouncer |
| 11 | View CrowdSec Logs |
| 0 | Exit |

## Managing IP Addresses

### Ban an IP Address

Select:

```text
4) Ban an IP
```

Enter the IP address and the desired ban duration.

Examples:

```text
30s
30m
4h
24h
```

Supported duration units:

- `s` — Seconds
- `m` — Minutes
- `h` — Hours

The tool validates IPv4 and IPv6 addresses and checks the duration format before proceeding.

A confirmation is required before the IP address is blocked.

**Important:** Never block your own server management IP address. Doing so may interrupt your SSH connection and prevent further remote access.

### Unban an IP Address

Select:

```text
5) Unban an IP
```

Enter the IP address and confirm the operation.

CrowdSec Manager will request removal of active decisions associated with that IP.

## SSH Protection

CrowdSec Manager installs the official CrowdSec SSH detection collection:

```bash
crowdsecurity/sshd
```

The installer also checks whether `/var/log/auth.log` exists.

If it does, and no existing SSH acquisition configuration is detected, the installer creates:

```text
/etc/crowdsec/acquis.d/sshd.yaml
```

Example configuration:

```yaml
filenames:
  - /var/log/auth.log
labels:
  type: syslog
```

### Verify SSH Log Acquisition

Run:

```bash
sudo cscli metrics show acquisition
```

You can also select:

```text
7) SSH Protection Status
```

from the manager menu.

**Note:** SSH protection requires both the appropriate detection collection and correctly configured log acquisition. The presence of the collection alone does not guarantee that SSH logs are being processed.

If `/var/log/auth.log` is unavailable, manual log acquisition configuration may be required. The acquisition metrics displayed by CrowdSec include all configured log sources, not exclusively SSH.

## Firewall Bouncer

CrowdSec Firewall Bouncer connects CrowdSec decisions to the server firewall.

When CrowdSec makes a blocking decision, the Bouncer is responsible for applying that decision through the firewall integration.

Check its status from the manager:

```text
6) Bouncer Status
```

To restart it:

```text
10) Restart Firewall Bouncer
```

The installer currently installs the IPTables Bouncer package.

**Warning:** Firewall Bouncer installation and operation affect firewall rules. Make sure you have an alternative access method before making firewall-related changes on a remote server.

## Useful Commands

Check CrowdSec service status:

```bash
sudo systemctl status crowdsec
```

Check Firewall Bouncer status:

```bash
sudo systemctl status crowdsec-firewall-bouncer
```

List active decisions:

```bash
sudo cscli decisions list
```

List security alerts:

```bash
sudo cscli alerts list
```

List registered bouncers:

```bash
sudo cscli bouncers list
```

Check acquisition metrics:

```bash
sudo cscli metrics show acquisition
```

View recent CrowdSec logs:

```bash
sudo journalctl -u crowdsec -n 50 --no-pager
```

## Uninstallation

To remove CrowdSec Manager, run:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/uninstall.sh | sudo bash
```

The uninstaller asks for confirmation before removing the manager.

**Important:** Uninstallation removes only CrowdSec Manager files:

```text
/usr/local/bin/csm
/usr/local/lib/crowdsec-manager/
```

It does not uninstall or modify:

- CrowdSec
- CrowdSec Firewall Bouncer
- CrowdSec configuration files
- CrowdSec decisions and alerts
- Firewall rules

CrowdSec and its Firewall Bouncer remain installed.

## Project Structure

```text
crowdsec-manager/
├── install.sh
├── manager.sh
├── security.sh
├── uninstall.sh
├── README.md
├── TODO.md
└── LICENSE
```

| File | Description |
|---|---|
| `install.sh` | Installs CrowdSec, Firewall Bouncer, and CrowdSec Manager |
| `manager.sh` | Main interactive management application |
| `security.sh` | Security reports and IP protection management functions |
| `uninstall.sh` | Removes CrowdSec Manager only |
| `README.md` | Project documentation |
| `TODO.md` | Project task list |
| `LICENSE` | MIT License |

## Security Notes

- Always review IP addresses before banning them.
- Avoid blocking your own management IP.
- Make sure SSH log acquisition is configured correctly.
- Verify that CrowdSec and the Firewall Bouncer are running.
- Keep CrowdSec and its Hub components updated.
- Test firewall-related changes carefully, especially on remote servers.

## License

This project is distributed under the MIT License. See the `LICENSE` file for details.

## Disclaimer

CrowdSec Manager is an independent community project and is not an official CrowdSec product.

CrowdSec Manager provides a convenient interface for selected CrowdSec operations. It does not replace proper server security practices, firewall configuration, monitoring, or regular maintenance.

---

<a name="فارسی"></a>
# مستندات فارسی

## معرفی پروژه

**CrowdSec Manager** یک ابزار خط فرمان سبک و ساده است که با زبان Bash توسعه داده شده و مدیریت موتور امنیتی CrowdSec را در سرورهای Ubuntu آسان‌تر می‌کند.

این ابزار با ارائه یک منوی تعاملی، امکان مشاهده وضعیت سرویس‌ها، بررسی هشدارهای امنیتی، مدیریت IPهای مسدودشده، بررسی محافظت SSH و کنترل Firewall Bouncer را فراهم می‌کند.

هدف پروژه این است که مدیر سرور بتواند بدون نیاز به حفظ کردن تعداد زیادی دستور، عملیات رایج CrowdSec را از طریق یک منوی ساده انجام دهد.

## قابلیت‌ها

- **وضعیت سرویس‌ها:** مشاهده وضعیت CrowdSec و Firewall Bouncer.
- **مشاهده IPهای مسدودشده:** نمایش تصمیم‌های فعال CrowdSec.
- **هشدارهای امنیتی:** مشاهده هشدارهای شناسایی‌شده.
- **مسدودسازی IP:** مسدود کردن دستی آدرس‌های IPv4 و IPv6 برای مدت مشخص.
- **رفع مسدودی IP:** حذف تصمیم‌های فعال مربوط به یک IP.
- **وضعیت Bouncer:** بررسی سرویس Firewall Bouncer و Bouncerهای ثبت‌شده.
- **وضعیت محافظت SSH:** بررسی نصب مجموعه تشخیص SSH و تنظیمات دریافت لاگ.
- **به‌روزرسانی CrowdSec Hub:** به‌روزرسانی فهرست Hub.
- **راه‌اندازی مجدد CrowdSec:** Restart سرویس CrowdSec.
- **راه‌اندازی مجدد Firewall Bouncer:** Restart سرویس Bouncer.
- **مشاهده لاگ‌ها:** نمایش آخرین لاگ‌های سرویس CrowdSec.

## پیش‌نیازها

- Ubuntu 22.04 LTS یا Ubuntu 24.04 LTS
- دسترسی Root یا sudo
- اتصال اینترنت هنگام نصب

اسکریپت نصب، وابستگی‌ها و اجزای زیر را نصب می‌کند:

- Python 3
- curl
- ca-certificates
- CrowdSec
- CrowdSec Firewall Bouncer for IPTables

## نصب

برای نصب، کافی است دستور زیر را در ترمینال سرور Ubuntu اجرا کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/install.sh | sudo bash
```

اسکریپت نصب به‌ترتیب اقدامات زیر را انجام می‌دهد:

1. بررسی دسترسی Root و نسخه سیستم‌عامل.
2. به‌روزرسانی فهرست بسته‌ها و نصب وابستگی‌های موردنیاز.
3. اضافه کردن مخزن رسمی CrowdSec.
4. نصب CrowdSec و Firewall Bouncer مخصوص IPTables.
5. نصب مجموعه تشخیص حملات SSH با نام `crowdsecurity/sshd`.
6. بررسی وجود فایل لاگ SSH در مسیر `/var/log/auth.log` و ایجاد تنظیمات دریافت لاگ در صورت نیاز.
7. فعال‌سازی و اجرای سرویس‌های CrowdSec و Firewall Bouncer.
8. دانلود و بررسی صحت فایل‌های `manager.sh` و `security.sh`.
9. نصب هر دو فایل برنامه در مسیر `/usr/local/lib/crowdsec-manager/`.
10. ایجاد فرمان اجرایی `csm` در مسیر `/usr/local/bin/`.

پس از پایان نصب، دستور `csm` در دسترس خواهد بود.

## اجرای برنامه

برای اجرای ابزار، دستور زیر را وارد کنید:

```bash
sudo csm
```

اجرای برنامه به دسترسی Root نیاز دارد؛ زیرا برخی عملیات مدیریتی مستقیماً روی سرویس‌ها و تنظیمات امنیتی سرور تأثیر می‌گذارند.

## منوی اصلی

پس از اجرای دستور `csm`، منوی زیر در اختیار شما قرار می‌گیرد:

| گزینه | عملکرد |
|---|---|
| 1 | مشاهده وضعیت سرویس‌ها |
| 2 | مشاهده IPهای مسدودشده |
| 3 | مشاهده هشدارهای امنیتی |
| 4 | مسدودسازی یک IP |
| 5 | رفع مسدودی یک IP |
| 6 | مشاهده وضعیت Bouncer |
| 7 | بررسی وضعیت محافظت SSH |
| 8 | به‌روزرسانی CrowdSec Hub |
| 9 | راه‌اندازی مجدد CrowdSec |
| 10 | راه‌اندازی مجدد Firewall Bouncer |
| 11 | مشاهده لاگ‌های CrowdSec |
| 0 | خروج از برنامه |

## مدیریت IPها

### مسدود کردن IP

برای مسدود کردن یک آدرس IP، گزینه زیر را انتخاب کنید:

```text
4) Ban an IP
```

سپس آدرس IP و مدت زمان مسدودسازی را وارد کنید.

نمونه زمان‌های قابل استفاده:

```text
30s
30m
4h
24h
```

واحدهای زمانی پشتیبانی‌شده:

- `s` — ثانیه
- `m` — دقیقه
- `h` — ساعت

برنامه قبل از اجرای عملیات، معتبر بودن آدرس IPv4 یا IPv6 و قالب مدت زمان را بررسی می‌کند.

در پایان نیز برای جلوگیری از مسدودسازی اشتباهی، تأیید نهایی از کاربر گرفته می‌شود.

**هشدار مهم:** هرگز IP مربوط به اتصال مدیریتی خود به سرور را مسدود نکنید. این کار ممکن است اتصال SSH شما را قطع کند و دسترسی از راه دور به سرور را از بین ببرد.

### رفع مسدودی IP

برای حذف مسدودی یک آدرس IP، گزینه زیر را انتخاب کنید:

```text
5) Unban an IP
```

آدرس IP موردنظر را وارد کرده و عملیات را تأیید کنید.

برنامه درخواست حذف تصمیم‌های فعال مربوط به آن IP را به CrowdSec ارسال می‌کند.

## محافظت از SSH

CrowdSec Manager مجموعه تشخیص حملات SSH را نصب می‌کند:

```bash
crowdsecurity/sshd
```

همچنین وجود فایل لاگ زیر بررسی می‌شود:

```text
/var/log/auth.log
```

اگر این فایل وجود داشته باشد و تنظیمات دریافت لاگ SSH از قبل تعریف نشده باشد، فایل زیر ایجاد می‌شود:

```text
/etc/crowdsec/acquis.d/sshd.yaml
```

محتوای این فایل به شکل زیر است:

```yaml
filenames:
  - /var/log/auth.log
labels:
  type: syslog
```

### بررسی دریافت لاگ‌های SSH

برای بررسی وضعیت دریافت لاگ‌ها می‌توانید دستور زیر را اجرا کنید:

```bash
sudo cscli metrics show acquisition
```

همچنین می‌توانید از منوی برنامه گزینه زیر را انتخاب کنید:

```text
7) SSH Protection Status
```

**نکته مهم:** برای فعال بودن واقعی تشخیص حملات SSH، نصب مجموعه تشخیص به‌تنهایی کافی نیست. لاگ‌های SSH نیز باید به‌درستی در اختیار CrowdSec قرار بگیرند و پردازش شوند.

اگر فایل `/var/log/auth.log` وجود نداشته باشد، ممکن است لازم باشد تنظیمات دریافت لاگ به‌صورت دستی انجام شود.

همچنین آمار Acquisition نمایش‌داده‌شده شامل تمام منابع لاگ تنظیم‌شده در CrowdSec است و مختص SSH نیست.

## Firewall Bouncer

CrowdSec Firewall Bouncer ارتباط بین تصمیم‌های امنیتی CrowdSec و فایروال سرور را برقرار می‌کند.

به این ترتیب، زمانی که CrowdSec تصمیم به مسدود کردن یک آدرس IP می‌گیرد، Bouncer مسئول اعمال این تصمیم از طریق فایروال است.

برای بررسی وضعیت آن، گزینه زیر را انتخاب کنید:

```text
6) Bouncer Status
```

برای راه‌اندازی مجدد سرویس نیز از گزینه زیر استفاده کنید:

```text
10) Restart Firewall Bouncer
```

در نسخه فعلی، اسکریپت نصب بسته IPTables Bouncer را نصب می‌کند.

**هشدار:** نصب و عملکرد Firewall Bouncer می‌تواند قوانین فایروال سرور را تغییر دهد. قبل از انجام تغییرات فایروالی روی سرور راه دور، از داشتن یک روش جایگزین برای دسترسی به سرور مطمئن شوید.

## دستورات کاربردی

مشاهده وضعیت CrowdSec:

```bash
sudo systemctl status crowdsec
```

مشاهده وضعیت Firewall Bouncer:

```bash
sudo systemctl status crowdsec-firewall-bouncer
```

مشاهده IPهای مسدودشده:

```bash
sudo cscli decisions list
```

مشاهده هشدارهای امنیتی:

```bash
sudo cscli alerts list
```

مشاهده Bouncerهای ثبت‌شده:

```bash
sudo cscli bouncers list
```

بررسی آمار دریافت لاگ‌ها:

```bash
sudo cscli metrics show acquisition
```

مشاهده ۵۰ لاگ آخر CrowdSec:

```bash
sudo journalctl -u crowdsec -n 50 --no-pager
```

## حذف برنامه

برای حذف CrowdSec Manager، دستور زیر را اجرا کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/uninstall.sh | sudo bash
```

اسکریپت حذف پیش از انجام عملیات، تأیید شما را دریافت می‌کند.

**نکته بسیار مهم:** این اسکریپت فقط فایل‌های مربوط به CrowdSec Manager را حذف می‌کند:

```text
/usr/local/bin/csm
/usr/local/lib/crowdsec-manager/
```

موارد زیر حذف یا دست‌کاری نمی‌شوند:

- CrowdSec
- CrowdSec Firewall Bouncer
- فایل‌های پیکربندی CrowdSec
- تصمیم‌ها و هشدارهای امنیتی
- قوانین فایروال

بنابراین پس از حذف CrowdSec Manager، خود CrowdSec و Firewall Bouncer همچنان روی سرور باقی می‌مانند.

## ساختار فایل‌های پروژه

```text
crowdsec-manager/
├── install.sh
├── manager.sh
├── security.sh
├── uninstall.sh
├── README.md
├── TODO.md
└── LICENSE
```

| فایل | توضیحات |
|---|---|
| `install.sh` | نصب CrowdSec، Firewall Bouncer و CrowdSec Manager |
| `manager.sh` | برنامه اصلی و منوی مدیریتی |
| `security.sh` | توابع گزارش‌های امنیتی و مدیریت IPها |
| `uninstall.sh` | حذف خود CrowdSec Manager |
| `README.md` | مستندات پروژه |
| `TODO.md` | فهرست وظایف پروژه |
| `LICENSE` | مجوز MIT |

## نکات امنیتی

- قبل از مسدود کردن هر IP، آدرس را با دقت بررسی کنید.
- IP مربوط به اتصال مدیریتی خود را مسدود نکنید.
- از صحت تنظیمات دریافت لاگ SSH اطمینان حاصل کنید.
- فعال بودن سرویس CrowdSec و Firewall Bouncer را بررسی کنید.
- اجزای CrowdSec و Hub را به‌روز نگه دارید.
- تغییرات مربوط به فایروال را با احتیاط انجام دهید؛ به‌خصوص روی سرورهای راه دور.

## مجوز

این پروژه تحت مجوز MIT منتشر شده است. برای مشاهده جزئیات، فایل `LICENSE` را مطالعه کنید.

## سلب مسئولیت

CrowdSec Manager یک پروژه مستقل و جامعه‌محور است و محصول رسمی CrowdSec محسوب نمی‌شود.

این ابزار صرفاً رابطی برای ساده‌تر کردن برخی عملیات مدیریتی CrowdSec است و جایگزین اصول امنیت سرور، تنظیم صحیح فایروال، مانیتورینگ و نگهداری مستمر سیستم نیست.
