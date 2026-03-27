#!/usr/bin/env bash
# ----------------------------------------------------------------------
#  install-copilot.sh  –  Build image, install one wrapper per command,
#                          and support uninstall.
# ----------------------------------------------------------------------
set -euo pipefail

SCRIPT_NAME="$(basename "$0")"
INSTALL_DIR="$HOME/.local/bin"
COPILOT_HOME="$HOME/.ai-agents-container"   # directory that the container writes to
IMAGE_NAME="ai-agents-container"

# ----------------------------------------------------------------------
#  List of commands that will each get a wrapper named "<cmd>-container".
#  Add a new assistant here – the Dockerfile must expose the binary
#  inside the container for it to work.
# ----------------------------------------------------------------------
COMMANDS=(copilot bash)   # ← extend this list as needed

# ----------------------------------------------------------------------
#  Detect the container engine to use
# ----------------------------------------------------------------------
detect_engine() {
  if command -v podman >/dev/null 2>&1; then
    ENGINE=podman
  elif command -v docker >/dev/null 2>&1; then
    ENGINE=docker
  else
    echo "Error: neither podman nor docker found on PATH" >&2
    exit 1
  fi
}

# ----------------------------------------------------------------------
#  Build the image
# ----------------------------------------------------------------------
build_image() {
  echo "Building image '$IMAGE_NAME' with $ENGINE..."
  "$ENGINE" build --tag "$IMAGE_NAME" .
}

# ----------------------------------------------------------------------
#  Write a single wrapper
# ----------------------------------------------------------------------
write_wrapper() {
  local cmd=$1                 # e.g. copilot
  local wrapper_path="$INSTALL_DIR/${cmd}-container"

  cat > "$wrapper_path" <<EOF
#!/usr/bin/env bash
set -euo pipefail

# Directory where the user keeps data – created during install
COPILOT_HOME="$COPILOT_HOME"
IMAGE_NAME="$IMAGE_NAME"

# Detect which engine to use
if command -v podman >/dev/null 2>&1; then
  ENGINE=podman
elif command -v docker >/dev/null 2>&1; then
  ENGINE=docker
else
  echo "Neither podman nor docker available" >&2
  exit 1
fi

# Common run‑time options
OPTS="-it --rm --name copilot-cli"
OPTS="\$OPTS -v .:/project"
OPTS="\$OPTS -v \$COPILOT_HOME:/home/appuser"
OPTS="\$OPTS --cap-drop=ALL --cap-add=CHOWN --tmpfs /tmp --read-only"

# Engine‑specific tweaks
if [[ "\$ENGINE" == "podman" ]]; then
  CONTAINER_UID=\$(podman run --rm \$IMAGE_NAME id -u)
  CONTAINER_GID=\$(podman run --rm \$IMAGE_NAME id -g)
  OPTS="\$OPTS --userns=keep-id:uid=\$CONTAINER_UID,gid=\$CONTAINER_GID"
else
  OPTS="\$OPTS --user \"\$(id -u):\$(id -g)\""
  # If the host runs SELinux in Enforcing mode, tell Docker not to add its own label
  if command -v getenforce 2>/dev/null | grep -qi 'enforcing'; then
    OPTS="\$OPTS --security-opt label=disable"
  fi
fi

# Run the image – prepend the command name as the first argument
"\$ENGINE" run \$OPTS "\$IMAGE_NAME" "$cmd" "\$@"
EOF

  chmod +x "$wrapper_path"
  echo "Installed wrapper: $wrapper_path"
}

# ----------------------------------------------------------------------
#  Install all wrappers
# ----------------------------------------------------------------------
install_wrappers() {
  mkdir -p "$INSTALL_DIR"
  mkdir -p "$COPILOT_HOME"   # ensure data dir exists
  for cmd in "${COMMANDS[@]}"; do
    write_wrapper "$cmd"
  done
}

# ----------------------------------------------------------------------
#  Uninstall everything
# ----------------------------------------------------------------------
uninstall() {
  echo "Removing image '$IMAGE_NAME'..."
  if command -v podman >/dev/null 2>&1; then
    podman rmi "$IMAGE_NAME" || true
  else
    docker rmi "$IMAGE_NAME" || true
  fi

  echo "Removing wrappers..."
  for cmd in "${COMMANDS[@]}"; do
    rm -f "$INSTALL_DIR/${cmd}-container"
  done

  read -p "Delete the data directory $COPILOT_HOME? [y/N] " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "$COPILOT_HOME"
    echo "Deleted $COPILOT_HOME"
  else
    echo "Keeping $COPILOT_HOME"
  fi
}

# ----------------------------------------------------------------------
#  Help text
# ----------------------------------------------------------------------
usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [options]

Options:
  -i, --install      Build the image and install a wrapper for each
                     command listed in COMMANDS
  -u, --uninstall    Remove the image, wrappers, and optionally the
                     ~/.copilot-container data directory
  -h, --help         Show this help message
EOF
}

# ----------------------------------------------------------------------
#  Main
# ----------------------------------------------------------------------
if [[ $# -eq 0 ]]; then
  usage
  exit 0
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    -i|--install)
      detect_engine
      build_image
      install_wrappers
      ;;
    -u|--uninstall)
      uninstall
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
  shift
done
