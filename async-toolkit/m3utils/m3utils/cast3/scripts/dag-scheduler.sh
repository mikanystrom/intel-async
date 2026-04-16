#!/bin/bash
#
# dag-scheduler.sh — DAG-based task scheduler for AI agents
#
# Reads a task DAG file, dispatches tasks to agents in dependency
# order, verifies each task's output, re-dispatches on failure.
#
# Usage:
#   bash scripts/dag-scheduler.sh <dag-file> [--dry-run] [--max-retries N]
#
# DAG file format: YAML-like, one task per block:
#
#   task: task-name
#   agent: a|b|c|d
#   depends: [dep1, dep2]        # empty [] for no deps
#   prompt: |
#     Multi-line prompt text
#     for the agent...
#   verify:
#     - run: "shell command"     # must exit 0
#     - grep: "pattern" file     # must find pattern
#     - no-grep: "pattern" file  # must NOT find pattern
#     - lake-build: Cast3Proofs  # lake build must succeed
#     - zero-sorry: file.lean    # no sorry in file
#   max_retries: 3               # optional, default 2
#
# The scheduler:
#   1. Parses the DAG
#   2. Finds tasks with all deps satisfied
#   3. Checks if the assigned agent is idle
#   4. Dispatches the task (sends prompt via tmux)
#   5. Waits for the agent to commit
#   6. Runs the verify checks
#   7. If pass: marks task complete
#   8. If fail: re-dispatches with failure feedback
#

set -euo pipefail

DAG_FILE="${1:-}"
DRY_RUN="${2:-}"
MAX_RETRIES="${3:-2}"

if [ -z "$DAG_FILE" ]; then
    echo "Usage: bash scripts/dag-scheduler.sh <dag-file> [--dry-run] [--max-retries N]"
    exit 1
fi

if [ "$DRY_RUN" = "--dry-run" ]; then
    DRY_RUN=true
else
    DRY_RUN=false
fi

if [ "$MAX_RETRIES" = "--max-retries" ]; then
    MAX_RETRIES="${4:-2}"
fi

# --- State tracking ---
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STATE_DIR="/tmp/dag-scheduler-$$"
mkdir -p "$STATE_DIR"

CAST3_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AGENT_REPO="/Users/cast3dev/repo"
LEAN_DIR="$CAST3_ROOT/formal"

log() {
    echo "[$(date '+%H:%M:%S')] $*"
}

# --- DAG parser ---
# Produces one file per task in $STATE_DIR/tasks/
#
# Each task becomes a JSON file with fields: name, agent, depends, prompt,
# verify, max_retries, status, retries, last_commit.  We use awk to split
# the DAG into per-task bodies, then jq to assemble each JSON object.
parse_dag() {
    local dag_file="$1"
    mkdir -p "$STATE_DIR/tasks"
    local bodies_dir="$STATE_DIR/_bodies"
    mkdir -p "$bodies_dir"
    rm -f "$bodies_dir"/*

    # Split the DAG on "^task:" lines.  awk emits one file per task
    # containing the task name on the first line and the body after.
    awk -v dir="$bodies_dir" '
        /^task:/ {
            close(out);
            n = $0; sub(/^task:[[:space:]]*/, "", n);
            out = dir "/" n ".body";
            print n > out;
            next;
        }
        out { print > out; }
    ' "$dag_file"

    local body name agent deps_str prompt_file verify_file max_retries_val
    for body in "$bodies_dir"/*.body; do
        name=$(head -1 "$body")
        agent=$(awk -F: '$1 ~ /^[[:space:]]*agent[[:space:]]*$/ { sub(/^[[:space:]]*/, "", $2); sub(/[[:space:]]*$/, "", $2); print $2; exit }' "$body")

        # depends: [a, b, c] -> "a b c"
        deps_str=$(awk -F: '$1 ~ /^[[:space:]]*depends[[:space:]]*$/ { sub(/^[[:space:]]*/, "", $2); sub(/[[:space:]]*$/, "", $2); gsub(/[][]/, "", $2); print $2; exit }' "$body")

        max_retries_val=$(awk -F: '$1 ~ /^[[:space:]]*max_retries[[:space:]]*$/ { sub(/^[[:space:]]*/, "", $2); sub(/[[:space:]]*$/, "", $2); print $2; exit }' "$body")
        [ -z "$max_retries_val" ] && max_retries_val=$MAX_RETRIES

        # prompt: multi-line indented block following "prompt:"
        prompt_file="$bodies_dir/${name}.prompt"
        awk '
            /^[[:space:]]*prompt[[:space:]]*:/ { in_prompt = 1; next }
            in_prompt {
                if (/^[[:space:]]*verify[[:space:]]*:/ || /^[[:space:]]*agent[[:space:]]*:/ ||
                    /^[[:space:]]*depends[[:space:]]*:/ || /^[[:space:]]*max_retries[[:space:]]*:/) {
                    exit
                }
                # Strip one level of indentation (4 spaces or a tab)
                sub(/^    /, ""); sub(/^\t/, "");
                print
            }
        ' "$body" > "$prompt_file"

        # verify: list of "- check" lines following "verify:"
        verify_file="$bodies_dir/${name}.verify"
        awk '
            /^[[:space:]]*verify[[:space:]]*:/ { in_verify = 1; next }
            in_verify {
                if (/^[^[:space:]-]/) exit
                line = $0
                sub(/^[[:space:]]*-[[:space:]]*/, "", line)
                if (line != "") print line
            }
        ' "$body" > "$verify_file"

        # Build deps JSON array
        local deps_json="[]"
        if [ -n "$deps_str" ]; then
            deps_json=$(echo "$deps_str" | awk -F, '
                { for (i = 1; i <= NF; i++) {
                    gsub(/^[[:space:]]+|[[:space:]]+$/, "", $i)
                    if ($i != "") a[++n] = $i
                  }
                }
                END {
                    printf "["
                    for (i = 1; i <= n; i++) printf "%s\"%s\"", (i > 1 ? "," : ""), a[i]
                    printf "]"
                }')
        fi

        # Assemble JSON via jq using --slurpfile for the prompt/verify contents.
        jq -n \
            --arg name "$name" \
            --arg agent "$agent" \
            --argjson depends "$deps_json" \
            --rawfile prompt "$prompt_file" \
            --rawfile verify_raw "$verify_file" \
            --argjson max_retries "$max_retries_val" \
            '{
                name: $name,
                agent: $agent,
                depends: $depends,
                prompt: ($prompt | sub("\\s+$"; "")),
                verify: ($verify_raw | split("\n") | map(select(length > 0))),
                max_retries: $max_retries,
                status: "pending",
                retries: 0,
                last_commit: ""
            }' > "$STATE_DIR/tasks/${name}.json"

        echo "Parsed task: $name (agent=$agent, deps=$deps_str)"
    done
}

# --- Task state helpers (all use jq) ---
get_task_field() {
    local task="$1" field="$2"
    # Fields may be scalar or array; stringify arrays for shell iteration.
    jq -r --arg f "$field" '
        if has($f) then (.[$f] | if type == "array" then join(" ") else (. // "") end)
        else "" end
    ' "$STATE_DIR/tasks/$task.json"
}

set_task_field() {
    local task="$1" field="$2" value="$3"
    local tmp="$STATE_DIR/tasks/$task.json.tmp"
    jq --arg f "$field" --arg v "$value" '.[$f] = $v' \
       "$STATE_DIR/tasks/$task.json" > "$tmp" && mv "$tmp" "$STATE_DIR/tasks/$task.json"
}

increment_retries() {
    local task="$1"
    local tmp="$STATE_DIR/tasks/$task.json.tmp"
    jq '.retries = ((.retries // 0) + 1)' \
       "$STATE_DIR/tasks/$task.json" > "$tmp" && mv "$tmp" "$STATE_DIR/tasks/$task.json"
}

get_task_list() {
    ls "$STATE_DIR/tasks/" | sed 's/.json//'
}

# --- Agent interaction ---
agent_is_idle() {
    local agent="$1"
    local session="agent-${agent}"
    if ! tmux has-session -t "$session" 2>/dev/null; then
        return 1
    fi
    # Check if the last line has the ❯ prompt
    tmux capture-pane -t "$session" -p | tail -3 | grep -q "❯"
}

get_agent_last_commit() {
    local agent="$1"
    git fetch cast3dev 2>/dev/null
    git log "cast3dev/cast3-agent-${agent}" --oneline -1 2>/dev/null | awk '{print $1}'
}

send_to_agent() {
    local agent="$1"
    local prompt="$2"
    local session="agent-${agent}"

    # Write prompt to temp file and paste it
    local tmpfile="$STATE_DIR/prompt-${agent}.txt"
    echo "$prompt" > "$tmpfile"
    tmux load-buffer "$tmpfile"
    tmux paste-buffer -t "$session"
    tmux send-keys -t "$session" Enter
}

# --- Verification ---
run_verify() {
    local task="$1"
    local checks
    checks=$(jq -r '.verify[]? // empty' "$STATE_DIR/tasks/$task.json")

    if [ -z "$checks" ]; then
        log "  No verify checks for $task — auto-pass"
        return 0
    fi

    local failures=""
    while IFS= read -r check; do
        local check_type="${check%%:*}"
        local check_arg="${check#*: }"

        case "$check_type" in
            run)
                log "  Verify (run): $check_arg"
                if ! eval "$check_arg" > "$STATE_DIR/verify-output-${task}.txt" 2>&1; then
                    failures="$failures\nFAIL: $check_arg (exit code $?)"
                    failures="$failures\n$(tail -5 "$STATE_DIR/verify-output-${task}.txt")"
                fi
                ;;
            grep)
                local pattern="${check_arg%% *}"
                local file="${check_arg#* }"
                log "  Verify (grep): '$pattern' in $file"
                if ! grep -q "$pattern" "$file" 2>/dev/null; then
                    failures="$failures\nFAIL: pattern '$pattern' not found in $file"
                fi
                ;;
            no-grep)
                local pattern="${check_arg%% *}"
                local file="${check_arg#* }"
                log "  Verify (no-grep): '$pattern' NOT in $file"
                if grep -qw "$pattern" "$file" 2>/dev/null; then
                    failures="$failures\nFAIL: pattern '$pattern' found in $file (should not be there)"
                fi
                ;;
            lake-build)
                log "  Verify (lake-build): $check_arg"
                if ! (cd "$LEAN_DIR" && lake build "$check_arg") > "$STATE_DIR/lake-output-${task}.txt" 2>&1; then
                    failures="$failures\nFAIL: lake build $check_arg failed"
                    failures="$failures\n$(tail -10 "$STATE_DIR/lake-output-${task}.txt")"
                fi
                ;;
            zero-sorry)
                log "  Verify (zero-sorry): $check_arg"
                local sorry_count
                sorry_count=$(grep -cw "sorry" "$check_arg" 2>/dev/null || echo 0)
                # Subtract comment-only occurrences
                local code_sorry
                code_sorry=$(grep -w "sorry" "$check_arg" 2>/dev/null | grep -v "^\s*--\|^\s*/\-\|not sorry\|no sorry\|zero sorry" | wc -l | tr -d ' ')
                if [ "$code_sorry" -gt 0 ]; then
                    failures="$failures\nFAIL: $code_sorry sorry markers found in $check_arg"
                fi
                ;;
            *)
                log "  Unknown verify type: $check_type"
                ;;
        esac
    done <<< "$checks"

    if [ -n "$failures" ]; then
        echo -e "$failures" > "$STATE_DIR/failures-${task}.txt"
        return 1
    fi
    return 0
}

# --- Main scheduler loop ---
schedule() {
    log "=== DAG Scheduler Started ==="
    log "DAG file: $DAG_FILE"
    log "State dir: $STATE_DIR"
    log ""

    # Parse the DAG
    parse_dag "$DAG_FILE"
    echo ""

    local all_done=false

    while ! $all_done; do
        all_done=true

        for task in $(get_task_list); do
            local status
            status=$(get_task_field "$task" "status")

            case "$status" in
                complete|failed)
                    continue
                    ;;

                pending)
                    all_done=false
                    # Check dependencies
                    local deps_met=true
                    local deps
                    deps=$(jq -r '(.depends // []) | join(" ")' "$STATE_DIR/tasks/$task.json")

                    for dep in $deps; do
                        if [ -z "$dep" ]; then continue; fi
                        local dep_status
                        dep_status=$(get_task_field "$dep" "status")
                        if [ "$dep_status" != "complete" ]; then
                            deps_met=false
                            break
                        fi
                    done

                    if ! $deps_met; then
                        continue
                    fi

                    # Dependencies met — try to dispatch
                    local agent
                    agent=$(get_task_field "$task" "agent")

                    if agent_is_idle "$agent"; then
                        local prompt
                        prompt=$(jq -r '.prompt' "$STATE_DIR/tasks/$task.json")

                        # Prepend git merge
                        local full_prompt="git fetch origin && git checkout cast3-agent-${agent} && git merge origin/csp-decomposition

$prompt"

                        log ">>> Dispatching '$task' to Agent ${agent^^}"

                        if $DRY_RUN; then
                            log "  [DRY RUN] Would send prompt (${#full_prompt} chars)"
                        else
                            # Record the commit before dispatching
                            local before_commit
                            before_commit=$(get_agent_last_commit "$agent")
                            set_task_field "$task" "last_commit" "$before_commit"

                            send_to_agent "$agent" "$full_prompt"
                        fi

                        set_task_field "$task" "status" "running"
                    fi
                    ;;

                running)
                    all_done=false
                    local agent
                    agent=$(get_task_field "$task" "agent")

                    # Check if agent has made a new commit
                    local current_commit
                    current_commit=$(get_agent_last_commit "$agent")
                    local last_commit
                    last_commit=$(get_task_field "$task" "last_commit")

                    if [ "$current_commit" != "$last_commit" ] && [ -n "$current_commit" ]; then
                        log "<<< Agent ${agent^^} committed for '$task': $current_commit"

                        # Merge the agent's work so verify can see it
                        if ! $DRY_RUN; then
                            git merge "cast3dev/cast3-agent-${agent}" --no-edit > /dev/null 2>&1 || true
                        fi

                        # Run verification
                        log "  Running verification for '$task'..."
                        if run_verify "$task"; then
                            log "  ✓ VERIFIED: '$task'"
                            set_task_field "$task" "status" "complete"
                        else
                            local retries
                            retries=$(get_task_field "$task" "retries")
                            local max
                            max=$(get_task_field "$task" "max_retries")

                            increment_retries "$task"
                            retries=$((retries + 1))

                            if [ "$retries" -ge "$max" ]; then
                                log "  ✗ FAILED (max retries): '$task'"
                                set_task_field "$task" "status" "failed"
                                cat "$STATE_DIR/failures-${task}.txt" 2>/dev/null
                            else
                                log "  ✗ VERIFY FAILED (retry $retries/$max): '$task'"
                                cat "$STATE_DIR/failures-${task}.txt" 2>/dev/null

                                # Re-dispatch with failure feedback
                                local failures
                                failures=$(cat "$STATE_DIR/failures-${task}.txt" 2>/dev/null)
                                local retry_prompt="Your previous attempt for task '$task' failed verification:

$failures

Fix the issues and commit again on cast3-agent-${agent}."

                                set_task_field "$task" "status" "pending"
                                set_task_field "$task" "last_commit" "$current_commit"

                                if ! $DRY_RUN; then
                                    # Wait for agent to be idle, then re-dispatch
                                    log "  Waiting to re-dispatch..."
                                fi
                            fi
                        fi
                    fi
                    ;;
            esac
        done

        if ! $all_done; then
            sleep 15
        fi
    done

    # --- Final report ---
    log ""
    log "=== DAG Execution Complete ==="
    echo ""
    printf "%-30s %-10s %-10s\n" "TASK" "STATUS" "AGENT"
    printf "%-30s %-10s %-10s\n" "----" "------" "-----"
    for task in $(get_task_list); do
        local status agent
        status=$(get_task_field "$task" "status")
        agent=$(get_task_field "$task" "agent")
        local icon="?"
        case "$status" in
            complete) icon="✓" ;;
            failed) icon="✗" ;;
            pending) icon="⏳" ;;
            running) icon="⏳" ;;
        esac
        printf "%-30s %-10s %-10s\n" "$task" "$icon $status" "${agent^^}"
    done

    # Exit with failure if any task failed
    for task in $(get_task_list); do
        if [ "$(get_task_field "$task" "status")" = "failed" ]; then
            exit 1
        fi
    done
}

# --- Entry point ---
schedule
