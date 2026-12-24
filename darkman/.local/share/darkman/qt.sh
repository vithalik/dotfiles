#!/usr/bin/env dash

ICON_THEME=
KVANTUM_THEME=

case "$1" in
light)
	ICON_THEME=Papirus-Light
	KVANTUM_THEME=Colloid
	;;
dark)
	ICON_THEME=Papirus-Dark
	KVANTUM_THEME=ColloidDark
	;;
*) exit 0 ;;
esac

timeout 3 kvantummanager --set "$KVANTUM_THEME" >/dev/null 2>&1 || true
if [ -f ~/.config/qt6ct/qt6ct.conf ]; then
	sed -i "s/icon_theme=.*/icon_theme=$ICON_THEME/" ~/.config/qt6ct/qt6ct.conf
fi
