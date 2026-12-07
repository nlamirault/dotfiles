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

# One list of projects, two jobs:
#
#   rex-core.sh
#     Make sure every project has its Rex session, then show the first one in
#     the Rex app. Safe to re-run: sessions live in the Rex server, so
#     existing ones (matched by label) are left alone.
#
#   rex-core.sh --work-dir DIR [--current LABEL] [--list]
#     The picker script of rex-sessionizer (set up in .config/rex/init.lua).
#     --list prints the projects, one absolute path per line, for the
#     command palette. Without it, picks one with fzf: the plugin's fallback,
#     run in a floating terminal.
#
# A session is labelled after its folder, as rex-sessionizer and
# rex-worktrunk do, so all three find the same session.
set -euo pipefail

PROJECTS="$HOME/Projects"
DIVONA="$PROJECTS/Divona"
PORTEFAIX="$PROJECTS/Portefaix"
PILOTARIAK="$PROJECTS/Pilotariak"
REX_APP_ID="com.superlogical.rex"

# The first one is selected at the end of a run without arguments.
PROJECT_DIRS=(
  "$PROJECTS"
  "$DIVONA/divona-agent"
  "$PROJECTS/dotfiles"
  "$PROJECTS/agentic"
  "$PROJECTS/kortex"
  "$PROJECTS/schema-hub"
  "$PROJECTS/opentelemetry-lab"
  "$PORTEFAIX/portefaix-infrastructure"
  "$PORTEFAIX/portefaix-kubernetes"
  "$PILOTARIAK/frontis"
  "$PILOTARIAK/kancha"
)

# The projects whose folder exists, one per line. The plugin fails on a
# missing one, so leave it out.
existing_dirs() {
  local dir
  for dir in "${PROJECT_DIRS[@]}"; do
    if [[ -d "$dir" ]]; then
      printf '%s\n' "$dir"
    fi
  done
}

# rex-sessionizer runs this with --list from the Rex server, to fill the
# command palette: keep that path to bash alone, without rex or jq.
picker() {
  local current="" list=false selected header
  while [[ $# -gt 0 ]]; do
    case $1 in
      # The list is this script's; the plugin's work_dir only titles items.
      --work-dir) shift 2 ;;
      --current) current=$2; shift 2 ;;
      --list) list=true; shift ;;
      *) echo "rex-core: unknown option: $1" >&2; exit 2 ;;
    esac
  done

  if $list; then
    existing_dirs
    return
  fi

  header="Switch project"
  [[ -n $current ]] && header="Current session: $current"
  selected=$(existing_dirs | sed "s|^$HOME/||" | fzf --header="$header" --prompt="project> ") || true
  [[ -z $selected ]] && return
  [[ $selected == /* ]] || selected="$HOME/$selected"

  # From a terminal, the app takes the switch only with Remote Control on.
  # Keep the float open on failure, so the error can be read.
  if ! rex "do" sessionizer_go path="$selected" >/dev/null; then
    echo
    echo "rex-core: could not switch to $selected" >&2
    read -r -p "Press Enter to close…"
  fi
}

if [[ $# -gt 0 ]]; then
  picker "$@"
  exit
fi

for cmd in rex jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "rex-core: $cmd not found" >&2
    exit 1
  fi
done

# rex starts the local server when it isn't running. Do it here, so a server
# that can't start fails now, with its own message.
if ! out=$(rex ls --json 2>&1); then
  echo "rex-core: $out" >&2
  exit 1
fi

# A session's label is the one given at creation; Rex doesn't derive it from
# the folder, and a terminal's cwd moves with cd, so match the label only.
session_id() {
  rex ls --json | jq -r --arg n "$1" '[(.sessions // [])[] | select(.label == $n)][0].session_id // empty'
}

for folder in "${PROJECT_DIRS[@]}"; do
  name="${folder##*/}"

  id=$(session_id "$name")
  if [[ -n "$id" ]]; then
    echo "ok      $name"
    continue
  fi
  # rex new --cwd with a missing folder starts in $HOME without an error.
  if [[ ! -d "$folder" ]]; then
    echo "rex-core: $name: folder $folder does not exist" >&2
    failed=1
    continue
  fi

  # rex new doesn't make the app show the session, so focus stays put.
  # A command that timed out may still have made the session: look again
  # before reporting the error.
  if out=$(rex new "$name" --cwd "$folder" --json 2>&1) || [[ -n "$(session_id "$name")" ]]; then
    echo "created $name ($folder)"
  else
    echo "rex-core: $name: $out" >&2
    failed=1
  fi
done

# Showing a session is a client action: it needs the Rex app, connected to
# this server. The other clients of rex client ls (CLI, agents) can't do it.
app_clients() {
  rex client ls --json | jq -r '(.clients // [])[] | select(.info.kind == "app" and .connection_state == "connected") | .client_id'
}

clients=$(app_clients)
if [[ -z "$clients" ]]; then
  open -b "$REX_APP_ID"
  for _ in $(seq 1 30); do
    clients=$(app_clients)
    [[ -n "$clients" ]] && break
    sleep 0.5
  done
fi

first_name="${PROJECT_DIRS[0]##*/}"
id=$(session_id "$first_name")
if [[ -z "$id" ]]; then
  echo "rex-core: $first_name: session not found, nothing selected" >&2
elif [[ -z "$clients" ]]; then
  echo "rex-core: Rex app not connected after 15s, nothing selected" >&2
elif [[ $(wc -l <<<"$clients") -gt 1 ]]; then
  echo "rex-core: several Rex apps connected, nothing selected" >&2
# Client actions need Remote Control, off by default in the app's settings;
# the app's refusal says so. Not being able to select is a warning: the
# sessions are there.
elif ! out=$(rex -C "$clients" "do" session.select session_id="$id" 2>&1); then
  echo "rex-core: select $first_name: $out" >&2
fi
exit "${failed:-0}"
