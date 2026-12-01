#!/usr/bin/env bash
# Desinstala AWS CLI si hay algo instalado en el sistema (apt, snap o instalador oficial v2).
# No toca ~/.aws (tus credenciales y configuración).
set -euo pipefail

FOUND=()
dpkg -s awscli >/dev/null 2>&1 && FOUND+=(apt)
command -v snap >/dev/null 2>&1 && snap list aws-cli >/dev/null 2>&1 && FOUND+=(snap)
[ -d /usr/local/aws-cli ] && FOUND+=(oficial)

if [ ${#FOUND[@]} -eq 0 ]; then
  if command -v aws >/dev/null 2>&1; then
    echo ">> Hay un 'aws' en $(command -v aws) pero no vino de apt, snap ni del instalador oficial. No lo toco."
  else
    echo ">> No hay AWS CLI instalado. Nada que hacer."
  fi
  exit 0
fi

echo ">> Instalaciones encontradas: ${FOUND[*]}"
command -v aws >/dev/null 2>&1 && echo ">> Versión activa: $(aws --version 2>&1)"
read -r -p ">> ¿Desinstalar? [s/N] " ans
[[ "$ans" =~ ^[sSyY]$ ]] || { echo ">> Cancelado."; exit 0; }

for f in "${FOUND[@]}"; do
  case "$f" in
    apt)     sudo apt-get remove -y awscli ;;
    snap)    sudo snap remove aws-cli ;;
    oficial) sudo rm -rf /usr/local/aws-cli /usr/local/bin/aws /usr/local/bin/aws_completer ;;
  esac
done

hash -r 2>/dev/null || true
echo ">> Listo. Desinstalado."
