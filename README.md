# CrowdSec Manager

**A lightweight command-line management tool for CrowdSec.**

CrowdSec Manager (`csm`) is a Bash-based interactive management tool designed to simplify common CrowdSec administration tasks on Ubuntu servers.

It provides security reports, IP and protection management, system monitoring, CrowdSec maintenance, and application information through a structured command-line interface.

[English Documentation](#english) | [مستندات فارسی](#persian)

---

<a name="english"></a>
# English Documentation

## Overview

CrowdSec Manager provides a centralized command-line interface for managing and monitoring selected CrowdSec operations.

The application is organized into five main sections:

1. Security Reports
2. IP & Protection Management
3. System Monitoring
4. CrowdSec Maintenance
5. Settings & Information

It uses the official CrowdSec CLI (`cscli`) and system utilities to perform its operations.

## Features

### 1. Security Reports

Provides access to security reports and alert analysis.

- **Security Overview:** View a summary of security activity.
- **Attacker IP List:** Review IP addresses identified in security events, including their associated information and ban status.
- **Detailed Alert Inspection:** Inspect individual CrowdSec security alerts in detail.

### 2. IP & Protection Management

Provides tools for managing IP decisions and checking protection status.

- **List Banned IPs:** Display active CrowdSec decisions.
- **View Security Alerts:** Display CrowdSec security alerts.
- **Ban an IP:** Manually block an IPv4 or IPv6 address for a specified duration.
- **Unban an IP:** Remove active decisions associated with an IP address.
- **Bouncer Status:** Check the Firewall Bouncer service and registered bouncers.

### 3. System Monitoring

Provides information about the current state of CrowdSec services and SSH protection.

- **Service Status:** Check CrowdSec and Firewall Bouncer service status.
- **SSH Protection Status:** Check the SSH detection collection, acquisition configuration, and acquisition metrics.
- **View CrowdSec Logs:** Display the latest 50 CrowdSec service log entries.

### 4. CrowdSec Maintenance

Provides selected maintenance operations.

- **Update CrowdSec Hub Index:** Update the CrowdSec Hub index.
- **Restart CrowdSec:** Restart the CrowdSec service and verify its active status.
- **Restart Firewall Bouncer:** Restart the Firewall Bouncer service and verify its active status.

### 5. Settings & Information

Displays application and dependency information.

- Application version
- GitHub repository
- Loaded Security Reports module status
- Required dependency availability
- Optional dependency availability

## Requirements

- Ubuntu 22.04 LTS or Ubuntu 24.04 LTS
- Root privileges
- Internet connection during installation

### Required Dependencies

- `cscli`
- `systemctl`
- `python3`

### Optional Dependencies

- `grep`
- `journalctl`

The installer installs the required packages and CrowdSec components.

## Installation

Run the following command on your Ubuntu server:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/install.sh | sudo bash
```

The installer performs the following operations:

1. Checks root privileges and supported Ubuntu versions.
2. Updates package indexes and installs required packages.
3. Adds the official CrowdSec repository.
4. Installs CrowdSec and the IPTables Firewall Bouncer.
5. Updates the CrowdSec Hub and installs the `crowdsecurity/sshd` collection.
6. Checks SSH log acquisition configuration and creates an acquisition file when necessary.
7. Enables and starts CrowdSec and Firewall Bouncer services.
8. Downloads and validates `manager.sh` and `security.sh`.
9. Installs the application files in:

```text
/usr/local/lib/crowdsec-manager/
```

10. Creates the `csm` command launcher in:

```text
/usr/local/bin/csm
```

After successful installation, CrowdSec Manager is available through the `csm` command.

## Launching CrowdSec Manager

Run:

```bash
sudo csm
```

Root privileges are required.

## Main Menu

The main menu contains five management sections:

```text
==========================================
             CROWDSEC MANAGER
==========================================

 Version: 1.0.0-beta.1

 1) Security Reports
 2) IP & Protection Management
 3) System Monitoring
 4) CrowdSec Maintenance
 5) Settings & Information

 0) Exit
```

### Security Reports Menu

```text
==========================================
             SECURITY REPORTS
==========================================

 1) Security Overview
 2) Attacker IP List
 3) Detailed Alert Inspection

 0) Back to Main Menu
```

### IP & Protection Management Menu

```text
==========================================
          IP & PROTECTION MANAGEMENT
==========================================

 1) List Banned IPs
 2) View Security Alerts
 3) Ban an IP
 4) Unban an IP
 5) Bouncer Status

 0) Back to Main Menu
```

### System Monitoring Menu

```text
==========================================
             SYSTEM MONITORING
==========================================

 1) Service Status
 2) SSH Protection Status
 3) View CrowdSec Logs

 0) Back to Main Menu
```

### CrowdSec Maintenance Menu

```text
==========================================
             CROWDSEC MAINTENANCE
==========================================

 1) Update CrowdSec Hub Index
 2) Restart CrowdSec
 3) Restart Firewall Bouncer

 0) Back to Main Menu
```

### Settings & Information

This section displays:

- Current application version
- GitHub repository
- Security Reports module availability
- Required dependencies
- Optional dependencies

It also provides an option to return to the main menu.

## Managing IP Addresses

### Ban an IP

Navigate to:

`IP & Protection Management` → `Ban an IP`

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

The application validates IPv4 and IPv6 addresses and checks the duration format before requesting confirmation.

After confirmation, the application executes the corresponding CrowdSec decision command.

**Important:** Make sure you do not block your own server management IP. Blocking it may interrupt your SSH connection.

### Unban an IP

Navigate to:

`IP & Protection Management` → `Unban an IP`

Enter the IP address and confirm the operation.

CrowdSec Manager requests the removal of active decisions associated with that IP address.

## SSH Protection

CrowdSec Manager checks the installation of the following collection:

```text
crowdsecurity/sshd
```

The installer checks whether `/var/log/auth.log` exists.

If it exists and no existing SSH acquisition configuration is detected, the installer creates:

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

### Checking SSH Protection

Navigate to:

`System Monitoring` → `SSH Protection Status`

This section checks:

- Whether the `crowdsecurity/sshd` collection is installed.
- Whether an SSH acquisition configuration is found.
- CrowdSec acquisition metrics.

You can also run:

```bash
sudo cscli metrics show acquisition
```

**Note:** Acquisition metrics include all configured log sources, not only SSH.

If `/var/log/auth.log` is unavailable, manual acquisition configuration may be required.

## Firewall Bouncer

CrowdSec Firewall Bouncer applies CrowdSec decisions through the server firewall.

CrowdSec Manager provides the following Bouncer operations:

- Check Firewall Bouncer service status.
- Display registered Bouncers.
- Restart the Firewall Bouncer service.

You can access these options through:

`IP & Protection Management` → `Bouncer Status`

and:

`CrowdSec Maintenance` → `Restart Firewall Bouncer`

**Warning:** Firewall-related operations may affect remote server connectivity. Use caution when managing firewall services over SSH.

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

List registered Bouncers:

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

Check Local API connectivity:

```bash
sudo cscli lapi status
```

## Uninstallation

To remove CrowdSec Manager, run:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/uninstall.sh | sudo bash
```

The uninstaller asks for confirmation before removing the application.

It removes only the CrowdSec Manager files:

```text
/usr/local/bin/csm
/usr/local/lib/crowdsec-manager/
```

The following components are not removed or modified:

- CrowdSec
- CrowdSec Firewall Bouncer
- CrowdSec configuration files
- CrowdSec decisions and alerts
- Firewall rules

CrowdSec and Firewall Bouncer remain installed.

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
| `security.sh` | Security reports and alert inspection functions |
| `uninstall.sh` | Removes CrowdSec Manager only |
| `README.md` | Project documentation |
| `TODO.md` | Project task list |
| `LICENSE` | MIT License |

## Security Notes

- Always review IP addresses before banning them.
- Avoid blocking your own management IP.
- Make sure SSH log acquisition is configured correctly.
- Verify that CrowdSec and Firewall Bouncer services are running.
- Keep CrowdSec and its Hub components updated.
- Use caution when restarting firewall-related services on remote servers.

## License

This project is distributed under the MIT License. See the `LICENSE` file for details.

## Disclaimer

CrowdSec Manager is an independent community project and is not an official CrowdSec product.

It provides a simplified interface for selected CrowdSec operations. It does not replace proper server security practices, firewall configuration, monitoring, or regular maintenance.

---

<a name="persian"></a>
# مستندات فارسی

## معرفی پروژه

**CrowdSec Manager** یک ابزار مدیریتی مبتنی بر Bash است که با هدف ساده‌تر کردن مدیریت و نظارت بر CrowdSec در سرورهای Ubuntu توسعه داده شده است.

این ابزار با ارائه یک محیط تعاملی در خط فرمان، امکان مشاهده گزارش‌های امنیتی، مدیریت IPها، بررسی وضعیت سرویس‌ها، نگهداری CrowdSec و مشاهده اطلاعات برنامه را فراهم می‌کند.

ساختار برنامه شامل پنج بخش اصلی است:

1. گزارش‌های امنیتی
2. مدیریت IP و محافظت
3. نظارت بر سیستم
4. نگهداری CrowdSec
5. تنظیمات و اطلاعات

## قابلیت‌ها

### ۱. گزارش‌های امنیتی (Security Reports)

این بخش برای بررسی گزارش‌ها و فعالیت‌های امنیتی CrowdSec طراحی شده است.

- **Security Overview:** مشاهده نمای کلی و خلاصه فعالیت‌های امنیتی.
- **Attacker IP List:** مشاهده فهرست IPهای شناسایی‌شده در رویدادهای امنیتی، همراه با اطلاعات مرتبط و وضعیت مسدودی.
- **Detailed Alert Inspection:** بررسی جزئیات هشدارهای امنیتی CrowdSec.

### ۲. مدیریت IP و محافظت (IP & Protection Management)

این بخش ابزارهای مدیریت تصمیم‌های مسدودسازی و بررسی وضعیت محافظت را در اختیار کاربر قرار می‌دهد.

- **List Banned IPs:** مشاهده تصمیم‌های فعال CrowdSec.
- **View Security Alerts:** مشاهده هشدارهای امنیتی.
- **Ban an IP:** مسدودسازی دستی آدرس IPv4 یا IPv6 برای مدت مشخص.
- **Unban an IP:** حذف تصمیم‌های فعال مربوط به یک آدرس IP.
- **Bouncer Status:** بررسی وضعیت سرویس Firewall Bouncer و Bouncerهای ثبت‌شده.

### ۳. نظارت بر سیستم (System Monitoring)

این بخش برای بررسی وضعیت سرویس‌ها و محافظت SSH استفاده می‌شود.

- **Service Status:** مشاهده وضعیت CrowdSec و Firewall Bouncer.
- **SSH Protection Status:** بررسی مجموعه تشخیص SSH، تنظیمات دریافت لاگ و آمار Acquisition.
- **View CrowdSec Logs:** نمایش ۵۰ لاگ آخر سرویس CrowdSec.

### ۴. نگهداری CrowdSec (CrowdSec Maintenance)

این بخش شامل عملیات نگهداری انتخاب‌شده برای CrowdSec است.

- **Update CrowdSec Hub Index:** به‌روزرسانی فهرست CrowdSec Hub.
- **Restart CrowdSec:** راه‌اندازی مجدد سرویس CrowdSec و بررسی فعال بودن آن.
- **Restart Firewall Bouncer:** راه‌اندازی مجدد Firewall Bouncer و بررسی وضعیت سرویس.

### ۵. تنظیمات و اطلاعات (Settings & Information)

در این بخش اطلاعات برنامه و وابستگی‌های آن نمایش داده می‌شود:

- نسخه فعلی برنامه
- آدرس مخزن GitHub
- وضعیت بارگذاری ماژول Security Reports
- وضعیت وابستگی‌های ضروری
- وضعیت وابستگی‌های اختیاری

## پیش‌نیازها

- Ubuntu 22.04 LTS یا Ubuntu 24.04 LTS
- دسترسی Root
- اتصال اینترنت هنگام نصب

### وابستگی‌های ضروری

- `cscli`
- `systemctl`
- `python3`

### وابستگی‌های اختیاری

- `grep`
- `journalctl`

اسکریپت نصب، بسته‌های موردنیاز و اجزای CrowdSec را نصب می‌کند.

## نصب

برای نصب برنامه، دستور زیر را در ترمینال سرور Ubuntu اجرا کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/install.sh | sudo bash
```

اسکریپت نصب مراحل زیر را انجام می‌دهد:

۱. بررسی دسترسی Root و نسخه پشتیبانی‌شده Ubuntu.

۲. به‌روزرسانی فهرست بسته‌ها و نصب وابستگی‌های موردنیاز.

۳. اضافه کردن مخزن رسمی CrowdSec.

۴. نصب CrowdSec و Firewall Bouncer مخصوص IPTables.

۵. به‌روزرسانی CrowdSec Hub و نصب مجموعه تشخیص SSH با نام `crowdsecurity/sshd`.

۶. بررسی تنظیمات دریافت لاگ SSH و ایجاد فایل Acquisition در صورت نیاز.

۷. فعال‌سازی و اجرای سرویس‌های CrowdSec و Firewall Bouncer.

۸. دانلود و بررسی صحت فایل‌های `manager.sh` و `security.sh`.

۹. نصب فایل‌های برنامه در مسیر زیر:

```text
/usr/local/lib/crowdsec-manager/
```

۱۰. ایجاد فرمان اجرایی `csm` در مسیر زیر:

```text
/usr/local/bin/csm
```

پس از نصب موفق، برنامه از طریق دستور `csm` قابل اجرا خواهد بود.

## اجرای برنامه

برای اجرای CrowdSec Manager دستور زیر را وارد کنید:

```bash
sudo csm
```

اجرای برنامه به دسترسی Root نیاز دارد.

## منوی اصلی (Main Menu)

منوی اصلی برنامه شامل پنج بخش مدیریتی است:

```text
==========================================
             CROWDSEC MANAGER
==========================================

 Version: 1.0.0-beta.1

 1) Security Reports
 2) IP & Protection Management
 3) System Monitoring
 4) CrowdSec Maintenance
 5) Settings & Information

 0) Exit
```

### منوی گزارش‌های امنیتی (Security Reports)

```text
==========================================
             SECURITY REPORTS
==========================================

 1) Security Overview
 2) Attacker IP List
 3) Detailed Alert Inspection

 0) Back to Main Menu
```

این بخش برای مشاهده نمای کلی وضعیت امنیتی، بررسی IPهای مهاجم و مشاهده جزئیات هشدارهای CrowdSec استفاده می‌شود.

### منوی مدیریت IP و محافظت (IP & Protection Management)

```text
==========================================
          IP & PROTECTION MANAGEMENT
==========================================

 1) List Banned IPs
 2) View Security Alerts
 3) Ban an IP
 4) Unban an IP
 5) Bouncer Status

 0) Back to Main Menu
```

در این بخش می‌توانید تصمیم‌های فعال، هشدارهای امنیتی و وضعیت Bouncer را بررسی کنید و در صورت نیاز IPها را به‌صورت دستی مسدود یا از حالت مسدودی خارج کنید.

### منوی نظارت بر سیستم (System Monitoring)

```text
==========================================
             SYSTEM MONITORING
==========================================

 1) Service Status
 2) SSH Protection Status
 3) View CrowdSec Logs

 0) Back to Main Menu
```

این بخش برای بررسی وضعیت سرویس‌ها، محافظت SSH و مشاهده لاگ‌های CrowdSec در نظر گرفته شده است.

### منوی نگهداری CrowdSec (CrowdSec Maintenance)

```text
==========================================
             CROWDSEC MAINTENANCE
==========================================

 1) Update CrowdSec Hub Index
 2) Restart CrowdSec
 3) Restart Firewall Bouncer

 0) Back to Main Menu
```

از این بخش برای به‌روزرسانی فهرست Hub و راه‌اندازی مجدد سرویس‌های CrowdSec و Firewall Bouncer استفاده می‌شود.

### تنظیمات و اطلاعات (Settings & Information)

این بخش اطلاعات زیر را نمایش می‌دهد:

- نسخه برنامه
- آدرس مخزن GitHub
- وضعیت ماژول Security Reports
- وضعیت وابستگی‌های ضروری
- وضعیت وابستگی‌های اختیاری

## مدیریت IPها

### مسدود کردن IP (Ban an IP)

برای مسدود کردن یک آدرس IP، وارد مسیر زیر شوید:

`IP & Protection Management` ← `Ban an IP`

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

برنامه پیش از اجرای عملیات، معتبر بودن آدرس IPv4 یا IPv6 و قالب مدت زمان را بررسی می‌کند.

پس از نمایش اطلاعات، تأیید نهایی کاربر دریافت می‌شود و سپس درخواست مسدودسازی به CrowdSec ارسال خواهد شد.

**هشدار مهم:** از مسدود کردن IP مربوط به اتصال مدیریتی خود به سرور خودداری کنید؛ زیرا ممکن است اتصال SSH شما قطع شود.

### رفع مسدودی IP (Unban an IP)

برای رفع مسدودی یک IP وارد مسیر زیر شوید:

`IP & Protection Management` ← `Unban an IP`

آدرس IP موردنظر را وارد کرده و عملیات را تأیید کنید.

برنامه درخواست حذف تصمیم‌های فعال مربوط به آن IP را به CrowdSec ارسال می‌کند.

## محافظت از SSH

CrowdSec Manager نصب مجموعه تشخیص SSH زیر را بررسی می‌کند:

```text
crowdsecurity/sshd
```

اسکریپت نصب همچنین وجود فایل لاگ زیر را بررسی می‌کند:

```text
/var/log/auth.log
```

اگر فایل وجود داشته باشد و تنظیمات دریافت لاگ SSH از قبل تعریف نشده باشد، فایل زیر ایجاد می‌شود:

```text
/etc/crowdsec/acquis.d/sshd.yaml
```

نمونه محتوای فایل:

```yaml
filenames:
  - /var/log/auth.log
labels:
  type: syslog
```

### بررسی وضعیت محافظت SSH

از منوی اصلی وارد مسیر زیر شوید:

`System Monitoring` ← `SSH Protection Status`

در این بخش موارد زیر بررسی می‌شوند:

- نصب بودن مجموعه `crowdsecurity/sshd`
- وجود تنظیمات دریافت لاگ SSH
- آمار دریافت و پردازش لاگ‌ها در CrowdSec

همچنین می‌توانید دستور زیر را اجرا کنید:

```bash
sudo cscli metrics show acquisition
```

**نکته:** آمار Acquisition شامل تمام منابع لاگ تنظیم‌شده در CrowdSec است و فقط به SSH محدود نمی‌شود.

اگر فایل `/var/log/auth.log` وجود نداشته باشد، ممکن است تنظیمات دریافت لاگ نیازمند پیکربندی دستی باشد.

## Firewall Bouncer

CrowdSec Firewall Bouncer وظیفه اعمال تصمیم‌های CrowdSec از طریق فایروال سرور را بر عهده دارد.

CrowdSec Manager امکانات زیر را برای بررسی و مدیریت Bouncer فراهم می‌کند:

- بررسی وضعیت سرویس Firewall Bouncer
- مشاهده Bouncerهای ثبت‌شده
- راه‌اندازی مجدد سرویس Firewall Bouncer

برای مشاهده وضعیت آن وارد مسیر زیر شوید:

`IP & Protection Management` ← `Bouncer Status`

برای راه‌اندازی مجدد سرویس نیز از مسیر زیر استفاده کنید:

`CrowdSec Maintenance` ← `Restart Firewall Bouncer`

در نسخه فعلی، اسکریپت نصب بسته IPTables Bouncer را نصب می‌کند.

**هشدار:** عملیات مرتبط با Firewall ممکن است بر اتصال شما به سرور تأثیر بگذارد. هنگام مدیریت سرویس‌های فایروال از طریق SSH احتیاط کنید.

## دستورات کاربردی

مشاهده وضعیت CrowdSec:

```bash
sudo systemctl status crowdsec
```

مشاهده وضعیت Firewall Bouncer:

```bash
sudo systemctl status crowdsec-firewall-bouncer
```

مشاهده تصمیم‌های فعال:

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

بررسی اتصال Local API:

```bash
sudo cscli lapi status
```

## حذف برنامه

برای حذف CrowdSec Manager دستور زیر را اجرا کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/alphaclubdev/crowdsec-manager/main/uninstall.sh | sudo bash
```

اسکریپت حذف پیش از انجام عملیات، تأیید شما را دریافت می‌کند.

این اسکریپت فقط فایل‌های مربوط به CrowdSec Manager را حذف می‌کند:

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
| `security.sh` | توابع گزارش‌های امنیتی و بررسی جزئیات هشدارها |
| `uninstall.sh` | حذف خود CrowdSec Manager |
| `README.md` | مستندات پروژه |
| `TODO.md` | فهرست وظایف پروژه |
| `LICENSE` | مجوز MIT |

## نکات امنیتی

- پیش از مسدود کردن هر IP، آدرس را با دقت بررسی کنید.
- IP مربوط به اتصال مدیریتی خود را مسدود نکنید.
- از صحت تنظیمات دریافت لاگ SSH اطمینان حاصل کنید.
- فعال بودن سرویس CrowdSec و Firewall Bouncer را بررسی کنید.
- CrowdSec و اجزای Hub را به‌روز نگه دارید.
- هنگام راه‌اندازی مجدد سرویس‌های مرتبط با فایروال روی سرورهای راه دور احتیاط کنید.

## مجوز

این پروژه تحت مجوز MIT منتشر شده است. برای مشاهده جزئیات، فایل `LICENSE` را مطالعه کنید.

## سلب مسئولیت

CrowdSec Manager یک پروژه مستقل و جامعه‌محور است و محصول رسمی CrowdSec محسوب نمی‌شود.

این ابزار رابطی ساده برای انجام برخی عملیات منتخب CrowdSec فراهم می‌کند و جایگزین اصول امنیت سرور، تنظیم صحیح فایروال، نظارت مستمر و نگهداری سیستم نیست.
