---
name: feature-marker
description: Platform-agnostic workflow automation with checkpoints for Gemini.
host_capabilities: [gemini]
---

# feature-marker (for Gemini)

Automates feature development with a 5-phase workflow, tailored for the Gemini CLI environment. This skill collaborates with the Gemini agent by issuing JSON requests to perform actions like asking the user questions or invoking other skills.

## Agent Communication Protocol

This skill communicates with the Gemini agent by exiting with special codes and printing a JSON payload to stdout. The agent must interpret these requests and act accordingly.

### Request: Ask User (Exit Code 100)

When the skill needs to ask the user a question (e.g., to select an execution mode), it will exit with code `100` and output a JSON object. The agent should use this to call the `ask_user` tool.

*   **Example Payload:**
    ```json
    {
      "request": "ask_user",
      "details": {
        "header": "Execution Mode",
        "question": "Please select an execution mode.",
        "options": [
          { "label": "Full Workflow", "description": "..." }
        ]
      }
    }
    ```

### Request: Invoke Skill (Exit Code 101)

When the skill needs a dependency to be met (e.g., a missing `prd.md` file), it will exit with code `101` and output a JSON object.

**CRITICAL Instructions for the Gemini Agent:** 
1. This is a direct command to you. 
2. You **MUST NOT** generate the requested content (PRD, Spec, etc.) using your general knowledge.
3. You **MUST** use the `activate_skill` tool, passing the `name` provided in the JSON payload (e.g., `create-prd`).
4. Once the skill is activated, you must follow its specific specialized instructions to complete the task.
5. After the task is completed by the sub-skill, you should then automatically re-run the `/feature-marker` skill to continue the workflow.

*   **Example Payload:**
    ```json
    {
      "request": "invoke_skill",
      "details": {
        "name": "create-prd",
        "feature_slug": "gemini-support-in-tui"
      }
    }
    ```

## Usage

`/feature-marker <feature-slug>`

## Prerequisites: Dependency Skills

This skill orchestrates other skills. For full functionality, the following skills must be available to the Gemini environment:

-   `/create-prd`: Creates a Product Requirements Document.
-   `/generate-spec`: Generates a technical specification from a PRD.
-   `/generate-tasks`: Breaks down a feature spec into implementable tasks.

## Auto-Installed Dependencies

This skill automatically installs its own internal dependencies to ensure a smooth workflow.

### Commit Skill

-   **What it does**: Provides a professional commit workflow.
-   **Installation**: The first time `feature-marker` runs in a Gemini environment, it will automatically install its bundled `/commit` skill into your `~/.gemini/skills/` directory.

## Project Structure

**State Directory** (for checkpoints & progress):
```
.gemini/feature-state/{feature-name}/
├── checkpoint.json
...
```

## Behavior

When invoked, the skill:

1.  **Detects Environment**: Determines if it is running in a `claude` or `gemini` environment to enable the correct behaviors.
2.  **Validates Inputs**: Checks if the required files exist in `./tasks/prd-{feature-slug}/`.
3.  **Requests Agent Action**: If files are missing, it **sends a JSON request** to the agent to invoke the appropriate dependency (e.g., `create-prd`).
4.  **Auto-installs Commit Skill**: It ensures the `/commit` skill is installed, bundling its own version if needed.
5.  **Execute Workflow**: You, the agent, drive the remaining phases by performing tasks and re-running the skill to check progress.
6.  **Persists State**: Saves checkpoints to the `.gemini/feature-state/` directory.
