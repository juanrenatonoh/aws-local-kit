# aws-local-kit

Kit de scripts para hacer pruebas de concepto con [AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-docker.md) en local, de forma efímera y sin ensuciar el sistema: el emulador corre en Docker en primer plano y al detenerlo se borra todo, y la AWS CLI se apunta a él solo dentro de una subshell.

## Requerimientos

- **Linux.** Por ahora el kit solo está probado en Linux.
- **Docker** instalado y con permisos para ejecutarlo sin `sudo`.
- **AWS CLI v2** (se recomienda la 2.35.0 o superior para instalar la skill de Claude). Si no la tienes, o tienes la v1, revisa la sección [Preparación](#preparación-una-sola-vez).
- `curl` y `unzip`, solo si vas a usar `lib/install-aws-cli.sh`.

## Estructura

```
aws-local-kit/
├── bin/      Entry point / coordinador (pendiente)
├── lib/      Scripts del kit
├── docker/   Dockerfile del emulador
└── .claude/skills/aws-emulator/   Skill instalada por install-claude-skill.sh
```

## Scripts (`lib/`)

| Script | Qué hace |
|---|---|
| `start-aws-emulator.sh` | Construye la imagen la primera vez y levanta el emulador en Docker en primer plano (`--rm`). Parámetros por variable de entorno: `NAME` (nombre del contenedor, por defecto `aws-emulator`), `PORT` (por defecto `9297`) y `ENDPOINT_PORTS` (puertos extra para bases de datos y WebSocket APIs). Con Ctrl+C se borra todo. |
| `connect-aws-cli.sh` | Abre una subshell con la AWS CLI apuntando al emulador. Valida que haya CLI v2, que el emulador responda y que la cuenta sea `000000000000`. Al hacer `exit` las variables desaparecen. |
| `install-aws-cli.sh` | Instala AWS CLI v2. Si ya hay una instalada, solo informa la versión. |
| `uninstall-aws-cli.sh` | Desinstala la AWS CLI (apt, snap o instalador oficial), con confirmación. No toca `~/.aws`. |
| `install-claude-skill.sh` | Verifica la CLI v2 (2.35.0 o superior) y descarga la skill oficial `aws-emulator` a `.claude/skills/` para que los agentes sepan operar el emulador. |

## Flujo sugerido

### Preparación (una sola vez)

1. `lib/install-aws-cli.sh` instala AWS CLI v2, o te dice qué versión tienes. Si tenías la v1 (por ejemplo la de apt), ejecuta antes `lib/uninstall-aws-cli.sh`.
2. `lib/install-claude-skill.sh` descarga la skill `aws-emulator`. Reinicia Claude Code una vez para que la detecte.

La primera vez que levantes el emulador se construye la imagen, lo que tarda un poco más porque descarga el paquete.

### Cada sesión de trabajo

1. **Terminal 1:** `lib/start-aws-emulator.sh`. Déjala abierta, porque es el emulador. Con bases de datos o WebSocket APIs: `ENDPOINT_PORTS=20 lib/start-aws-emulator.sh`.
2. **Terminal 2:** `lib/connect-aws-cli.sh`. Dentro trabajas con `aws ...` normal; el banner confirma la cuenta `000000000000`.
3. **Agente:** abre Claude Code en el repo. La skill le explica cómo operar el emulador.
4. **Al terminar:** `exit` en la terminal 2 y Ctrl+C en la 1.

### Reglas a recordar

- Si cambias `PORT`, usa el mismo valor en `start-aws-emulator.sh` y en `connect-aws-cli.sh`.
- No ejecutes `install-claude-skill.sh` dentro de la subshell de `connect-aws-cli.sh`: ahí la CLI apunta al emulador y el script se niega.
- Los recursos viven en memoria. Si reinicias el emulador, empiezas desde cero.
