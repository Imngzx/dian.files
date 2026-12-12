#!/usr/bin/env bash
set -euo pipefail

PLUGINS_DIR="${HOME}/.gemini/config/plugins"
TMP_DIR=""

cleanup() {
  if [[ -n "${TMP_DIR}" ]] && [[ -d "${TMP_DIR}" ]]; then
    rm -rf "${TMP_DIR}"
  fi
}
trap cleanup EXIT

for cmd in agy git; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "Error: ${cmd} not found in PATH." >&2
    exit 1
  fi
done

install_or_update_repo_plugin() {
  local name="$1"
  local url="$2"
  local dir="${PLUGINS_DIR}/${name}"

  if [[ -d "${dir}/.git" ]]; then
    echo "Updating ${name}..."
    git -C "${dir}" pull --ff-only
  else
    echo "Installing ${name}..."
    agy plugin install "${url}"
  fi
}

ensure_github_mcp_root_config() {
  local dir="${PLUGINS_DIR}/github"
  [[ -d "${dir}" ]] || return 0

  # github/github-mcp-server places mcp.json under .gemini-plugin/, which
  # Antigravity's plugin loader ignores; mirror it at the plugin root without
  # overwriting existing user customizations (e.g. PAT headers).
  if [[ ! -f "${dir}/mcp.json" ]]; then
    cat > "${dir}/mcp.json" <<'EOF'
{
  "$schema": "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json",
  "mcpServers": {
    "github": {
      "type": "streamable-http",
      "url": "https://api.githubcopilot.com/mcp/"
    }
  }
}
EOF
  fi

  if [[ ! -f "${dir}/mcp_config.json" ]]; then
    cat > "${dir}/mcp_config.json" <<'EOF'
{
  "mcpServers": {
    "github": {
      "url": "https://api.githubcopilot.com/mcp/"
    }
  }
}
EOF
  fi
}

install_pdf_plugin() {
  TMP_DIR="$(mktemp -d)"

  echo "Installing pdf plugin from anthropics/skills..."
  git clone --depth=1 "https://github.com/anthropics/skills.git" "${TMP_DIR}/skills-repo"

  mkdir -p "${TMP_DIR}/pdf-plugin/skills"
  cp -r "${TMP_DIR}/skills-repo/skills/pdf" "${TMP_DIR}/pdf-plugin/skills/pdf"

  cat > "${TMP_DIR}/pdf-plugin/plugin.json" <<'EOF'
{
  "name": "pdf",
  "version": "1.0.0",
  "description": "Comprehensive PDF manipulation toolkit: extract text and tables, create, merge, split, rotate, watermark, and fill interactive PDF forms.",
  "author": {
    "name": "Anthropic",
    "url": "https://github.com/anthropics/skills"
  },
  "repository": "https://github.com/anthropics/skills"
}
EOF

  agy plugin validate "${TMP_DIR}/pdf-plugin"
  if [[ -d "${PLUGINS_DIR}/pdf" ]]; then
    agy plugin uninstall pdf
  fi
  agy plugin install "${TMP_DIR}/pdf-plugin"
}

install_or_update_repo_plugin "github" "https://github.com/github/github-mcp-server"
ensure_github_mcp_root_config
install_or_update_repo_plugin "sonarqube" "https://github.com/SonarSource/sonarqube-agent-plugins"
install_pdf_plugin

agy plugin list
