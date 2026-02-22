#!/usr/bin/env bash
# dependency-installer.sh - Manages skills and commands installation
set -euo pipefail

# This script relies on SCRIPT_DIR and FM_CLI_ENVIRONMENT being set by the main entrypoint.

# --- Dynamic Path Helpers ---
get_skills_dir() {
  if [[ "${FM_CLI_ENVIRONMENT:-CLAUDE}" == "GEMINI" ]]; then
    echo "${HOME}/.gemini/skills"
  else
    echo "${HOME}/.claude/skills"
  fi
}

get_commands_dir() {
  if [[ "${FM_CLI_ENVIRONMENT:-CLAUDE}" == "GEMINI" ]]; then
    # Gemini doesn't have a global commands dir. 
    # Return internal commands dir for consistency if needed.
    echo "${SCRIPT_DIR}/commands" 
  else
    echo "${HOME}/.claude/commands"
  fi
}

# --- Dependency Ensurance Functions ---

# Check if product-manager skill exists, install if missing
ensure_product_manager_skill() {
  local skills_dir
  skills_dir="$(get_skills_dir)"
  local skill_path="${skills_dir}/product-manager/SKILL.md"

  if [[ -f "${skill_path}" ]]; then
    echo "✓ product-manager skill already installed"
    return 0
  fi

  echo "⚙️  Installing product-manager skill..."

  if command -v npx &> /dev/null; then
    local target_option=""
    if [[ "${FM_CLI_ENVIRONMENT:-CLAUDE}" == "GEMINI" ]]; then
        target_option="--target-dir ${skills_dir}"
    fi

    if npx skills add https://github.com/aj-geddes/claude-code-bmad-skills --skill product-manager ${target_option}; then
      echo "✓ product-manager skill installed successfully"
      return 0
    else
      echo "⚠️  Failed to install product-manager skill via npx" >&2
      return 1
    fi
  else
    echo "⚠️  npx not found. Cannot auto-install product-manager skill" >&2
    return 1
  fi
}

# Check if commit command/skill exists, install if missing
ensure_commit_command() {
  if [[ "${FM_CLI_ENVIRONMENT:-CLAUDE}" == "GEMINI" ]]; then
    local skill_dir
    skill_dir="$(get_skills_dir)/commit"
    if [[ -d "${skill_dir}" ]]; then
      echo "✓ commit skill already installed"
      return 0
    fi
    
    echo "⚙️  Installing commit skill for Gemini..."
    local bundled_skill_path="${SCRIPT_DIR}/resources/commit_skill"
    if [[ -d "${bundled_skill_path}" ]]; then
      mkdir -p "$(get_skills_dir)"
      cp -r "${bundled_skill_path}" "$(get_skills_dir)/"
      echo "✓ commit skill installed successfully"
      return 0
    else
      echo "⚠️  Bundled commit_skill not found at ${bundled_skill_path}" >&2
      return 1
    fi

  else
    local user_commands_dir
    user_commands_dir="$(get_commands_dir)"
    local user_commit_path="${user_commands_dir}/commit.md"
    if [[ -f "${user_commit_path}" ]]; then
      echo "✓ commit command already exists"
      return 0
    fi

    echo "⚙️  Installing commit command for Claude..."
    local bundled_commit_path="${SCRIPT_DIR}/resources/commit.md"
    if [[ -f "${bundled_commit_path}" ]]; then
      mkdir -p "${user_commands_dir}"
      cp "${bundled_commit_path}" "${user_commit_path}"
      echo "✓ commit command installed successfully"
      return 0
    else
      echo "⚠️  Bundled commit.md not found at ${bundled_commit_path}" >&2
      return 1
    fi
  fi
}

# Check if spec-workflow skills exist
check_spec_workflow_skills() {
  local skills_dir
  skills_dir="$(get_skills_dir)"
  local required_skills=("spec-orchestrator" "spec-executor")

  for skill in "${required_skills[@]}"; do
    if [[ ! -f "${skills_dir}/${skill}/SKILL.md" ]]; then
      return 1
    fi
  done
  return 0
}

# Install spec-workflow skills from bundled resources
ensure_spec_workflow_skills() {
  local target_dir
  target_dir="$(get_skills_dir)"
  local skills=("idea-explorer" "spec-writer" "spec-orchestrator" "spec-executor" "create-worktree" "spec-workflow-init")
  
  if check_spec_workflow_skills; then
    echo "✓ spec-workflow skills already installed"
    return 0
  fi

  local source_dir="${SCRIPT_DIR}/resources/spec-workflow/skills"
  if [[ ! -d "$source_dir" ]]; then
    echo "⚠️  spec-workflow skills not found in bundled resources at ${source_dir}" >&2
    return 1
  fi

  echo "⚙️  Installing spec-workflow skills from bundled resources..."
  mkdir -p "$target_dir"

  for skill in "${skills[@]}"; do
    if [[ -d "${source_dir}/${skill}" ]]; then
      if [[ ! -d "${target_dir}/${skill}" ]]; then
        if cp -r "${source_dir}/${skill}" "${target_dir}/"; then
          echo "  ✓ Installed: ${skill}"
        fi
      fi
    fi
  done
  echo "✓ spec-workflow skills installation complete"
  return 0
}

# Check all dependencies
check_all_dependencies() {
  local pm_ok=0
  local commit_ok=0

  ensure_product_manager_skill || pm_ok=$?
  ensure_commit_command || commit_ok=$?

  if [[ $pm_ok -eq 0 ]] && [[ $commit_ok -eq 0 ]]; then
    return 0
  else
    return 1
  fi
}

# Check all dependencies including spec-workflow
check_all_dependencies_with_spec_workflow() {
  local base_ok=0
  local spec_ok=0

  check_all_dependencies || base_ok=$?
  ensure_spec_workflow_skills || spec_ok=$?

  if [[ $base_ok -eq 0 ]] && [[ $spec_ok -eq 0 ]]; then
    return 0
  else
    return 1
  fi
}

# Export functions
export -f get_skills_dir
export -f get_commands_dir
export -f ensure_product_manager_skill
export -f ensure_commit_command
export -f check_all_dependencies
export -f check_spec_workflow_skills
export -f ensure_spec_workflow_skills
export -f check_all_dependencies_with_spec_workflow
