#!/usr/bin/env bash
set -euo pipefail

# =========================
# Settings
# =========================
NTFY_SERVER="https://ntfy.sh"

echo "======================================"
echo " Codex ntfy hook installer"
echo "======================================"
echo

read -rp "Enter your ntfy topic: " TOPIC

if [ -z "$TOPIC" ]; then
  echo "❌ Topic must not be empty."
  exit 1
fi

CODEX_DIR="$HOME/.codex"
HOOK_DIR="$CODEX_DIR/hooks"
CONFIG="$CODEX_DIR/config.toml"

mkdir -p "$HOOK_DIR"

echo "📁 Installing to: $HOOK_DIR"

# =========================
# STOP HOOK
# =========================
cat > "$HOOK_DIR/ntfy-stop.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail

NTFY_SERVER="$NTFY_SERVER"
TOPIC="$TOPIC"

curl -s \\
  -H "Title: Codex finished" \\
  -H "Priority: 4" \\
  -H "Tags: white_check_mark" \\
  -d "Codex finished on \$(hostname) at \$(date)" \\
  "\${NTFY_SERVER}/\${TOPIC}" >/dev/null 2>&1 || true

printf '{"continue": true}\\n'
EOF

# =========================
# PERMISSION HOOK
# =========================
cat > "$HOOK_DIR/ntfy-permission.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail

NTFY_SERVER="$NTFY_SERVER"
TOPIC="$TOPIC"
INPUT="\$(cat)"

if command -v jq >/dev/null 2>&1; then
  TOOL="\$(echo "\$INPUT" | jq -r '.tool_name // "unknown"')"
  CMD="\$(echo "\$INPUT" | jq -r '.tool_input.command // .tool_input // "no command"')"
else
  TOOL="unknown"
  CMD="\$INPUT"
fi

curl -s \\
  -H "Title: Codex needs permission" \\
  -H "Priority: 5" \\
  -H "Tags: warning" \\
  -d "Codex needs approval on \$(hostname)

Tool: \${TOOL}

Command:
\${CMD}" \\
  "\${NTFY_SERVER}/\${TOPIC}" >/dev/null 2>&1 || true

printf '{}\\n'
EOF

chmod +x "$HOOK_DIR"/*.sh

# =========================
# CONFIG
# =========================
touch "$CONFIG"

# Ensure codex hooks are enabled without creating duplicate [features] tables
if ! grep -Eq '^[[:space:]]*codex_hooks[[:space:]]*=' "$CONFIG"; then
  if grep -Eq '^[[:space:]]*\[features\][[:space:]]*$' "$CONFIG"; then
    TMP_CONFIG="$(mktemp)"
    awk '
      BEGIN { inserted = 0 }
      /^[[:space:]]*\[features\][[:space:]]*$/ && !inserted {
        print
        print "codex_hooks = true"
        inserted = 1
        next
      }
      { print }
    ' "$CONFIG" > "$TMP_CONFIG"
    mv "$TMP_CONFIG" "$CONFIG"
  else
    cat >> "$CONFIG" <<EOF

[features]
codex_hooks = true
EOF
  fi
fi

# Add Stop hook if missing
if ! grep -q "ntfy-stop.sh" "$CONFIG"; then
  cat >> "$CONFIG" <<EOF

[[hooks.Stop]]
[[hooks.Stop.hooks]]
type = "command"
command = "$HOOK_DIR/ntfy-stop.sh"
timeout = 10
statusMessage = "Sending ntfy completion notification"
EOF
fi

# Add Permission hook if missing
if ! grep -q "ntfy-permission.sh" "$CONFIG"; then
  cat >> "$CONFIG" <<EOF

[[hooks.PermissionRequest]]
matcher = "Bash"

[[hooks.PermissionRequest.hooks]]
type = "command"
command = "$HOOK_DIR/ntfy-permission.sh"
timeout = 10
statusMessage = "Sending ntfy permission notification"
EOF
fi

echo
echo "✅ Installation complete"
echo
echo "📄 Config: $CONFIG"
echo "📦 Hooks:  $HOOK_DIR"
echo "🌐 Server: $NTFY_SERVER"
echo
echo "🔔 Sending test notification..."
"$HOOK_DIR/ntfy-stop.sh"

echo
echo "👉 Restart Codex / reload VS Code"
