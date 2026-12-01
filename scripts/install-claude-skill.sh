#!/usr/bin/env bash
# Prepara el entorno para los agentes de IA:
#   1. Verifica que AWS CLI v2 (>= 2.35.0, necesario para `aws agent-toolkit`) esté instalado.
#   2. Instala la skill "aws-emulator" en este repo (.claude/skills/aws-emulator/SKILL.md).
# Ejecútalo en una terminal normal, NO dentro de scripts/connect-aws-cli.sh (ahí la CLI apunta al emulador).
set -euo pipefail
cd "$(dirname "$0")/.."

SKILL_NAME="${SKILL_NAME:-aws-emulator}"
REGION="${REGION:-}"   # opcional: REGION=us-east-1 scripts/install-claude-skill.sh
MIN_VERSION="2.35.0"
DEST=".claude/skills/$SKILL_NAME"
INSTALL_URL="https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html"

# 1. AWS CLI instalado
if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI no está instalado. Instálalo desde:" >&2
  echo "  $INSTALL_URL   (o ejecuta scripts/install-aws-cli.sh)" >&2
  exit 1
fi

# 2. Versión mínima
VERSION="$(aws --version 2>&1 | sed -n 's|^aws-cli/\([0-9][0-9.]*\).*|\1|p')"
if [ -z "$VERSION" ] || [ "$(printf '%s\n%s\n' "$MIN_VERSION" "$VERSION" | sort -V | head -n1)" != "$MIN_VERSION" ] \
   || [[ "$(aws --version 2>&1)" != aws-cli/2.* ]]; then
  echo "AWS CLI ${VERSION:-desconocida} no sirve: se necesita v$MIN_VERSION o superior (v2)." >&2
  echo "Ejecuta scripts/uninstall-aws-cli.sh y luego scripts/install-aws-cli.sh, o mira: $INSTALL_URL" >&2
  exit 1
fi
echo ">> AWS CLI OK: $(aws --version 2>&1)"

# 3. No correr apuntando al emulador
if [ -n "${AWS_ENDPOINT_URL:-}" ] || [ -n "${AWS_CA_BUNDLE:-}" ]; then
  echo "Este shell apunta a un endpoint/CA personalizado (¿estás dentro de scripts/connect-aws-cli.sh?)." >&2
  echo "Sal con 'exit' y ejecuta este script en una terminal normal." >&2
  exit 1
fi

# 4. Instalar la skill (en un temporal; solo se mueve si salió bien)
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

REGION_ARGS=()
[ -n "$REGION" ] && REGION_ARGS=(--region "$REGION")

echo ">> Descargando skill '$SKILL_NAME'..."
if ! aws agent-toolkit get-skill-file \
      --skill-name "$SKILL_NAME" --file-path SKILL.md ${REGION_ARGS[@]+"${REGION_ARGS[@]}"} > "$TMP"; then
  echo "No pude descargar la skill. Revisa credenciales/región o ejecuta: aws agent-toolkit search-skills --search-query emulator" >&2
  exit 1
fi
if [ ! -s "$TMP" ]; then
  echo "La descarga llegó vacía; no instalo nada." >&2
  exit 1
fi

mkdir -p "$DEST"
mv "$TMP" "$DEST/SKILL.md"
chmod 644 "$DEST/SKILL.md"
echo ">> Skill instalada en $DEST/SKILL.md ($(wc -l < "$DEST/SKILL.md") líneas)"
echo ">> Reinicia Claude Code si ya estaba abierto para que la detecte."
