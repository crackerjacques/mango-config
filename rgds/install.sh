#!/bin/sh
# RG DS: install the mango helpers system-wide.
# Run from anywhere: sudo sh ~/.config/mango/rgds/install.sh
set -e
cd "$(dirname "$0")"

install -m 755 rgds-pad2key rgds-touch rgds-lid rgds-lid-settings rgds-logout rgds-screenoff rgds-cheatsheet rgds-wallpaper rgds-brightness rgds-bar rgds-bar-sensor rgds-bar-settings rgds-scale rgds-rofi rgds-wireless rgds-rumble rgds-stick rgds-capture rgds-stick-settings rgds-gamemode /usr/bin/
install -m 644 rgds-touch.service /etc/systemd/system/
install -m 644 rgds-lid-settings.desktop rgds-cheatsheet.desktop \
	rgds-wallpaper.desktop rgds-brightness.desktop \
	rgds-bar-settings.desktop rgds-scale.desktop rgds-wireless.desktop rgds-stick-settings.desktop rgds-gamemode.desktop /usr/share/applications/
install -m 644 49-rgds-touch.rules /etc/polkit-1/rules.d/
install -m 644 icons/*.svg /usr/share/icons/hicolor/scalable/apps/
gtk-update-icon-cache -q /usr/share/icons/hicolor 2>/dev/null || true

# lid switch names depend on the mango built: fold/unfold before November
# 2026, lid_on/lid_off after. Write the ones it knows (bind.conf sources this).
home=$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)
if grep -q lid_on "$(command -v mango)" 2>/dev/null; then
	on=lid_on off=lid_off
else
	on=fold off=unfold
fi
mkdir -p "$home/.config"
printf 'switchbind=%s,spawn,rgds-lid fold\nswitchbind=%s,spawn,rgds-lid unfold\n' "$on" "$off" \
	>"$home/.config/mango-switch.conf"
chown "${SUDO_USER:-root}": "$home/.config/mango-switch.conf"

mkdir -p /usr/local/share/applications
printf '[Desktop Entry]\nType=Application\nName=Toggle Pad-as-Keyboard\nHidden=true\n' \
	>/usr/local/share/applications/rgds-pad2key-toggle.desktop

f=$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)/.config/rgds-scale/monitor.conf
[ -f "$f" ] && sed -i 's/^monitorrule=/monitor_rule=/' "$f"
[ -f "$f" ] && sed -i '/refresh:/!s/,width:[0-9]*,height:[0-9]*//' "$f"

install -m 644 99-rgds-rumble.rules /etc/udev/rules.d/
udevadm control --reload

mkdir -p /etc/systemd/logind.conf.d
cat >/etc/systemd/logind.conf.d/50-rgds-powerkey.conf <<'CONF'
[Login]
HandlePowerKey=ignore
HandlePowerKeyLongPress=poweroff
CONF
systemctl reload systemd-logind

systemctl daemon-reload
systemctl disable --now rgds-touch
systemctl restart rgds-pad2key

[ -e /etc/rgds-stick.json ] || echo '{}' >/etc/rgds-stick.json
chown "${SUDO_USER:-root}" /etc/rgds-stick.json
chmod 644 /etc/rgds-stick.json
cat >/etc/systemd/system/rgds-stick.service <<'UNIT'
[Unit]
Description=RG DS sticks as a mouse

[Service]
ExecStart=/usr/bin/rgds-stick
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable rgds-stick
systemctl restart rgds-stick
