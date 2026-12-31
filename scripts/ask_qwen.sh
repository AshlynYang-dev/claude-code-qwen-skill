#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  ask_qwen.sh <prompt> [options]

Options:
  -f, --file <path>          Attach file content as context (repeatable)
      --system <text>        System instruction
      --model <name>         Model name (default: qwen-max)
      --max-tokens <n>       Max output tokens (default: 8192)
  -o, --output <path>        Output file path
  -h, --help                 Show this help

Environment:
  QWEN_API_KEY               Required. Your Alibaba Qwen API key.
  QWEN_API_URL               API base URL (default: https://dashscope.aliyuncs.com/compatible-mode/v1)

Output (on success):
  output_path=<file>         Path to response markdown
USAGE
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1 && ! command -v "$1.exe" >/dev/null 2>&1; then
    echo "[ERROR] Missing required command: $1" >&2
    exit 1
  fi
}

find_cmd() {
  if command -v "$1" >/dev/null 2>&1; then echo "$1"
  elif command -v "$1.exe" >/dev/null 2>&1; then echo "$1.exe"
  else echo "$1"
  fi
}

# --- Parse arguments ---

prompt_text=""
model="qwen-max"
max_tokens=8192
system_text=""
output_path=""
file_refs=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -f|--file)       file_refs+=("${2:-}"); shift 2 ;;
    --system)        system_text="${2:-}"; shift 2 ;;
    --model)         model="${2:-}"; shift 2 ;;
    --max-tokens)    max_tokens="${2:-}"; shift 2 ;;
    -o|--output)     output_path="${2:-}"; shift 2 ;;
    -h|--help)       usage; exit 0 ;;
    -*)              echo "[ERROR] Unknown option: $1" >&2; usage >&2; exit 1 ;;
    *)               if [[ -z "$prompt_text" ]]; then prompt_text="$1"; shift; else echo "[ERROR] Unexpected argument: $1" >&2; usage >&2; exit 1; fi ;;
  esac
done

# Auto-load credentials from skill .config if not already set
_skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -z "${QWEN_API_KEY:-}" && -f "$_skill_dir/.config" ]]; then
  # shellcheck source=/dev/null
  source "$_skill_dir/.config"
fi

require_cmd curl
require_cmd jq

JQ="$(find_cmd jq)"
CURL="$(find_cmd curl)"

# --- Validate inputs ---

if [[ -z "${QWEN_API_KEY:-}" ]]; then
  echo "[ERROR] QWEN_API_KEY environment variable is not set." >&2
  exit 1
fi

if [[ -z "$prompt_text" && ! -t 0 ]]; then
  prompt_text="$(cat)"
fi

if [[ -z "$prompt_text" ]]; then
  echo "[ERROR] Prompt text is empty. Pass a positional arg or stdin." >&2
  exit 1
fi

if [[ ! "$max_tokens" =~ ^[1-9][0-9]*$ ]]; then
  echo "[ERROR] --max-tokens must be a positive integer, got: '$max_tokens'" >&2
  exit 1
fi

# --- Prepare output path ---

if [[ -z "$output_path" ]]; then
  timestamp="$(date -u +"%Y%m%d-%H%M%S")"
  skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  output_path="$skill_dir/.runtime/${timestamp}.md"
fi
mkdir -p "$(dirname "$output_path")"

# --- Build file context ---

file_context=""
if (( ${#file_refs[@]} > 0 )); then
  for ref in "${file_refs[@]}"; do
    if [[ -f "$ref" ]]; then
      file_context+=$'\n\n--- File: '"$ref"$' ---\n'
      file_context+="$(cat "$ref")"
    else
      file_context+=$'\n\n--- File: '"$ref"$' (not found) ---\n'
    fi
  done
fi

full_prompt="$prompt_text"
if [[ -n "$file_context" ]]; then
  full_prompt+="$file_context"
fi

# --- Build JSON request body ---

api_base="${QWEN_API_URL:-https://dashscope.aliyuncs.com/compatible-mode/v1}"

json_body=$($JQ -n \
  --arg model "$model" \
  --arg prompt "$full_prompt" \
  --arg system "$system_text" \
  --argjson max_tokens "$max_tokens" \
  '{
    "model": $model,
    "max_tokens": $max_tokens,
    "messages": (
      if $system != "" then
        [
          {"role": "system", "content": $system},
          {"role": "user", "content": $prompt}
        ]
      else
        [{"role": "user", "content": $prompt}]
      end
    )
  }')

# --- Call Qwen API ---
# Dashscope is a Chinese domestic service — bypass any system proxy
unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy

tmp_body=$(mktemp)
echo "$json_body" > "$tmp_body"

response=$($CURL -s -w "\n%{http_code}" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${QWEN_API_KEY}" \
  -d "@${tmp_body}" \
  "${api_base}/chat/completions" 2>&1)

rm -f "$tmp_body"

http_code=$(echo "$response" | tail -1)
body=$(echo "$response" | sed '$d')

if [[ "$http_code" != "200" ]]; then
  echo "[ERROR] Qwen API returned HTTP $http_code" >&2
  error_msg=$(echo "$body" | $JQ -r '.error.message // empty' 2>/dev/null)
  if [[ -n "$error_msg" ]]; then
    echo "[ERROR] $error_msg" >&2
  else
    echo "$body" >&2
  fi
  exit 1
fi

# --- Extract response text ---

result_text=$(echo "$body" | $JQ -r '.choices[0].message.content // empty' 2>/dev/null)

if [[ -z "$result_text" || "$result_text" == "null" ]]; then
  echo "[ERROR] No text in Qwen response" >&2
  echo "$body" >&2
  exit 1
fi

echo "$result_text" > "$output_path"

# --- Output results ---

echo "output_path=$output_path"
