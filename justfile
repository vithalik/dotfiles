# List of all commands
default:
	just -l

# Bootstrap everything
bootstrap: essential ssh paru stow mirrors soft greetd misc

# Essentials packages
essential:
	sudo pacman -S --needed neovim age zsh stow rustup openssh ccache pigz pbzip2 pacman-contrib foot greetd-tuigreet

# Decrypt & install SSH key
ssh:
	@echo "Decrypting ssh keys"
	mkdir -p ~/.ssh
	age -d -o ~/.ssh/id_ed25519 ./.ssh/id_ed25519.age
	cp ./.ssh/id_ed25519.pub ~/.ssh/

# Build & install AUR helper paru
paru:
	@echo "Installing paru"
	rustup default stable
	git clone https://aur.archlinux.org/paru.git /tmp/paru
	makepkg -si -D /tmp/paru

# Dotfile deployment via GNU stow
stow:
	@echo "Linking configs"
	stow --no-folding -Rv \
		applications \
		btop \
		cleanup \
		dunst \
		foot \
		gtk \
		hyprland \
		nvim \
		pacman \
		paru \
		rofi \
		scripts \
		ssh \
		tmux \
		waybar \
		zsh

# Update mirror list & refresh DB
mirrors:
	@echo "Updating mirrors"
	curl -s "https://archlinux.org/mirrorlist/?country=BY&country=DE&country=LV&country=LT&country=NL&country=PL&country=RU&protocol=http&protocol=https&ip_version=4&use_mirror_status=on" \
	| sed -e 's/^#Server/Server/' -e '/^#/d' \
	| rankmirrors -n 5 -m 0.2 - \
	| sudo tee /etc/pacman.d/mirrorlist
	paru -Sy

# Install all packages listed in ./soft
soft:
	@echo "Installing soft"
	paru -S --needed $(cat soft)

# Greeter configuration & systemd enable
greetd:
	sudo systemctl enable greetd.service
	sudo sed -i 's/^command.*/command = "tuigreet --window-padding 2 --asterisks --remember --remember-session --time --width 50 --cmd Hyprland"/' /etc/greetd/config.toml
	sudo chmod -R go+r /etc/greetd
	sudo sed -i '6i auth optional pam_gnome_keyring.so' /etc/pam.d/greetd
	sudo sed -i '$a session optional pam_gnome_keyring.so auto_start' /etc/pam.d/greetd

# Miscellaneous tweaks
misc:
	@echo "Configuring system locale"
	sudo sed -i 's/^#\?en_IE.UTF-8 UTF-8/en_IE.UTF-8 UTF-8/' /etc/locale.gen
	sudo locale-gen
	sudo localectl set-locale LANG=en_IE.UTF-8
	chsh -s /usr/bin/zsh
	sudo ln -sf /usr/share/fontconfig/conf.avail/10-hinting-none.conf /etc/fonts/conf.d/
	echo 'ddcci_backlight' | sudo tee /etc/modules-load.d/backlight.conf > /dev/null
	sudo usermod -a -G video $(whoami)
