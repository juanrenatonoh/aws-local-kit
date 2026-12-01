# aws-local-kit

Toolkit que prepara un ambiente local para probar servicios de AWS, con la ayuda de [AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.md) y Docker.

Un coordinador (`./aws-local-kit`) levanta el emulador en un contenedor, te deja operar con la AWS CLI desde su propio prompt y, al salir, lo detiene y borra todo. El ambiente es efímero y no ensucia tu sistema: no instala nada en él, y la AWS CLI solo apunta al emulador dentro de la sesión.

## Requerimientos

- **Linux.** Por ahora el kit solo está probado en Linux.
- **Docker** instalado y con permisos para ejecutarlo sin `sudo`.
- **AWS CLI v2** (se recomienda la 2.35.0 o superior para instalar la skill de Claude). Si no la tienes, o tienes la v1, revisa la sección [Preparación](#preparación-una-sola-vez).
- `curl` y `unzip`, solo si vas a usar `scripts/install-aws-cli.sh`.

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

## Preparación (una sola vez)

1. `scripts/install-aws-cli.sh` instala AWS CLI v2, o te dice qué versión tienes. Si tenías la v1 (por ejemplo la de apt), ejecuta antes `scripts/uninstall-aws-cli.sh`.
2. `scripts/install-claude-skill.sh` descarga la skill `aws-emulator`. Reinicia Claude Code una vez para que la detecte.

La primera vez que hagas `start` se construye la imagen del emulador, lo que tarda un poco más porque descarga el paquete.

## Uso

```
./aws-local-kit
```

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

## Reglas a recordar

- Los recursos viven en memoria. Al salir de la sesión el emulador se detiene y, la próxima vez, empiezas desde cero.
- No ejecutes `install-claude-skill.sh` dentro de la sesión: ahí la CLI apunta al emulador y el script se niega.
- Si ya existe un contenedor con el mismo `NAME`, `start` se niega a arrancar.
