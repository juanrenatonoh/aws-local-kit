<p align="center">
  <img src="docs/portada.jpeg" alt="aws-local-kit" width="100%">
</p>

Toolkit que prepara un ambiente local para probar servicios de AWS, con la ayuda de [AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.md) y Docker.

Un coordinador (`./aws-local-kit`) levanta el emulador en un contenedor, te deja operar con la AWS CLI desde su propio prompt y, al salir, lo detiene y borra todo. El ambiente es efímero y no ensucia tu sistema: no instala nada en él, y la AWS CLI solo apunta al emulador dentro de la sesión.

## Filosofía

aws-local-kit nació como una herramienta personal de desarrollo, y está pensada como una base o un punto de partida. Úsala, rómpela y adáptala a tu gusto. Si algo falla o tienes una idea, cuéntalo: sugiere el error o la mejora, o haz tu propia versión.

## Requerimientos

- **Linux.** Por el momento disponible solo para ambientes linux.
- **Docker** instalado y con permisos para ejecutarlo sin `sudo`.
- **AWS CLI v2** (se recomienda la 2.35.0 o superior para instalar la skill de Claude). Si no la tienes, o tienes la v1 te puedes apoyar de /scripts/install-aws-client.sh y /scripts/uninstall.sh para remover y actualizar a la version correcta.

## Estructura

```
aws-local-kit/
├── aws-local-kit    Coordinador: el único comando que necesitas en el día a día
├── .env.example     Plantilla de configuración (opcional, ver Configuración)
├── infra/           Plantillas de CloudFormation (opcionales)
├── scripts/         Scripts internos del kit
├── docker/          Dockerfile del emulador
└── .claude/skills/aws-emulator/   Skill instalada por install-claude-skill.sh
```

## Uso

```
./aws-local-kit
```

![Demostración: arrancar el emulador con start y crear un bucket S3](docs/demo.gif)

Se abre un menú con el prompt `aws-local-kit>`:

| Comando | Qué hace |
|---|---|
| `start` | Levanta el emulador en Docker y espera a que responda. Si hay una plantilla configurada, la aplica. Después deja el mismo prompt conectado al emulador ("Listo para operar") y pasa a `aws-local-kit:<puerto>>`. |
| `help` | Muestra la ayuda y la configuración activa. |
| `exit` | Sale del coordinador (también `quit` o Ctrl+D). |

### Dentro de la sesión

Una vez conectado, escribe comandos de AWS CLI tal cual (`aws s3 mb s3://mi-bucket`, `aws sqs list-queues`...). El kit comprueba antes de abrir la sesión que la cuenta sea `000000000000`, para no arriesgar llamadas a AWS real. Las variables de conexión existen solo dentro de la sesión.

| Comando | Qué hace |
|---|---|
| `apply <archivo>` | Aplica una plantilla de CloudFormation al emulador (stack `aws-local-kit`) y lista los recursos creados. Ejemplo: `apply infra/example.yaml`. |
| `help` | Muestra la ayuda de la sesión. |
| `exit` | Detiene el emulador y vuelve al menú (también `stop` o Ctrl+D). |

Ctrl+C corta el comando en curso sin sacarte de la sesión.

## Uso con un agente

El kit está pensado para un flujo asistido: abres tu agente (por ejemplo Claude Code) en esta carpeta, y él lee `AGENTS.md` con las reglas del proyecto y la skill `aws-emulator` con lo que soporta el emulador. Le pides cosas como "crea una plantilla con una tabla DynamoDB y verifícala", y el agente opera el emulador por ti.

**Tú supervisas.** Mientras no haya una protección automática, la seguridad depende de revisar lo que ejecuta:

- Aprueba los comandos `aws ...` uno a uno. Deben ir precedidos de la carga de variables del emulador (`ENVF="$(scripts/connect-aws-cli.sh --env)" && eval "$ENVF" && aws ...`).
- Rechaza cualquier `aws` suelto: sin esas variables iría a AWS real.
- Al terminar, comprueba que no quede un contenedor `aws-emulator` corriendo.

## Configuración

Todo es opcional: sin configurar nada, el kit usa los valores por defecto. Para cambiar algo:

```
cp .env.example .env
```

y descomenta solo las líneas que quieras modificar. El `.env` es personal y no se versiona.

| Variable | Por defecto | Qué hace |
|---|---|---|
| `PORT` | `9297` | Puerto principal del emulador. |
| `ENDPOINT_PORTS` | `0` | Puertos extra para bases de datos y WebSocket APIs (abre `PORT+1` hasta `PORT+N`). |
| `NAME` | `aws-emulator` | Nombre del contenedor Docker. Para una segunda instancia cambia también `PORT`. |
| `REGION` | `us-east-1` | Región de la AWS CLI en la sesión. |
| `MEMORY` | `2g` | Límite de memoria del contenedor (formato de Docker). |
| `HEALTH_TIMEOUT` | `180` | Segundos que se espera a que el emulador responda. |
| `INFRA_TEMPLATE` | vacío | Plantilla de CloudFormation que se aplica sola tras el `start`. Ruta relativa a la raíz del kit o absoluta. |

Prioridad: variable de entorno (`PORT=9300 ./aws-local-kit`), luego `.env`, luego el valor por defecto. Los valores se validan al arrancar y un valor inválido da un error claro.

## Infraestructura inicial (opcional)

Para arrancar con recursos ya creados, indica una plantilla de CloudFormation en `INFRA_TEMPLATE` (por ejemplo `INFRA_TEMPLATE=infra/example.yaml` en tu `.env`). Se aplica después del `start`, antes de abrir la sesión. Si falla, se muestra el error y la sesión sigue con el emulador vacío. Con la variable vacía no se aplica nada, y también puedes aplicar una a mano con `apply`.

`infra/example.yaml` es un ejemplo con un bucket S3 y una cola SQS. Solo se ha probado con esos dos tipos de recurso.

## Scripts internos (`scripts/`)

El coordinador los usa por debajo, pero también funcionan por separado.

| Script | Qué hace |
|---|---|
| `config.sh` | Carga y valida la configuración (entorno, `.env` y valores por defecto). Lo cargan los demás scripts. |
| `start-aws-emulator.sh` | Construye la imagen la primera vez y levanta el emulador en Docker en primer plano (`--rm`). |
| `connect-aws-cli.sh` | Valida CLI v2, que el emulador responda y que la cuenta sea `000000000000`. Sin parámetros abre una subshell con la CLI apuntando al emulador; con `--env` solo imprime las variables. |
| `install-aws-cli.sh` | Instala AWS CLI v2. Si ya hay una instalada, solo informa la versión. |
| `uninstall-aws-cli.sh` | Desinstala la AWS CLI (apt, snap o instalador oficial), con confirmación. No toca `~/.aws`. |
| `install-claude-skill.sh` | Verifica la CLI v2 (2.35.0 o superior) y descarga la skill oficial `aws-emulator` a `.claude/skills/` para que los agentes sepan operar el emulador. |


## Feedback y colaboración

`aws-local-kit` es una herramienta personal que comparto con la comunidad para que otros desarrolladores puedan utilizarla, adaptarla y mejorarla.

Si la utilizas, tu experiencia es bienvenida.

- **Encontraste un error:** [Reportar un problema](https://github.com/juanrenatonoh/aws-local-kit/issues/new)
- **Tienes una idea o mejora:** [Proponer una mejora](https://github.com/juanrenatonoh/aws-local-kit/issues/new)
- **Tienes dudas o quieres compartir tu experiencia:** GitHub Discussions.
- **Quieres modificarlo:** puedes hacer un fork y adaptar el proyecto a tus necesidades.

No necesitas ser colaborador ni pedir permiso para experimentar con tu propia versión.

Los comentarios, sugerencias y contribuciones son bienvenidos, pero no implican un compromiso de implementación o soporte.


## Notas

- Los recursos viven en memoria. Al salir de la sesión el emulador se detiene y, la próxima vez, empiezas desde cero.
- No ejecutes `install-claude-skill.sh` dentro de la sesión: ahí la CLI apunta al emulador y el script se niega.
- Si ya existe un contenedor con el mismo `NAME`, `start` se niega a arrancar.
