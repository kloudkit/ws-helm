#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CHART_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_SCHEMA="$SCRIPT_DIR/env.schema.json"

if [[ ! -f "$ENV_SCHEMA" ]]; then
  echo "ERROR: $ENV_SCHEMA not found" >&2
  exit 1
fi

if ! command -v jq &>/dev/null; then
  echo "ERROR: jq is required but not found" >&2
  exit 1
fi

values_file="$CHART_DIR/values.yaml"
tmp_values=$(mktemp)
trap 'rm -f "$tmp_values"' EXIT

{
  sed -n '1,/# @generated:begin/p' "$values_file"
  jq -r -L "$SCRIPT_DIR" 'include "config"; config_values' "$ENV_SCHEMA"
  echo ""
  sed -n '/# @generated:end/,$p' "$values_file"
} > "$tmp_values"
mv "$tmp_values" "$values_file"
echo "Updated $values_file"

jq -L "$SCRIPT_DIR" --slurpfile env "$ENV_SCHEMA" -n -f "$SCRIPT_DIR/schema.jq" > "$CHART_DIR/values.schema.json"
echo "Generated $CHART_DIR/values.schema.json"
