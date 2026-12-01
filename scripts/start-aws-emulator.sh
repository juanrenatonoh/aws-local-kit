#!/usr/bin/env bash
# Levanta AWS Emulator en primer plano (--rm). Ctrl+C = se borra todo.
# Uso: scripts/start-aws-emulator.sh            (solo puerto principal)
#      ENDPOINT_PORTS=20 scripts/start-aws-emulator.sh   (con puertos para bases de datos / WebSocket)
#      NAME=otro-nombre PORT=9300 scripts/start-aws-emulator.sh   (segunda instancia)
set -euo pipefail
. "$(dirname "$0")/config.sh" || exit 1   # PORT, NAME, ENDPOINT_PORTS, MEMORY (ver .env.example)
cd "$KIT_ROOT"

# Construye la imagen si no existe
if ! docker image inspect aws-emulator >/dev/null 2>&1; then
  case "$(uname -m)" in aarch64|arm64) ARCH=aarch64 ;; *) ARCH=x86_64 ;; esac
  docker build --build-arg ARCH="$ARCH" -t aws-emulator docker
fi

mkdir -p "$HOME/.aws/emulator"

EXTRA=()
if [ "$ENDPOINT_PORTS" -gt 0 ]; then
  RANGE="$((PORT+1))-$((PORT+ENDPOINT_PORTS))"
  EXTRA+=(-p "127.0.0.1:$RANGE:$RANGE" -e "EMULATOR_LISTENER_PORT_RANGE=$RANGE")
fi

exec docker run --rm --name "$NAME" --memory="$MEMORY" --memory-swap="$MEMORY" \
  --user "$(id -u):$(id -g)" \
  -p "127.0.0.1:$PORT:$PORT" "${EXTRA[@]}" \
  -e HOME="$HOME" -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
  aws-emulator -p "$PORT"
