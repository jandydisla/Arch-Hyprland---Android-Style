#!/bin/bash
# --------------------------------------------------
# Script de instalación de Arch Linux + Hyprland
# Estilo Android
# Bro, úsalo bajo tu propia responsabilidad.
# --------------------------------------------------

# ---- 1. Configuración básica ----
timedatectl set-ntp true
loadkeys la-latin1
echo "Arch Linux + Hyprland estilo Android"
read -p "Continuar con /dev/sda (TODOS LOS DATOS SE BORRARÁN)? [y/N]: " confirm
if [[ "$confirm" != "y" ]]; then
    echo "Cancelado"; exit
fi

# ---- 2. Particionado ----
sgdisk -Z /dev/sda
sgdisk -n 1:0:+512M -t 1:ef00 /dev/sda      # EFI
sgdisk -n 2:0:0 -t 2:8300 /dev/sda         # Root

mkfs.fat -F32 /dev/sda1
mkfs.ext4 /dev/sda2

mount /dev/sda2 /mnt
mkdir /mnt/boot
mount /dev/sda1 /mnt/boot

# ---- 3. Instalación base ----
pacstrap /mnt base linux linux-firmware vim sudo git networkmanager

# ---- 4. Fstab ----
genfstab -U /mnt >> /mnt/etc/fstab

# ---- 5. Chroot básico ----
arch-chroot /mnt /bin/bash <<'EOF'
ln -sf /usr/share/zoneinfo/America/Santo_Domingo /etc/localtime
hwclock --systohc
echo "es_DO.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=es_DO.UTF-8" > /etc/locale.conf
echo "archhypr" > /etc/hostname
echo "127.0.0.1   localhost" >> /etc/hosts
echo "::1         localhost" >> /etc/hosts
echo "127.0.1.1   archhypr.localdomain archhypr" >> /etc/hosts

# ---- 6. Usuario y contraseña ----
echo root:root | chpasswd
useradd -m -G wheel -s /bin/bash jandy
echo jandy:jandy | chpasswd
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# ---- 7. Bootloader (systemd-boot) ----
bootctl install
cat <<EOL > /boot/loader/loader.conf
default arch
timeout 3
editor 0
EOL

cat <<EOL > /boot/loader/entries/arch.conf
title   Arch Linux
linux   /vmlinuz-linux
initrd  /initramfs-linux.img
options root=PARTUUID=$(blkid -s PARTUUID -o value /dev/sda2) rw
EOL

# ---- 8. Red y servicios ----
systemctl enable NetworkManager

# ---- 9. Instalación Hyprland y entorno Android ----
pacman -Syu --noconfirm xorg sddm hyprland waybar swaybg alacritty kitty \
noto-fonts ttf-jetbrains-mono ttf-roboto firefox pamixer pulseaudio \
pavucontrol network-manager-applet htop neofetch git

systemctl enable sddm

# ---- 10. Dotfile estilo Android ----
mkdir -p /home/jandy/.config/hypr
cat <<'CONFIG' > /home/jandy/.config/hypr/hyprland.conf
# Hyprland estilo Android
monitor=*,1920x1080@60Hz,1
decoration=round_corners,20
blur=5
border_size=2
inactive_opacity=0.8
active_opacity=1
animation=0.15
# Barra estilo Android
exec=waybar
CONFIG

chown -R jandy:jandy /home/jandy/.config

EOF

echo "Instalación completada. Reinicia y disfruta tu Arch + Hyprland Android!"
