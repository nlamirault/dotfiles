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

# Install the Herdr TUI plugins that .config/herdr/config.toml binds keys to,
# pinned to the commits in use. A plugin already installed is left alone:
# update it with `herdr plugin update`.
set -euo pipefail

# plugin id|owner/repo|commit
PLUGINS=(
  "gh|ecklf/herdr-plugin-gh|a390d58c6ef6d1e1c88f31ce027c076c918d8dcf"
  "herdr-bar|jeffarese/herdr-bar|5dbc33404218f23e16c724a5675534c96fb67882"
  "herdr.auto-title|kryptamine/herdr-auto-title|d01fe9f8d453120d17f6ea37845def420bcced9e"
  "ray.plugin-manager|speardragon/herdr-plugin-manager|8ed222ab7efe735b3ef5e037e7ee81d6d7650e4e"
  "worktrunk|devashish2203/herdr-worktrunk|8ceca541de8fb0d6006727e172534e1e2af17224"
)

if ! command -v herdr >/dev/null 2>&1; then
  echo "herdr-plugins: herdr not found, nothing to do" >&2
  exit 0
fi

installed=$(herdr plugin list 2>/dev/null || true)
for entry in "${PLUGINS[@]}"; do
  IFS='|' read -r id repo ref <<<"${entry}"
  if grep -qF -- "- ${id} (" <<<"${installed}"; then
    echo "herdr-plugins: ${id} already installed"
    continue
  fi
  echo "herdr-plugins: installing ${id} from ${repo}@${ref}"
  herdr plugin install --ref "${ref}" --yes "${repo}"
done
