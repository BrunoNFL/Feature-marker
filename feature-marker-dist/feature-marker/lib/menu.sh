#!/usr/bin/env bash
# menu.sh - Interactive menu for feature-marker
set -euo pipefail

# This script relies on FM_CLI_ENVIRONMENT being set by the main entrypoint.

# Check if TTY is available for interactive input
check_tty_available() {
  if [[ -t 0 ]] && [[ -t 1 ]]; then
    return 0
  fi
  return 1
}

# Display main menu panel
show_main_menu() {
  local feature_name="$1"

  echo ""
  echo -e "${BOLD}┌──────────────────────────────────────────────────────┐${NC}"
  echo -e "${BOLD}│         🚀 Feature Marker - Execution Mode           │${NC}"
  echo -e "${BOLD}└──────────────────────────────────────────────────────┘${NC}"
  echo ""
  echo -e "  ${BOLD}Feature:${NC} ${BLUE}${feature_name}${NC}"
  echo ""
  echo -e "  ${BOLD}Select execution mode:${NC}"
  echo ""
  echo -e "  ${GREEN}1)${NC} ${BOLD}Full Workflow${NC} - Generate PRD/TechSpec/Tasks + Implementation"
  echo -e "     ${BLUE}→${NC} Creates missing files and executes all phases"
  echo ""
  echo -e "  ${GREEN}2)${NC} ${BOLD}Execute Tasks Only${NC} - Skip generation, run implementation"
  echo -e "     ${BLUE}→${NC} Use existing PRD/TechSpec/Tasks (must exist)"
  echo ""
  echo -e "  ${GREEN}3)${NC} ${BOLD}Ralph Loop Mode${NC} - Autonomous loop execution"
  echo -e "     ${BLUE}→${NC} Uses ralph-claude-code for continuous iteration"
  echo ""
  echo -e "  ${GREEN}4)${NC} ${BOLD}Spec-Driven Mode${NC} - Multi-agent review + worktree isolation"
  echo -e "     ${BLUE}→${NC} Uses spec-workflow for rigorous spec review"
  echo ""
  echo -e "  ${GREEN}5)${NC} ${BOLD}Test Only Mode${NC} - Run tests phase exclusively"
  echo -e "     ${BLUE}→${NC} Uses /swift-testing for guided test creation and execution"
  echo ""
  echo -e "  ${YELLOW}0)${NC} Exit"
  echo ""
}

# Display execution mode confirmation
confirm_mode() {
  local mode="$1"
  local feature_name="$2"

  echo ""
  case "$mode" in
    1)
      echo -e "${BOLD}📋 Full Workflow Mode${NC}"
      echo "  • Validates existing files"
      echo "  • Generates missing PRD/TechSpec/Tasks"
      echo "  • Executes all 4 phases"
      ;;
    2)
      echo -e "${BOLD}⚡ Execute Tasks Only Mode${NC}"
      echo "  • Skips file generation"
      echo "  • Requires existing PRD/TechSpec/Tasks"
      echo "  • Goes directly to implementation"
      ;;
    3)
      echo -e "${BOLD}🔁 Ralph Loop Mode${NC}"
      echo "  • Autonomous continuous execution"
      echo "  • Self-correcting with ralph-claude-code"
      echo "  • Runs until completion or manual stop"
      ;;
    4)
      echo -e "${BOLD}🔬 Spec-Driven Mode${NC}"
      echo "  • Multi-agent review of specifications"
      echo "  • Isolated worktree for safe development"
      echo "  • Converts spec to PRD/TechSpec/Tasks format"
      echo "  • Then executes standard FM phases 3-4"
      ;;
    5)
      echo -e "${BOLD}🧪 Test Only Mode${NC}"
      echo "  • Runs only the test phase (Phase 3)"
      echo "  • Uses /swift-testing skill for guided test creation"
      echo "  • Validates existing implementation with tests"
      echo "  • Skips generation, planning, and implementation"
      ;;
  esac
  echo ""
}

# Check if files exist for tasks-only mode
validate_tasks_only_mode() {
  local feature_name="$1"
  local feature_path="${DOCS_PATH}/prd-${feature_name}"

  local missing=()

  [[ ! -f "${feature_path}/prd.md" ]] && missing+=("prd.md")
  [[ ! -f "${feature_path}/techspec.md" ]] && missing+=("techspec.md")
  [[ ! -f "${feature_path}/tasks.md" ]] && missing+=("tasks.md")

  if [[ ${#missing[@]} -gt 0 ]]; then
    error "Tasks-only mode requires all files to exist"
    echo ""
    echo "Missing files:"
    for file in "${missing[@]}"; do
      echo "  • ${file}"
    done
    echo ""
    echo "Please use 'Full Workflow' mode (option 1) to generate missing files."
    return 1
  fi

  return 0
}

# Interactive menu selection
select_execution_mode() {
  local feature_name="$1"
  local selected_mode=""

  # Check if TTY is available
  if ! check_tty_available; then
    if [[ "${FM_CLI_ENVIRONMENT:-CLAUDE}" == "GEMINI" ]]; then
      # For Gemini, output a JSON payload for the `ask_user` tool
      cat <<-JSON
{
  "request": "ask_user",
  "details": {
    "header": "Execution Mode",
    "question": "Please select the execution mode for the '${feature_name}' feature.",
    "options": [
      { "label": "Full Workflow", "description": "Default: Generate missing PRD/Spec/Tasks, then execute all phases." },
      { "label": "Tasks Only", "description": "Execute tasks from existing PRD/Spec/Tasks files." },
      { "label": "Spec-Driven", "description": "Use a multi-agent process for spec review and implementation." },
      { "label": "Test Only", "description": "Run the testing and validation phase exclusively." }
    ]
  }
}
JSON
    else
      # For Claude, output the original simple marker for the agent to detect
      echo "INTERACTIVE_MODE_REQUESTED"
      echo "FEATURE_NAME=${feature_name}"
    fi
    exit 100
  fi

  while true; do
    clear
    banner
    show_main_menu "$feature_name"

    read -p "Select option [0-5]: " selected_mode

    case "$selected_mode" in
      1)
        confirm_mode 1 "$feature_name"
        if ask_yes_no "Proceed with Full Workflow mode?"; then
          export EXECUTION_MODE="full"
          return 0
        fi
        ;;
      2)
        if validate_tasks_only_mode "$feature_name"; then
          confirm_mode 2 "$feature_name"
          if ask_yes_no "Proceed with Tasks Only mode?"; then
            export EXECUTION_MODE="tasks-only"
            return 0
          fi
        fi
        read -p "Press Enter to continue..."
        ;;
      3)
        # Placeholder for ralph check
        confirm_mode 3 "$feature_name"
        if ask_yes_no "Proceed with Ralph Loop mode?"; then
          export EXECUTION_MODE="ralph-loop"
          return 0
        fi
        ;;
      4)
        # Placeholder for spec-driven check
        confirm_mode 4 "$feature_name"
        if ask_yes_no "Proceed with Spec-Driven mode?"; then
          export EXECUTION_MODE="spec-driven"
          return 0
        fi
        ;;
      5)
        confirm_mode 5 "$feature_name"
        if ask_yes_no "Proceed with Test Only mode?"; then
          export EXECUTION_MODE="test-only"
          return 0
        fi
        ;;
      0)
        echo ""
        info "Exiting feature-marker"
        exit 0
        ;;
      *)
        error "Invalid option. Please select 0-5."
        sleep 1
        ;;
    esac
  done
}

# Export execution mode status
get_execution_mode() {
  echo "${EXECUTION_MODE:-full}"
}

# Check if mode is tasks-only
is_tasks_only_mode() {
  [[ "${EXECUTION_MODE:-full}" == "tasks-only" ]]
}

# Check if mode is ralph-loop
is_ralph_loop_mode() {
  [[ "${EXECUTION_MODE:-full}" == "ralph-loop" ]]
}

# Check if mode is full workflow
is_full_workflow_mode() {
  [[ "${EXECUTION_MODE:-full}" == "full" ]]
}

# Check if mode is spec-driven
is_spec_driven_mode() {
  [[ "${EXECUTION_MODE:-full}" == "spec-driven" ]]
}

# Check if mode is test-only
is_test_only_mode() {
  [[ "${EXECUTION_MODE:-full}" == "test-only" ]]
}
