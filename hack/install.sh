#!/usr/bin/env bash

# Copyright (C) Nicolas Lamirault <nicolas.lamirault@gmail.com>
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
# SPDX-License-Identifier: Apache-2.0

BASE_DIR=$(pwd)

# Link ${HOME}/<path> to <source> in this repository (default: <path>).
# A <source> missing from the repository is skipped with a warning, so no
# dangling link is made and nothing is moved aside for it.
# An existing link is left alone. Anything else at <path> is never linked
# into or overwritten: it is skipped with a warning, or moved aside to
# <path>.bak-<time> first when FORCE=1.
function create_link() {
  local path=$1
  local source=${2:-$1}
  local dest="${HOME}/${path}"

  if [[ ! -e "${BASE_DIR}/${source}" ]]; then
    echo "[WARN] ${source} is not in the repository, ${dest} skipped" >&2
    return
  fi
  if [[ -L "${dest}" ]]; then
    return
  fi
  if [[ -e "${dest}" ]]; then
    if [[ "${FORCE:-0}" != "1" ]]; then
      echo "[WARN] ${dest} exists and is not a link, skipped (FORCE=1 moves it aside)" >&2
      return
    fi
    mv "${dest}" "${dest}.bak-$(date +%Y%m%d%H%M%S)"
  fi
  mkdir -p "$(dirname "${dest}")"
  ln -s "${BASE_DIR}/${source}" "${dest}"
}

function install_shell {
  create_link ".config/shrc.d"
  create_link ".bashrc"
  create_link ".bash_profile"
  create_link ".config/bashrc.d"
  create_link ".zshrc"
  create_link ".zprofile"
  create_link ".config/zshrc.d"
  create_link ".config/fish"
}

function install_binaries {
  mkdir -p "${HOME}/bin"
  create_link "bin/tmux-core.sh"
  create_link "bin/alacritty-perso.sh"
  create_link "bin/zellij.sh"
  create_link "bin/yk-reset.sh"
  create_link "bin/herdr-core.sh"
  create_link "bin/herdr-app-core.sh"
  create_link "bin/rex-core.sh"
  cd "${HOME}" || exit
}

function install_share {
  mkdir -p "${HOME}/.local/share"
  create_link ".local/share/backgrounds"
  create_link ".local/share/man"
  create_link ".local/share/icons"
}

function install_apps {
  create_link ".gitconfig"
  create_link ".htop"
  create_link ".editorconfig"
  create_link ".tmux.conf"
  create_link ".xinitrc"
  create_link ".config/user-dirs.dirs"
  create_link ".config/user-dirs.locale"
  create_link ".config/mimeapps.list"
  create_link ".config/autostart"
  create_link ".config/starship.toml"
  create_link ".config/tmux"
  create_link ".config/alacritty"
  create_link ".config/kitty"
  create_link ".config/wezterm"
  create_link ".config/rift"
  create_link ".config/zellij"
  create_link ".config/ghostty"
  create_link ".config/codex"
  create_link ".config/worktrunk"
  # Herdr and Rex keep state (sessions, logs, plugins) next to their config:
  # link the config file, not the directory.
  create_link ".config/herdr/config.toml"
  create_link ".config/rex/init.lua"
  create_link ".config/rex/.luarc.json"
  install_rex_plugins

  if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    create_link ".gtkrc-2.0"
    create_link ".config/i3status-rs"
    create_link ".config/i3"
    create_link ".config/conky"
    create_link ".config/rofi"
    create_link ".config/dunst"
    create_link ".config/polybar"
    create_link ".config/sway"
    create_link ".config/wal"
    create_link ".config/redshift"
    create_link ".config/termite"
    mkdir -p "${HOME}/.config/Code/User"
    create_link ".config/Code/User/settings.json"

  elif [[ "$OSTYPE" == "darwin"* ]]; then
    create_link ".config/aerospace"
    create_link ".config/sketchybar"
    install_herdr_app
    create_link ".config/yabai"
    create_link ".config/skhd"
    mkdir -p "${HOME}/Library/Application Support/Code/User"
    ln -fs "${BASE_DIR}/.config/Code/User/settings.json" "${HOME}/Library/Application Support/Code/User"
  fi
}

# Rex loads require("rex-worktrunk") from ~/.config/rex, so each plugin, a git
# submodule here, is linked into that directory.
function install_rex_plugins {
  git -C "${BASE_DIR}" submodule update --init .config/rex
  create_link ".config/rex/rex-worktrunk"
  create_link ".config/rex/rex-sessionizer"
}

# Every Herdr App window has its own home, ~/.config/herdr-app-<session>
# (see bin/herdr-app-core.sh). They all share the one keys.json. settings.json
# is not linked: the app rewrites it (zoom, Settings), which would replace a link.
function install_herdr_app {
  create_link ".config/herdr-app/keys.json"
  local profile
  for profile in "${HOME}"/.config/herdr-app-*/; do
    [[ -d "${profile}" ]] || continue
    profile=$(basename "${profile}")
    create_link ".config/${profile}/keys.json" ".config/herdr-app/keys.json"
  done
}

function install_ssh {
  mkdir -p "${HOME}/.ssh"
  create_link ".ssh/config"
  create_link ".ssh/personal"
}

mkdir -p "${HOME}/.config"
install_shell
install_binaries
install_ssh
install_share
install_apps
