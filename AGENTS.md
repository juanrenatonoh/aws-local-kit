# aws-local-kit: guía para agentes

Toolkit en bash que prepara un ambiente local para probar AWS con AWS Emulator y Docker. Un coordinador (`./aws-local-kit`) levanta el emulador, abre una sesión con la AWS CLI apuntando a él y, al salir, lo detiene. Es una herramienta personal de desarrollo y una base abierta: se puede romper, adaptar y mejorar. Detalles de uso en `README.md`.

## Riesgo principal: no tocar AWS real

El emulador solo se alcanza con las variables que carga la sesión del kit (endpoint, certificado, credenciales falsas). **Un `aws ...` ejecutado sin ellas va a AWS real.** Reglas:

- Nunca ejecutes `aws ...` en un shell que no haya cargado esas variables.
- Para operar el emulador, cárgalas con `scripts/connect-aws-cli.sh --env`, que además comprueba que la cuenta sea `000000000000` y falla si no lo es:
  ```bash
  ENVF="$(scripts/connect-aws-cli.sh --env)" && eval "$ENVF" && aws s3 ls
  ```
  Captura la salida **antes** del `eval`, como arriba. No uses `eval "$(scripts/connect-aws-cli.sh --env)" && aws ...`: `eval` de una cadena vacía devuelve éxito, así que si el script falla el `aws` se ejecutaría igualmente, sin las variables del emulador y contra AWS real.

  El estado del shell no persiste entre llamadas a Bash: haz la carga y el comando `aws` en la misma llamada.
- Si el `eval` falla, no sigas con `aws`: significa que el emulador no responde o que la cuenta no es la esperada.
- Si el emulador no está arriba, pide al usuario que ejecute `./aws-local-kit` y `start`, o levántalo tú en segundo plano con `scripts/start-aws-emulator.sh` y detenlo al terminar con `docker stop aws-emulator` (usa el `NAME` configurado si lo cambiaron).
- La skill `aws-emulator` (en `.claude/skills/`) explica cómo operar el emulador y qué operaciones soporta.

## Estructura

- `aws-local-kit`: coordinador interactivo (menú `start` / `help` / `exit`; dentro de la sesión, `apply <archivo>` y cualquier comando de shell).
- `scripts/`: scripts internos. `config.sh` carga y valida la configuración y la usan todos los demás.
- `infra/`: plantillas opcionales de CloudFormation (`example.yaml`).
- `docker/`: Dockerfile del emulador.
- `docs/`: portada y GIF de demostración del README.

## Configuración

- Los valores por defecto viven **solo** en `scripts/config.sh`. No los dupliques en otros archivos.
- Prioridad: variable de entorno, luego `.env`, luego valor por defecto. `.env` es personal y no se versiona; la plantilla es `.env.example`.
- Al añadir una variable: agrégala a `KIT_KEYS`, a los valores por defecto y a la validación en `config.sh`, y documéntala en `.env.example` y en la tabla del README.

## Cómo probar

- `start` necesita Docker (la primera vez construye la imagen y tarda más). Se puede probar sin terminal interactiva con entrada por pipe:
  ```bash
  printf 'start\naws s3 ls\nexit\nexit\n' | ./aws-local-kit
  ```
- Al terminar comprueba que no quede un contenedor: `docker ps -a --format '{{.Names}}' | grep -x aws-emulator` no debe devolver nada.
- Revisa la sintaxis de los scripts con `bash -n`.
- Si cambias solo la configuración, `bash -c '. scripts/config.sh && echo "$PORT"'` prueba la carga sin Docker.

## Convenciones

- Los mensajes, la ayuda y la documentación van en español.
- Los scripts usan `set -euo pipefail`, salvo el coordinador, que lleva su propio bucle interactivo.
- Los comandos nuevos del coordinador se documentan en su `help` y en el README.
- `docs/demo.gif` se grabó con una ejecución real del coordinador: si cambias el banner o los mensajes visibles, queda desactualizado.
- No versiones `.env`, certificados (`*.pem`) ni credenciales del emulador.
