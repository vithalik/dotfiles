set default-list
set indentation := "\t"

packages := "applications bat btop cleanup darkman fontconfig git gtk helium home hyprland monstar nvim pacman paru quickshell ssh tmux zsh"

# Full system bootstrap
[confirm('Run full bootstrap?')]
bootstrap: essential ssh paru stow system mirrors soft greetd misc theme

# Essential bootstrap packages
essential:
	sudo pacman -S --needed age zsh just stow rustup openssh ccache mold parallel pacman-contrib reflector greetd-tuigreet

# Decrypt and install SSH key
ssh:
	mkdir -p ~/.ssh
	@if [ -f ./ssh/.ssh/id_ed25519.age ]; then age -d -o ~/.ssh/id_ed25519 ./ssh/.ssh/id_ed25519.age; else echo "no ssh/.ssh/id_ed25519.age in repo; copy your ssh key manually"; fi

# Build and install AUR helper paru
paru:
	rustup default stable
	rm -rf /tmp/paru
	git clone https://aur.archlinux.org/paru.git /tmp/paru
	makepkg --noconfirm -si -D /tmp/paru

# Link dotfiles via GNU stow (all packages by default)
stow *pkgs:
	stow --no-folding -Rv {{ if pkgs == "" { packages } else { pkgs } }}

# Update mirrorlist and upgrade system
mirrors:
	sudo systemctl start reflector.service
	paru -Syyu

# Install all packages listed in ./soft
soft:
	paru -S --needed $(cat soft)

# Configure greetd and enable service
greetd:
	sudo systemctl enable greetd.service
	sudo sed -i 's/^command.*/command = "tuigreet --window-padding 2 --asterisks --remember --remember-session --time --width 50 --cmd Hyprland"/' /etc/greetd/config.toml
	sudo chmod -R go+r /etc/greetd
	grep -qF 'auth optional pam_gnome_keyring.so' /etc/pam.d/greetd || sudo sed -i '6i auth optional pam_gnome_keyring.so' /etc/pam.d/greetd
	grep -qF 'session optional pam_gnome_keyring.so auto_start' /etc/pam.d/greetd || sudo sed -i '$a session optional pam_gnome_keyring.so auto_start' /etc/pam.d/greetd

# System tuning (journald cap, systemd-oomd, split-lock, weekly reflector)
system:
	printf '[Journal]\nSystemMaxUse=500M\n' | sudo install -Dm644 /dev/stdin /etc/systemd/journald.conf.d/size.conf
	printf 'kernel.split_lock_mitigate = 0\n' | sudo install -Dm644 /dev/stdin /etc/sysctl.d/99-split-lock.conf
	printf '[Slice]\nManagedOOMSwap=kill\n' | sudo install -Dm644 /dev/stdin /etc/systemd/system/-.slice.d/oomd.conf
	printf '[Slice]\nManagedOOMMemoryPressure=kill\n' | sudo install -Dm644 /dev/stdin /etc/systemd/system/system.slice.d/oomd.conf
	printf '[Service]\nManagedOOMMemoryPressure=kill\nManagedOOMMemoryPressureLimit=50%%\n' | sudo install -Dm644 /dev/stdin /etc/systemd/system/user@.service.d/oomd.conf
	printf '%s\n' '--save /etc/pacman.d/mirrorlist' '--ipv4' '--protocol https' '--age 12' '--latest 20' '--threads 8' '--fastest 5' | sudo install -Dm644 /dev/stdin /etc/xdg/reflector/reflector.conf
	sudo systemctl daemon-reload
	sudo systemctl enable --now systemd-oomd.service reflector.timer
	sudo systemctl restart systemd-journald.service
	sudo sysctl --system

# Locale, default shell, and user groups
misc:
	sudo localectl set-locale LANG=en_IE.UTF-8
	chsh -s /usr/bin/zsh
	sudo ln -sf /usr/share/fontconfig/conf.avail/10-hinting-none.conf /etc/fonts/conf.d/
	sudo usermod -aG video $(whoami)

# Apply GTK, font, and cursor theme settings
theme:
	gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3'
	gsettings set org.gnome.desktop.interface icon-theme 'Papirus'
	gsettings set org.gnome.desktop.interface font-name 'Geist 11'
	gsettings set org.gnome.desktop.interface monospace-font-name 'CaskaydiaMono Nerd Font 11'
	gsettings set org.gnome.desktop.interface font-rendering 'manual'
	gsettings set org.gnome.desktop.interface font-hinting 'none'
	gsettings set org.gnome.desktop.interface font-antialiasing 'rgba'
	gsettings set org.gnome.desktop.interface cursor-theme 'macOS'
	gsettings set org.gnome.desktop.interface cursor-size 28
