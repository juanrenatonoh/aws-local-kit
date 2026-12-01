#!/usr/bin/env bash
# Configuración común del kit. Se carga con `. scripts/config.sh` desde los demás scripts.
# Prioridad: variable de entorno > .env (personal, no versionado, opcional) > valor por defecto (abajo).
# El .env no se ejecuta: solo se leen líneas CLAVE=valor de las claves permitidas.
# La plantilla para crearlo es .env.example.

KIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KIT_KEYS=" PORT NAME ENDPOINT_PORTS REGION MEMORY HEALTH_TIMEOUT INFRA_TEMPLATE "

if [ -f "$KIT_ROOT/.env" ]; then
  while IFS= read -r _line || [ -n "$_line" ]; do
    _line="${_line%$'\r'}"
    [[ "$_line" =~ ^[[:space:]]*([A-Z_]+)[[:space:]]*=[[:space:]]*(.*)$ ]] || continue
    _key="${BASH_REMATCH[1]}"; _val="${BASH_REMATCH[2]}"
    case "$KIT_KEYS" in *" $_key "*) ;; *) continue ;; esac
    if [[ "$_val" =~ ^\"(.*)\"[[:space:]]*$ || "$_val" =~ ^\'(.*)\'[[:space:]]*$ ]]; then
      _val="${BASH_REMATCH[1]}"
    else
      _val="${_val%%[[:space:]]#*}"                       # comentario al final de la línea
      _val="${_val%"${_val##*[![:space:]]}"}"             # espacios finales
    fi
    [ -z "${!_key+x}" ] && export "$_key=$_val"           # el entorno gana sobre el .env
  done < "$KIT_ROOT/.env"
fi
unset _line _key _val

# Valores por defecto (única fuente; también si una clave falta o está vacía en el .env)
export PORT="${PORT:-9297}"
export NAME="${NAME:-aws-emulator}"
export ENDPOINT_PORTS="${ENDPOINT_PORTS:-0}"
export REGION="${REGION:-us-east-1}"
export MEMORY="${MEMORY:-2g}"
export HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-180}"
export INFRA_TEMPLATE="${INFRA_TEMPLATE:-}"   # vacío = no se aplica ninguna plantilla

# Validación
_bad() { echo "Configuración inválida: $1 (valor: '$2'). Revisa tu .env o el entorno." >&2; return 1; }
[[ "$PORT" =~ ^[0-9]+$ ]] && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ] || { _bad PORT "$PORT"; return 1; }
[[ "$ENDPOINT_PORTS" =~ ^[0-9]+$ ]] || { _bad ENDPOINT_PORTS "$ENDPOINT_PORTS"; return 1; }
[[ "$HEALTH_TIMEOUT" =~ ^[0-9]+$ ]] || { _bad HEALTH_TIMEOUT "$HEALTH_TIMEOUT"; return 1; }
[[ "$MEMORY" =~ ^[0-9]+[kmgKMG]?$ ]] || { _bad MEMORY "$MEMORY"; return 1; }
[[ "$REGION" =~ ^[a-z]{2}(-[a-z]+)+-[0-9]+$ ]] || { _bad REGION "$REGION"; return 1; }
[[ "$NAME" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]] || { _bad NAME "$NAME"; return 1; }
if [ -n "$INFRA_TEMPLATE" ]; then
  case "$INFRA_TEMPLATE" in /*) ;; *) INFRA_TEMPLATE="$KIT_ROOT/$INFRA_TEMPLATE" ;; esac   # relativa a la raíz del kit
  [ -f "$INFRA_TEMPLATE" ] || { _bad INFRA_TEMPLATE "$INFRA_TEMPLATE (no existe el archivo)"; return 1; }
  export INFRA_TEMPLATE
fi
unset -f _bad
return 0
