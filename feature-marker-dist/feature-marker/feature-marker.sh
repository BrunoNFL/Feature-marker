#!/usr/bin/env bash
# feature-marker.sh - Entry point script for feature-marker skill
set -euo pipefail

# --- Setup ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source all library files
source "${SCRIPT_DIR}/lib/ui.sh"
source "${SCRIPT_DIR}/lib/env-detector.sh"
source "${SCRIPT_DIR}/lib/config.sh"
source "${SCRIPT_DIR}/lib/state-manager.sh"
source "${SCRIPT_DIR}/lib/dependency-installer.sh"
source "${SCRIPT_DIR}/lib/platform-detector.sh"
source "${SCRIPT_DIR}/lib/menu.sh"

# --- Helper Functions ---
get_missing_file_agent() {
  local feature_path
  feature_path=$(get_feature_path "$1")
  
  if [[ ! -f "${feature_path}/prd.md" ]]; then
    echo "create-prd"
  elif [[ ! -f "${feature_path}/techspec.md" ]]; then
    echo "generate-spec"
  elif [[ ! -f "${feature_path}/tasks.md" ]]; then
    echo "generate-tasks"
  else
    echo ""
  fi
}

# --- Main Logic ---
main() {
  # Set initial values
  FEATURE_NAME=""
  SHOW_HELP=false
  SHOW_STATUS=false
  INTERACTIVE_MODE=false
  export EXECUTION_MODE="full" # Default

  # Parse all arguments
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --help|-h) SHOW_HELP=true; shift ;;
      --status|-s) SHOW_STATUS=true; shift ;;
      --platform|-p) show_platform_info; exit 0 ;;
      --version|-V) echo "feature-marker v5.2.0"; exit 0 ;;
      --interactive|-i) INTERACTIVE_MODE=true; shift ;;
      --mode|-m) export EXECUTION_MODE="$2"; shift 2 ;;
      -*) error "Unknown option: $1"; exit 1 ;;
      *) FEATURE_NAME="$1"; shift ;;
    esac
  done

  # Handle simple, non-workflow flags first
  if [[ "${SHOW_HELP}" == "true" ]]; then
    # ...
    exit 0
  fi

  # Setup environment and config
  detect_cli_environment
  load_config

  if [[ "${SHOW_STATUS}" == "true" ]]; then
    if [[ -z "${FEATURE_NAME}" ]]; then error "Feature name required for --status"; exit 1; fi
    show_checkpoint_summary "${FEATURE_NAME}";
    exit 0
  fi

  # Validate feature name for workflow execution
  if [[ -z "${FEATURE_NAME}" ]]; then
    error "Feature name required"
    exit 1
  fi
  
  # Banner and pre-flight checks
  banner
  if ! validate_git_repo; then exit 1; fi

  # Handle interactive mode
  if [[ "${INTERACTIVE_MODE}" == "true" ]]; then
    set +e
    local menu_output
    menu_output=$(select_execution_mode "${FEATURE_NAME}")
    local menu_exit_code=$?
    set -e
    if [[ $menu_exit_code -eq 100 ]]; then
      # Forward the JSON/marker to the agent
      echo "$menu_output"
      exit 100
    fi
    export EXECUTION_MODE=$(get_execution_mode)
  fi

  header "Feature: ${FEATURE_NAME}"
  info "Checking status in '${EXECUTION_MODE}' mode..."
  separator

  # Initialize state and directories if they don't exist
  init_feature_state "${FEATURE_NAME}"
  validate_directories "${FEATURE_NAME}"

  # Check for existing checkpoint
  if checkpoint_exists "${FEATURE_NAME}"; then
    show_checkpoint_summary "${FEATURE_NAME}"
    echo ""
  fi

  # --- Inputs Gate ---
  header "Inputs Gate"
  
  # Skip gate for certain modes
  if [[ "${EXECUTION_MODE}" == "test-only" || "${EXECUTION_MODE}" == "tasks-only" || "${EXECUTION_MODE}" == "ralph-loop" ]]; then
    success "Skipping Inputs Gate for mode: ${EXECUTION_MODE}"
  else
    if check_feature_files "${FEATURE_NAME}"; then
      success "All required files exist."
      info "Next Step: Proceed to Phase 1: Analysis & Planning."
    else
      warning "Some files are missing."
      if [[ "${FM_CLI_ENVIRONMENT}" == "GEMINI" ]]; then
        local missing_skill
        missing_skill=$(get_missing_file_agent "${FEATURE_NAME}")
        if [[ -n "$missing_skill" ]]; then
          echo "{"
          echo "  \"request\": \"invoke_skill\","
          echo "  \"details\": { \"name\": \"${missing_skill}\", \"feature_slug\": \"${FEATURE_NAME}\" }"
          echo "}"
          exit 101
        fi
      else
        echo ""
        echo "Missing files will be generated when you run: /feature-marker ${FEATURE_NAME}"
        exit 0
      fi
    fi
  fi

  # Show git platform info at the end
  separator
  show_platform_info
}

# --- Script Entrypoint ---
main "$@"
