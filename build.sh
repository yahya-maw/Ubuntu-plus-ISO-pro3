#!/bin/bash
set -e # التوقف عند أي خطأ لضمان الجودة

echo "=== البدء في تعديل قلب النظام ==="

# ربط المسارات الحيوية
sudo mount --bind /dev edit/dev
sudo mount --bind /run edit/run
sudo mount -t proc /proc edit/proc
sudo mount -t sysfs /sys edit/sys
sudo cp /etc/resolv.conf edit/etc/

# الدخول للنظام الداخلي
sudo chroot edit /bin/bash << 'EOF'
set -e
export DEBIAN_FRONTEND=noninteractive

# 1. تحديث المستودعات وإضافة المفاتيح الرسمية
apt-get update
apt-get install -y software-properties-common curl wget gnupg

# إضافة مستودع Waydroid و Wine و MX Tools
curl -s https://repo.waydro.id | bash
add-apt-repository ppa:mx-linux/mx-tools -y
dpkg --add-architecture i386
mkdir -pm755 /etc/apt/keyrings
wget -O - https://dl.winehq.org/wine-builds/winehq.key | gpg --dearmor | tee /etc/apt/keyrings/winehq-archive.key > /dev/null
echo "deb [signed-by=/etc/apt/keyrings/winehq-archive.key] https://dl.winehq.org/wine-builds/ubuntu/ noble main" | tee /etc/apt/sources.list.d/winehq.list

apt-get update

# 2. التثبيت الكامل (بدون اختصارات)
# تشمل Intel Drivers و XFCE و Waydroid و Wine و MX Tools
apt-get install -y xubuntu-desktop yaru-theme-gtk waydroid winehq-staging \
                   mx-apps mx-tools synaptic zram-config htop \
                   xserver-xorg-video-intel mesa-utils libegl1-mesa

# 3. إعدادات السرعة (ZRAM) للـ HP G62
echo "ALGO=lz4" >> /etc/default/zramswap
echo "PERCENT=60" >> /etc/default/zramswap
echo "vm.swappiness=150" >> /etc/sysctl.conf

# 4. تثبيت المشغل التلقائي لملفات APK و EXE
mkdir -p /usr/share/applications/
cat << 'APP' > /usr/share/applications/custom-handler.desktop
[Desktop Entry]
Type=Application
Name=Installer Pro
Exec=bash -c "if [[ %f == *.apk ]]; then waydroid app install %f; else wine %f; fi"
Icon=system-run
MimeType=application/vnd.android.package-archive;application/x-ms-dos-executable;
APP

# ربط الصيغ أوتوماتيكياً
echo "application/vnd.android.package-archive=custom-handler.desktop" >> /usr/share/applications/defaults.list
echo "application/x-ms-dos-executable=custom-handler.desktop" >> /usr/share/applications/defaults.list

# 5. ضمان بقاء ملفات التحميل
mkdir -p /etc/skel/Downloads
touch /etc/skel/Downloads/.keep

apt-get autoremove -y
apt-get clean
exit
EOF

# فك الارتباط
sudo umount -l edit/dev
sudo umount -l edit/run
sudo umount -l edit/proc
sudo umount -l edit/sys
sudo rm edit/etc/resolv.conf

echo "✅ تم بناء النظام بنجاح 100%"
