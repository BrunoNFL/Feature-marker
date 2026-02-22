#!/usr/bin/env bash
# env-detector.sh - Detects the CLI environment (Claude or Gemini)
set -euo pipefail

detect_cli_environment() {
  # If the environment is already set, do nothing.
  if [[ -n "${FM_CLI_ENVIRONMENT:-}" ]]; then
    return 0
  fi

  # Determine the path of the executing script, even if sourced.
  local script_path
  script_path="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

  if [[ "${script_path}" == *"/.gemini/"* ]]; then
    export FM_CLI_ENVIRONMENT="GEMINI"
  elif [[ "${script_path}" == *"/.claude/"* ]]; then
    export FM_CLI_ENVIRONMENT="CLAUDE"
  else
    # Default to CLAUDE if not in a recognized skills path (e.g., local dev)
    export FM_CLI_ENVIRONMENT="CLAUDE"
  fi
}

# Export for sourcing
export -f detect_cli_environment
