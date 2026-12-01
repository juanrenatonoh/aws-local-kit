#!/usr/bin/env bash
# Levanta AWS Emulator en primer plano (--rm). Ctrl+C = se borra todo.
# Uso: lib/start-aws-emulator.sh            (solo puerto principal)
#      ENDPOINT_PORTS=20 lib/start-aws-emulator.sh   (con puertos para bases de datos / WebSocket)
#      NAME=otro-nombre PORT=9300 lib/start-aws-emulator.sh   (segunda instancia)
set -euo pipefail
cd "$(dirname "$0")/.."

PORT="${PORT:-9297}"
ENDPOINT_PORTS="${ENDPOINT_PORTS:-0}"
NAME="${NAME:-aws-emulator}"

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

exec docker run --rm --name "$NAME" --memory=2g --memory-swap=2g \
  --user "$(id -u):$(id -g)" \
  -p "127.0.0.1:$PORT:$PORT" "${EXTRA[@]}" \
  -e HOME="$HOME" -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
  aws-emulator -p "$PORT"
