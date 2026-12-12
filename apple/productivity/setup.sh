#!/usr/bin/env bash

## Always update first
softwareupdate --all --install --force --install-rosetta

## Set some macOS settings
# Set finder to show all files
defaults write com.apple.finder AppleShowAllFiles YES
# Set the keyrepeat speed
defaults write -g KeyRepeat -int 1
# Ensure the firewall is enabled
sudo defaults write /Library/Preferences/com.apple.alf globalstate -int 2
# Set the scroll direction; may no longer work or need a restart?
defaults write ~/Library/Preferences/.GlobalPreferences com.apple.swipescrolldirection -bool false
# Enable FDE
sudo fdesetup enable
# Enable the 'locate' command
sudo launchctl load -w /System/Library/LaunchDaemons/com.apple.locate.plist
# Battery settings
sudo pmset -b disablesleep 0 displaysleep 20 sleep 20
# Charger settings
sudo pmset -c disablesleep 1 displaysleep 10 sleep 0
# Allow brew-installed zsh and bash (ARM only)
echo '/opt/homebrew/bin/zsh' | sudo tee -a /etc/shells
echo '/opt/homebrew/bin/bash' | sudo tee -a /etc/shells
xcode-select --install

## Install some basics
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
# terraform is no longer updated via brew, so not installing it here
brew install go git git-lfs wget nmap swig cmake openssl jq neovim sha3sum opentofu lolcat fortune go-task yq ansible gnu-tar kubectl kubectx krew shellcheck grype syft age trivy bash zsh tree dos2unix goreleaser bison watch coreutils grep hadolint asciinema graphviz libtool libextractor libxml2 libxmlsec1 cosign crane act logitech-options direnv helm gitsign colordiff pkg-config quarto screenflow gh obs ffmpeg ruff ripgrep tmux ollama uv k3d cursor grip pv rsync golangci-lint beekeeper-studio rust dive ngrok bats adobe-acrobat-reader claude-code eslint mcp-publisher ast-grep gastown openclaw-cli mole tofu-ls modem-dev/tap/hunk telegram jsign osslsigncode beads block-goose-cli herdr git-xet hf container yubico-authenticator bun
brew install --cask google-chrome slack firefox the-unarchiver keycastr visual-studio-code little-snitch micro-snitch raycast xquartz keka signal discord google-drive logitech-presentation rancher docker spotify obsbot-webcam ghostty descript microsoft-powerpoint microsoft-word microsoft-excel sublime-text fujitsu-scansnap-home beyond-compare codex cursor-cli nikitabobko/tap/aerospace tailscale-app elgato-camera-hub block-goose chatgpt

# At the moment this is the only supported way to install amp code
curl -fsSL https://ampcode.com/install.sh | bash

# Packages useful to have on the host; project dependencies should be in a Pipfile.lock, requirements.txt, poetry.lock, etc.
pip3 install bcrypt pylint termcolor flake8 defusedxml validators mypy black pytest-cov coverage virtualenv yamllint bandit scandir lxml cookiecutter pre-commit gitpython pyyaml flynt refurb pyre gql aider-chat
brew install fd # for the linux-cultist/venv-selector.nvim plugin
# Language servers for Claude Code's LSP plugins (installed below); the plugins only declare the command, never install it.
# clangd and sourcekit-lsp come with the Xcode command line tools.
brew install pyright typescript-language-server typescript gopls -analyzer
uv tool install compliance-trestle
uv tool install aws-sam-cli
uv tool install tox
brew cleanup

## Set some application settings
# https://github.com/aonez/Keka/wiki/ZipAES
defaults write com.aone.keka ZipUsingAES TRUE

## Configure
# zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
chsh -s /opt/homebrew/bin/zsh
wget -O ~/.zshrc https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/.zshrc

# spaceship stuff
wget -O ~/.spaceshiprc.zsh https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/.spaceshiprc.zsh
git clone https://github.com/spaceship-prompt/spaceship-prompt.git "$ZSH_CUSTOM/themes/spaceship-prompt" --depth=1
ln -s "$ZSH_CUSTOM/themes/spaceship-prompt/spaceship.zsh-theme" "$ZSH_CUSTOM/themes/spaceship.zsh-theme"
touch ~/.hushlogin # Don't show Last Login MOTD

# Ensure that /usr/local/share/zsh/site-functions/ is in your FPATH env var for the below to work
sudo mkdir -p /usr/local/share/zsh/site-functions/
sudo chown "$(whoami)": /usr/local/share/zsh/site-functions/
kubectl completion zsh | sed 's/kubectl/k/g' >/usr/local/share/zsh/site-functions/_k
kubectl completion zsh >/usr/local/share/zsh/site-functions/_kubectl

# go
mkdir "${HOME}/go"

## Zenable
mkdir -p ~/src/zenable
wget -O ~/src/zenable/.gitconfig https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.zenablegitconfig
curl -fsSL https://cli.zenable.app/install.sh | bash
# Opengrep runs Zenable's Semgrep verifier rules. No brew formula; latest release,
# signature required (cosign comes from brew above).
curl -fsSL https://raw.githubusercontent.com/opengrep/opengrep/main/install.sh | bash -s -- --verify-signatures
# Dogwood reference CLI, for checking generated Dogwood guardrails locally.
# Source-only on purpose: the crate sets publish = false, and upstream ships no
# releases and no brew formula, so there is nothing to install from. --force
# because the crate version is pinned at 1.0.0 forever, so without it cargo
# reports "already installed" and never picks up a newer default-branch commit.
cargo install --git https://github.com/dogwood-policy/dogwood --force amzn-dogwood-cli
# Configure spaceship
mkdir -p ~/.zsh/zenable-spaceship-section
wget -O ~/.zsh/zenable-spaceship-section/zenable.plugin.zsh https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/zenable.plugin.zsh
wget -O ~/.zsh/zenable-spaceship-section/aws_custom.plugin.zsh https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/aws_custom.plugin.zsh

# SANS
mkdir -p ~/src/sans ~/Documents/sans
wget -O ~/Documents/sans/Cloud\ Ace\ Final.png https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/Cloud%20Ace%20Final.png
wget -O ~/src/sans/.gitconfig https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.sansgitconfig

# Seiso
mkdir -p ~/src/seiso ~/Documents/seiso
wget -O ~/Documents/seiso/seiso-enso.png https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/seiso-enso.png
wget -O ~/src/seiso/.gitconfig https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.seisogitconfig

# prompts
mkdir -p ~/prompts
cp -R "$(dirname "$0")/prompts/"* ~/prompts/

# other
mkdir -p ~/bin ~/etc ~/logs ~/src/testing
wget -O ~/bin/new-desktop https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/new-desktop
# MINI_KEYBOARD per-device key remap (A->Space, B->Enter)
mkdir -p ~/Applications/BikingKeyboardRemap.app/Contents/MacOS
wget -O /tmp/biking-keyboard-remap.swift https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/biking-keyboard-remap.swift
swiftc -framework IOKit -framework CoreGraphics -o ~/Applications/BikingKeyboardRemap.app/Contents/MacOS/biking-keyboard-remap /tmp/biking-keyboard-remap.swift
rm /tmp/biking-keyboard-remap.swift
wget -O ~/Applications/BikingKeyboardRemap.app/Contents/Info.plist https://raw.githubusercontent.com/jonzeolla/configs/main/apple/plist/BikingKeyboardRemap.Info.plist
codesign -s - ~/Applications/BikingKeyboardRemap.app
mkdir -p ~/Library/LaunchAgents
wget -O ~/Library/LaunchAgents/local.biking-keyboard-remap.plist https://raw.githubusercontent.com/jonzeolla/configs/main/apple/plist/local.biking-keyboard-remap.plist
launchctl load ~/Library/LaunchAgents/local.biking-keyboard-remap.plist

# k8s
k krew install starboard

## Setup shared agent deny policy
wget -O ~/bin/deny_commands.sh https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/deny_commands.sh || exit 1
chmod 0755 ~/bin/deny_commands.sh
agent_deny_list="$(~/bin/deny_commands.sh --claude-deny-list)" || exit 1

## Setup Claude Code status line, output style, git attribution, 1h subagent prompt cache TTL, 600k auto-compact window, and permission denies
mkdir -p ~/.claude
wget -O ~/.claude/statusline.sh https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/claude_statusline.sh
chmod 0755 ~/.claude/statusline.sh
# Point settings.json at the status line (create the file if it does not exist yet).
# Empty attribution strings turn off the Co-Authored-By / "Generated with" trailers.
# The deny list is merged into whatever is already there, so re-running never drops a local entry.
# Resolving GitHub review threads, merging PRs, and AWS login/config stay with me, never the agent.
[ -f ~/.claude/settings.json ] || echo '{}' >~/.claude/settings.json
jq --arg cmd "$HOME/.claude/statusline.sh" --argjson deny "$agent_deny_list" '.statusLine = {type:"command", command:$cmd, padding:0} | .outputStyle = "Concise" | .attribution = {commit:"", pr:""} | .env.ENABLE_LSP_TOOL = "1" | .env.CLAUDE_CODE_PLUGIN_DIRS = "~/.claude/mods/review-queue:~/.claude/mods/sticky-notes" | .subagentPromptCacheTtl = "1h" | .autoCompactWindow = 600000
  | .permissions.deny = ((.permissions.deny // []) + $deny | unique)' \
  ~/.claude/settings.json >~/.claude/settings.json.tmp && mv ~/.claude/settings.json.tmp ~/.claude/settings.json

## Setup Claude Code code intelligence (LSP); binaries come from brew and Xcode above
for plugin in pyright-lsp typescript-lsp gopls-lsp rust-analyzer-lsp clangd-lsp swift-lsp; do
  claude plugin install "${plugin}@claude-plugins-official"
done

## Setup Claude Code skills
mkdir -p ~/.claude/skills
cp -R "$(dirname "$0")/skills/"* ~/.claude/skills/

## Setup Claude Code mods; settings.json above names each one in CLAUDE_CODE_PLUGIN_DIRS
mkdir -p ~/.claude/mods
cp -R "$(dirname "$0")/mods/"* ~/.claude/mods/

## Setup Codex
mkdir -p ~/.codex
touch ~/.codex/config.toml
yq -i -p=toml -o=toml '.agents.max_concurrent_threads_per_session = 10 | .sandbox_mode = "workspace-write" | .approval_policy = "on-request" | .sandbox_workspace_write.network_access = true' ~/.codex/config.toml
deny_hook_command="\"$HOME/bin/deny_commands.sh\"" \
  yq -i -p=toml -o=toml '.features.hooks = true
    | .hooks.PreToolUse = ((.hooks.PreToolUse // []) + [{"matcher": "^Bash$", "hooks": [{"type": "command", "command": strenv(deny_hook_command)}]}] | unique)' ~/.codex/config.toml
echo 'Codex: restart, then use /hooks to review and trust ~/bin/deny_commands.sh.'

codex mcp remove chrome-devtools >/dev/null 2>&1 || true
codex mcp add chrome-devtools -- npx -y chrome-devtools-mcp@latest -u http://localhost:9222
wget -O ~/.codex/statusline.sh https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/codex_statusline.sh
chmod 0755 ~/.codex/statusline.sh
~/.codex/statusline.sh

## Start some things up
open /Applications/LaunchBar.app
open /Applications/Micro\ Snitch.app
open /usr/local/Caskroom/little-snitch/*/LittleSnitch-*.dmg

## Setup git
wget -O ~/.gitconfig https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.gitconfig
wget -O ~/.gitconfig.offline https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.gitconfig.offline
wget -O ~/.gitconfig.online https://raw.githubusercontent.com/JonZeolla/Configs/main/apple/productivity/.gitconfig.online

## Setup gh extensions
gh extension install github/gh-actions-lock

## Setup tmux
mkdir -p ~/.config/tmux/ ~/.tmux/plugins
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
wget -O ~/.config/tmux/tmux.conf https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/tmux.conf
wget -O ~/bin/tmux_status.sh https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/bin/tmux_status.sh

## Setup herdr
mkdir -p ~/.config/herdr
wget -O ~/.config/herdr/config.toml https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/herdr.toml
herdr config check

## Setup AeroSpace
# Stage Manager hides other apps' windows, which breaks AeroSpace tiling
defaults write com.apple.WindowManager GloballyEnabled -bool false
killall WindowManager || true
wget -O ~/.aerospace.toml https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/.aerospace.toml

## Setup neovim (LazyVim)
git clone https://github.com/jonzeolla/neovim.git ~/.config/nvim
rm -rf ~/.config/nvim/.git
# Configure neovim supporting tools
mkdir -p ~/.config/yamllint
wget -O ~/.config/yamllint/config https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/yamllint.config
wget -O ~/.pylintrc https://raw.githubusercontent.com/jonzeolla/configs/main/apple/productivity/.pylintrc
# GitHub copilot requires node and an interactive setup
brew install node
echo "Interactively login to copilot"
nvim "+Copilot auth" +qa
nvim --headless "+Lazy sync" +qa

## Setup SidePulse (LED agent status for Claude + Codex)
# Hooks append JSONL per provider; a single writer reduces across all concurrent
# agents by priority (blocked > waiting > long-task > tool-running > working >
# done) and writes LEDS.LED on the mounted device. The daemon owns that file, so
# anything else writing it is a second writer racing the reduce.
git clone https://github.com/inteliwear/sidepulse ~/src/inteliwear/sidepulse
~/src/inteliwear/sidepulse/scripts/install-user.sh
# Note: e2e-led-states (e3a52a8) exists only in my clone.
# sidepulse probes /Applications/{ChatGPT,Codex}.app before `which codex`. If either
# desktop app is installed its bundled CLI may be older than the Homebrew cask, and a
# stale one makes the `hooks/list` trust handshake return nothing -- the install still
# reports success but Codex silently refuses to run the hooks. Pin it to be safe.
export CODEX_CLI_PATH=/opt/homebrew/bin/codex
sidepulse agent-monitor install claude
sidepulse agent-monitor install codex
# Status-bar app mirrors aggregate state to the LEDs; eject guard keeps the
# SidePulse Pro SD reader mounted across sleep.
sidepulse setup claude --sd-eject-guard-scope user
# Closed lid with no external display ignores caffeinate; only pmset disablesleep
# keeps agents running, and the helper lets the daemon toggle it without a prompt.
sudo "$(command -v sidepulse)" status-bar install-sleep-helper
# Turquoise blink on lid close. SidePulse caps lid animations at 10s.
~/.local/share/sidepulse/venv/bin/python3 -I -c "
from sidepulse.settings import load_settings, save_settings, LID_ANIMATION_CLOSED
save_settings(load_settings().with_closed_lid_system_override(True).with_lid_animation(
    LID_ANIMATION_CLOSED, program='#3EDCE8 400ms\noff 400ms\nrepeat', duration_seconds=10))"
launchctl kickstart -k "gui/$(id -u)/io.sidepulse.agentstatus"
sidepulse agent-monitor doctor

## Setup goss/dgoss
# Pending https://github.com/goss-org/goss/issues/1030
curl -L https://raw.githubusercontent.com/goss-org/goss/master/extras/dgoss/dgoss -o ~/bin/dgoss
chmod 0755 ~/bin/dgoss
latest_release=$(curl https://api.github.com/repos/goss-org/goss/releases/latest | jq -r '.tag_name' | sed 's_^v__')
# Assumes arm64
curl -L "https://github.com/goss-org/goss/releases/download/v${latest_release}/goss-linux-arm64" -o ~/bin/goss
chmod 0755 ~/bin/goss
