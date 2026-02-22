#!/usr/bin/env bash
# install.sh - Install feature-marker skill, agent, and optional TUI
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Source directories
SKILL_SRC="${REPO_ROOT}/feature-marker"
AGENT_SRC="${REPO_ROOT}/agents/feature-marker.md"
TUI_SRC="${REPO_ROOT}/../feature-marker-tui"

# Destination directories
CLAUDE_SKILL_DST="${HOME}/.claude/skills/feature-marker"
CLAUDE_AGENT_DST="${HOME}/.claude/agents/feature-marker.md"
GEMINI_SKILL_DST="${HOME}/.gemini/skills/feature-marker"
TUI_INSTALL_DIR="${HOME}/.local/bin"

# Parse arguments
DRY_RUN=false
VERBOSE=false
INSTALL_TUI=false
TARGET_CLI="claude"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=true; shift ;;
    --verbose|-v) VERBOSE=true; shift ;;
    --with-tui) INSTALL_TUI=true; shift ;;
    --target-cli) TARGET_CLI="$2"; shift 2 ;;
    --help|-h)
      echo "Usage: install.sh [OPTIONS]"
      echo ""
      echo "Options:"
      echo "  --dry-run          Show what would be installed without making changes"
      echo "  --verbose          Show detailed output"
      echo "  --with-tui         Also install the TUI application (requires Rust)"
      echo "  --target-cli <cli> Target CLI: 'claude', 'gemini', or 'all'. Default: 'claude'"
      echo "  --help             Show this help message"
      exit 0
      ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

echo "╔═══════════════════════════════════════╗"
echo "║   Installing feature-marker v3.0.0   ║"
echo "╚═══════════════════════════════════════╝"
echo ""

# Validate source files exist
if [[ ! -d "${SKILL_SRC}" ]]; then
  echo "ERROR: Skill source folder not found: ${SKILL_SRC}" >&2
  exit 1
fi

install_skill() {
  local type="$1"
  local skill_dst="$2"
  local agent_dst="$3"
  
  echo ""
  echo "--- Installing for ${type} ---"
  
  if [[ "${DRY_RUN}" == "true" ]]; then
    echo "Dry-run mode: Would copy skill to ${skill_dst}"
    return
  fi

  mkdir -p "${skill_dst}"
  
  echo "Copying skill files..."
  if command -v rsync &> /dev/null; then
    rsync -a --delete --exclude 'SKILL.*.md' "${SKILL_SRC}/" "${skill_dst}/"
  else
    rm -rf "${skill_dst}"
    mkdir -p "${skill_dst}"
    find "${SKILL_SRC}" -mindepth 1 -maxdepth 1 ! -name 'SKILL.*.md' -exec cp -R {} "${skill_dst}/" \;
  fi
  
  # Copy correct template
  local template_name="SKILL.$(echo "$type" | tr '[:upper:]' '[:lower:]').md"
  if [[ -f "${SKILL_SRC}/${template_name}" ]]; then
    cp "${SKILL_SRC}/${template_name}" "${skill_dst}/SKILL.md"
    echo "✓ Initialized skill with ${template_name}"
  fi

  if [[ -n "${agent_dst}" ]] && [[ -f "${AGENT_SRC}" ]]; then
    mkdir -p "$(dirname "${agent_dst}")"
    cp -f "${AGENT_SRC}" "${agent_dst}"
    echo "✓ Copied agent file to ${agent_dst}"
  fi
  
  chmod +x "${skill_dst}/feature-marker.sh" 2>/dev/null || true
  chmod +x "${skill_dst}/install.sh" 2>/dev/null || true
  chmod +x "${skill_dst}/lib/"*.sh 2>/dev/null || true
  
  echo "✓ ${type} installation complete."
}

# Run installation
if [[ "${TARGET_CLI}" == "claude" || "${TARGET_CLI}" == "all" ]]; then
  install_skill "Claude" "${CLAUDE_SKILL_DST}" "${CLAUDE_AGENT_DST}"
fi

if [[ "${TARGET_CLI}" == "gemini" || "${TARGET_CLI}" == "all" ]]; then
  install_skill "Gemini" "${GEMINI_SKILL_DST}" ""
fi

setup_path() {
  if [[ ":$PATH:" != *":${TUI_INSTALL_DIR}:"* ]]; then
    echo "Adding ${TUI_INSTALL_DIR} to PATH..."
    local shell_config=""
    if [[ "${SHELL}" == */zsh ]]; then
      shell_config="${HOME}/.zshrc"
    elif [[ "${SHELL}" == */bash ]]; then
      if [[ "$(uname)" == "Darwin" ]]; then
        shell_config="${HOME}/.bash_profile"
      else
        shell_config="${HOME}/.bashrc"
      fi
    fi

    if [[ -n "${shell_config}" ]]; then
      echo "export PATH=\"${TUI_INSTALL_DIR}:\$PATH\"" >> "${shell_config}"
      echo "✓ Added to ${shell_config}"
      echo "⚠️  Please run: source ${shell_config} (or restart your terminal)"
    else
      echo "⚠️  Could not detect shell config file. Please add ${TUI_INSTALL_DIR} to your PATH manually."
    fi
  fi
}

# TUI logic...
if [[ "${INSTALL_TUI}" == "true" && "${DRY_RUN}" == "false" ]]; then
  echo ""
  echo "Installing TUI application..."
  if [[ -d "${TUI_SRC}" ]] && command -v cargo &> /dev/null; then
    (cd "${TUI_SRC}" && cargo build --release --quiet && mkdir -p "${TUI_INSTALL_DIR}" && cp target/release/feature-marker-tui "${TUI_INSTALL_DIR}/")
    echo "  ✓ TUI: ${TUI_INSTALL_DIR}/feature-marker-tui"
    setup_path
  fi
fi

echo ""
echo "╔═══════════════════════════════════════╗"
echo "║       Installation Complete!          ║"
echo "╚═══════════════════════════════════════╝"
