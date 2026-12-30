#!/usr/bin/env bash
# remove-plasma.sh (root): qt6ct instead of KDE Plasma. Run again after end-4's installer brought Plasma back.
# What Plasma pulled in but this machine needs (network, keyring, Thunderbolt, Flatpak, fonts) is kept.
set -euo pipefail
[ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] || { echo "run with sudo"; exit 1; }
home=$(getent passwd "$SUDO_USER" | cut -d: -f6)

keep=(networkmanager gnome-keyring flatpak bolt dmidecode socat
      xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-hyprland
      adw-gtk-theme-git eza fontconfig kitty matugen starship otf-space-grotesk ttf-jetbrains-mono-nerd
      ttf-material-symbols-variable-git ttf-readex-pro ttf-rubik-vf ttf-twemoji)
drop=(plasma-meta plasma-browser-integration illogical-impulse-kde illogical-impulse-portal illogical-impulse-fonts-themes
      kdialog syntax-highlighting linux-3-finger-drag-git linux-3-finger-drag-git-debug)

pacman -S --needed --noconfirm qt6ct
# Quickshell built without the kdialog and syntax-highlighting dependencies (sdata/dist-arch/illogical-impulse-quickshell-git)
for pkg in "$home"/.cache/remove-plasma/illogical-impulse-quickshell-git-*.pkg.tar.zst; do
  [ -f "$pkg" ] && pacman -U --needed --noconfirm "$pkg"
done
pacman -D --asexplicit "${keep[@]}" >/dev/null
mapfile -t drop < <(pacman -Qq "${drop[@]}" 2>/dev/null)
before=$(pacman -Qq)
[ ${#drop[@]} -eq 0 ] || pacman -Rs --noconfirm "${drop[@]}"
comm -23 <(sort <<<"$before") <(pacman -Qq | sort) > "$home/.cache/remove-plasma/removed.txt"
for p in "${keep[@]}"; do pacman -Qq "$p" >/dev/null || echo "MISSING: $p"; done
rm -f /etc/greetd/sessions/plasma.desktop /etc/pam.d/kde-fingerprint
echo "Removed $(wc -l < "$home/.cache/remove-plasma/removed.txt") packages (list: ~/.cache/remove-plasma/removed.txt)"

# the running desktop: new Qt settings, portals without KDE, restarted shell
uid=$(id -u "$SUDO_USER")
as() { runuser -u "$SUDO_USER" -- env HOME="$home" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" "$@"; }
as systemctl --user daemon-reload || true
as systemctl --user stop plasma-xdg-desktop-portal-kde plasma-kactivitymanagerd 2>/dev/null || true
as systemctl --user restart xdg-desktop-portal || true
as hyprctl -i 0 reload || true
sleep 1
as hyprctl -i 0 eval "hl.exec_cmd('$home/.local/bin/ii-restart')" || true
