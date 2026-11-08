Package list for [install-linux.sh](install-linux.sh). Everything here is installed automatically by that script except where noted.

### Pacman (official Arch / CachyOS repos)
#### GUI
discord
ghostty
legcord-bin
obsidian
proton-pass
protonplus
zen-browser-bin
thunar

#### CLI/Terminal
bat
docker
eza
fzf
github-cli
stow
starship
paru
ttf-jetbrains-mono-nerd
zoxide
zsh-autosuggestions
zsh-syntax-highlighting

### AUR (via paru)
kanata
kanata-tray-bin
opendeck-bin
visual-studio-code-bin

### Flatpak
bambu-studio → `com.bambulab.BambuStudio` (flathub)
beacn-utility → `io.github.beacn_on_linux.beacn-utility` (remote `beacn-on-linux`: https://beacn-on-linux.github.io/beacn-utility-repo/flatpak)
pipeweaver → `io.github.pipeweaver` (remote `pipeweaver`: https://pipeweaver.github.io/pipeweaver-repo/flatpak)

### Installed via vendor script (not a package manager)
- **nvm** — installed via the official install script, then used to install Node (see [README.md](README.md)). Not installed via pacman: `.zprofile` expects `~/.nvm/nvm.sh`, which is where the script installs it.
- **proton-pass-cli** — installed via Proton's official install script (not on Flathub, and the AUR package isn't the one we want). See [README.md](README.md).

### Not scriptable — manual install required
- **cider** — needs a third-party pacman repo + GPG key trust before `pacman -S cider` will work. Steps are in [README.md](README.md).

### Configuration
- Login to:
	- Proton Pass
	- Zen
	- Discord
	- GitHub (`gh auth login`)
- Autostart programs (kanata-tray, opendeck, pipeweaver) are handled by stowing the `autostart` package — see [README.md](README.md)
- Set up terminal things
	- git email/username
	- nvm/node
- Add yourself to the `docker` group (requires logout/login to take effect)
