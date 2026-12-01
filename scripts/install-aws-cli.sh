#!/usr/bin/env bash
# Instala AWS CLI v2 (oficial). Si ya hay una instalada, solo informa la versión.
# Guía: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
set -euo pipefail

if command -v aws >/dev/null 2>&1; then
  echo ">> AWS CLI ya está instalado: $(aws --version 2>&1)"
  echo ">> Ubicación: $(command -v aws)"
  case "$(aws --version 2>&1)" in
    aws-cli/2.*) ;;
    *) echo ">> OJO: no es la v2. Para el emulador necesitas v2: ejecuta scripts/uninstall-aws-cli.sh y luego este script." ;;
  esac
  exit 0
fi

for bin in curl unzip; do
  command -v "$bin" >/dev/null 2>&1 || { echo "Falta '$bin'. Instálalo (p. ej. sudo apt install $bin) y reintenta." >&2; exit 1; }
done

case "$(uname -m)" in
  aarch64|arm64) ARCH=aarch64 ;;
  x86_64)        ARCH=x86_64 ;;
  *) echo "Arquitectura no soportada: $(uname -m)" >&2; exit 1 ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo ">> Descargando AWS CLI v2 ($ARCH)..."
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$ARCH.zip" -o "$TMP/awscliv2.zip"
unzip -q "$TMP/awscliv2.zip" -d "$TMP/extract"

echo ">> Instalando (pide sudo)..."
sudo "$TMP/extract/aws/install"

echo ">> Listo: $(aws --version 2>&1)"
