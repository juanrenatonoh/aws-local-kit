#!/usr/bin/env bash
# Abre una subshell con el entorno apuntando al AWS Emulator.
# Las variables solo existen dentro de esa subshell: al hacer `exit` desaparecen.
# Uso: scripts/connect-aws-cli.sh            (puerto 9297)
#      scripts/connect-aws-cli.sh --env      (valida y solo imprime las variables, sin abrir shell)
#      PORT=9300 scripts/connect-aws-cli.sh
set -euo pipefail

INSTALL_URL="https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html"
EXPECTED_ACCOUNT="000000000000"
. "$(dirname "$0")/config.sh" || exit 1   # PORT y REGION (ver .env.example)
DIR="$HOME/.aws/emulator/$PORT"

# 1. AWS CLI instalado y v2
if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI no está instalado. Instálalo desde:" >&2
  echo "  $INSTALL_URL   (o ejecuta scripts/install-aws-cli.sh)" >&2
  exit 1
fi
if [[ "$(aws --version 2>&1)" != aws-cli/2.* ]]; then
  echo "Se necesita AWS CLI v2 (tienes: $(aws --version 2>&1 | cut -d' ' -f1))." >&2
  echo "Ejecuta scripts/uninstall-aws-cli.sh y luego scripts/install-aws-cli.sh, o mira: $INSTALL_URL" >&2
  exit 1
fi

# 2. Emulador corriendo (health check real, no solo que exista el archivo)
if [ ! -f "$DIR/ca.pem" ] || ! curl -sf --max-time 3 --cacert "$DIR/ca.pem" "https://127.0.0.1:$PORT/__admin/health" >/dev/null; then
  echo "El emulador no responde en https://127.0.0.1:$PORT." >&2
  echo "¿Está corriendo scripts/start-aws-emulator.sh en otra terminal (mismo PORT=$PORT)?" >&2
  exit 1
fi

# 3. Archivo de entorno temporal (lo usan la verificación y la subshell)
TMPDIR_="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_"' EXIT
ENVF="$TMPDIR_/env.sh"
RC="$TMPDIR_/rc.sh"

cat > "$ENVF" <<ENVEOF
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
export AWS_ENDPOINT_URL=https://127.0.0.1:$PORT
export AWS_SHARED_CREDENTIALS_FILE=$DIR/emulator_credentials
export AWS_CONFIG_FILE=$DIR/config
export AWS_CA_BUNDLE=$DIR/ca.pem
export NODE_EXTRA_CA_CERTS=$DIR/ca.pem
export SSL_CERT_FILE=$DIR/ca.pem
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=$REGION
export AWS_DEFAULT_REGION=$REGION
export AWS_DEFAULT_OUTPUT=json
export AWS_PAGER=""
ENVEOF

# 4. Verificar que de verdad hablamos con el emulador y no con AWS real
ACCOUNT="$(bash -c ". '$ENVF'; aws sts get-caller-identity --query Account --output text" 2>&1)" || true
if [ "$ACCOUNT" != "$EXPECTED_ACCOUNT" ]; then
  echo "Verificación fallida: se esperaba la cuenta $EXPECTED_ACCOUNT y obtuve:" >&2
  echo "  $ACCOUNT" >&2
  echo "No abro la shell para no arriesgar llamadas a AWS real." >&2
  exit 1
fi

# Modo --env: no abre shell, solo imprime las variables (lo usa bin/aws-local-kit)
if [ "${1:-}" = "--env" ]; then
  cat "$ENVF"
  exit 0
fi

cat > "$RC" <<RCEOF
[ -f "\$HOME/.bashrc" ] && . "\$HOME/.bashrc"
. "$ENVF"
PS1="(aws-emulator:$PORT) \$PS1"
echo ">> Apuntando a https://127.0.0.1:$PORT | cuenta $ACCOUNT | región \$AWS_REGION"
echo ">> Escribe 'exit' para salir y limpiar."
RCEOF

bash --rcfile "$RC" -i
