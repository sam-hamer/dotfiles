# ----- Docker Path -----
export PATH="/Applications/Docker.app/Contents/Resources/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# ----- NVM Path -----
export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# ----- SSH Agent -----
# Proton Pass CLI agent (pass-cli-ssh-agent.service); keep its key in gnome-keyring so it survives reboots
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/pass-cli-ssh-agent.sock"
export PROTON_PASS_LINUX_KEYRING=dbus
