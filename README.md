# OpenCode

Personal [OpenCode](https://opencode.ai) configuration plus a reproducible Docker development environment (devbox). It defines an agent-orchestrated engineering workflow: specify → implement → test → review → merge.

## Structure

```
.
├── agents/                      # Agent definitions (primary and subagents)
├── commands/                    # Custom slash commands
├── skills/                      # Reusable skills
├── scripts/                     # Helper CLIs: session backups and sbx virtual hosts
├── dynamic/                     # Traefik file-provider routes generated for sbx (gitignored)
├── examples/                    # Starter configs to copy into target repos (Compose and sbx)
├── opencode.jsonc               # OpenCode configuration (base)
├── cli.json                     # OpenCode V2 CLI (TUI) settings
├── AGENTS.md                    # Global agent rules (language, security, worktrees)
├── profiles/                    # Work/personal profiles (copy examples to opencode.jsonc)
├── sbx/                         # Docker Sandboxes v3 kits (`opencode-devbox`, `code-server` mixin)
├── sbxenv.yaml                  # Docker Sandboxes environment definition
├── VERSION                      # Tool and devbox image versions
├── Dockerfile                   # Devbox image
├── docker-compose.yaml          # Base container orchestration (included by target repos)
├── docker-compose-code.yaml     # Optional code-server service (uncomment in the example)
├── docker-compose-gateway.yaml  # Traefik gateway for routing `*.docker.localhost` and `dynamic/` routes
├── Makefile                     # Shortcuts to build/run the devbox (`make help`)
├── .env.example                 # Environment variable template
└── package.json                 # (gitignored) local Node dependencies
```

### Quick Start

```bash

mkdir -p ~/.config && cd ~/.config

[ -d opencode ] && mv opencode opencode-backup

git clone [https://github.com/mauserkar/opencode.git](https://github.com/mauserkar/opencode.git)

cd opencode

cp profiles/work/opencode.example.jsonc profiles/work/opencode.jsonc

make gateway-up

make build

cp ~/.config/opencode/examples/docker-compose-devbox.yaml /path/to/your/project/

cd /path/to/your/project

PROJECT_NAME=$(basename "$PWD") docker compose -f docker-compose-devbox.yaml up -d --force-recreate

# Once running, the server is available at http://<PROJECT_NAME>.docker.localhost (use password: opencode).
# To enable code-server, uncomment its include entry in docker-compose-devbox.yaml and re-run:
# http://code-<PROJECT_NAME>.docker.localhost
```

### Makefile

Shortcuts for the commands above (defaults `PROJECT_NAME` to the current directory name and reads package versions and `DEVBOX_VERSION` from `VERSION`; override with `make <target> PROJECT_NAME=foo`):

| Target                 | Description                                                                                                                                 |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `make help`            | Lists all available targets.                                                                                                                |
| `make gateway-up`      | Starts the Traefik gateway (creates the external `traefik-net` network and loads `dynamic/*.yml`).                                            |
| `make gateway-down`    | Stops the Traefik gateway.                                                                                                                  |
| `make build`           | Rebuilds the devbox image for the host's native architecture (amd64/arm64), tagged with `VERSION`.                                          |
| `make build-multiarch` | Builds `amd64`+`arm64` from the Compose config with `buildx`; requires the Docker buildx plugin and `PUSH=1` to push a multi-arch manifest. |
| `make run-dev`         | Runs the devbox in the foreground (`docker compose up`, attached logs); use `docker compose up -d` for detached mode.                       |
| `make sync-examples`   | Rewrites the pinned devbox image version in `examples/*.yaml` from `VERSION` (run after bumping it).                                        |
| `make sbx-build`       | Builds the devbox image (`make build`) and loads it into Docker Sandboxes via `sbx template load`.                                          |
| `make sbx-plan`        | Shows the Docker Sandboxes environment plan.                                                                                                |
| `make sbx-run`         | Creates or attaches the Docker Sandboxes devbox (uses the current directory as workspace).                                                  |
| `make sbx-stop`        | Stops the Docker Sandboxes devbox.                                                                                                          |
| `make sbx-rm`          | Removes the Docker Sandboxes devbox and its state.                                                                                          |
| `make sbx-ports`       | Shows published ports of the Docker Sandboxes devbox.                                                                                       |
| `make sbx-shell`       | Opens a shell inside the Docker Sandboxes devbox.                                                                                           |
| `make sbx-virtualhost` | Generates `dynamic/sandboxes.yml` so running `sbx` VMs exposing port `4096` are served at `http://<name>.sbx.localhost` through Traefik.      |
| `make sessions`        | Runs `scripts/opencode_sessions.py`; pass subcommands and options with `ARGS` (e.g. `ARGS="export ~/backup --sanitize"`).                     |

```bash
make help
make build-multiarch            # build amd64+arm64 (cache only)
make build-multiarch PUSH=1     # build and push the multi-arch manifest
```

### Environment Variables (`.env`)

| Variable                   | Description                                                                                      |
| -------------------------- | ------------------------------------------------------------------------------------------------ |
| `PROJECT_NAME`             | Name used for the container and mount target (`/workspace/<PROJECT_NAME>`).                      |
| `OPENCODE_PROFILE`         | Config profile to load: `work` or `personal` (default: `personal`).                              |
| `OPENCODE_SERVER_PASSWORD` | Shared password for the OpenCode server and code-server (username is fixed to `opencode` in V2). |
| `DEVBOX_VERSION`           | Image tag for `docker-compose.yaml` (set automatically from `VERSION` by `make`, or explicitly). |

> **Note:** `package.json`, `package-lock.json`, and `node_modules/` are **not versioned** (they are listed in `.gitignore`). A fresh clone will not contain them, and they are not required at runtime.

## Agents (`agents/`)

The default agent is **`resolver`** (lightweight fallback). The **`spec_driven`** agent is available as the orchestrator and delegates to subagents (it never implements code itself); select it explicitly or via a profile's `default_agent`.

### Primary

| Agent         | Role                                                                                                                                                                                           |
| ------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `resolver`    | Default agent. Fast, lightweight assistant for quick questions and context clarifications. Read-only, no subagent delegation.                                                                  |
| `spec_driven` | Orchestrator. Analyzes, plans, delegates, reviews results, and makes the final integration decision. Read-only plus read-only git/openspec commands.                                           |
| `unattended`  | Engineer for autonomous runs inside an isolated container. Broad write permissions, but blocks reading/editing secrets (`.env`, `.pem`, `.key`, `.ssh`, `.kube`, etc.) and dangerous commands. |

### Subagents

| Agent               | Role                                                                                                      |
| ------------------- | --------------------------------------------------------------------------------------------------------- |
| `researcher`        | External research (docs, APIs, libraries, best practices). Read-only.                                     |
| `spec_author`       | Authors OpenSpec artifacts (proposal → specs → design → tasks). Only writes `openspec/**`, `specs/**`.    |
| `developer`         | Repository reconnaissance and production code implementation (mode `all`: usable as primary or subagent). |
| `tester`            | Runs tests and validation; reports failures, regressions, and coverage gaps.                              |
| `reviewer`          | General code review plus deep Go/Python audit (concurrency, memory, async, idiomatic errors). Read-only.  |
| `security_reviewer` | Security review (authn/authz, secrets, injection, dependencies, insecure defaults). Read-only.            |

## Workflow (spec_driven)

Spec-driven pipeline with no skipped stages:

```
proposal ──▶ specs ──▶ design ──▶ tasks     (OpenSpec)
    │
    ▼
worktree                                     (isolation)
    │
    ├──▶ implement
    ├──▶ test
    └──▶ review
    │
    ▼
merge ──▶ archive                            (integration)
```

1. **Understand** — inspect repo, git, and OpenSpec state.
2. **Specify** — `spec_author` drafts proposal, specs, design, and tasks (with a gate after each artifact) and validates with `openspec validate --strict`.
3. **Worktree** — isolate the change in a `git worktree` before touching any code.
4. **Implement → Test → Review** — loop inside the worktree (`developer`, `tester`, `reviewer`, plus `security_reviewer` as needed).
5. **Merge & Archive** — squash-merge into main and `openspec archive` the change.
6. **Final response** — summary of changes, artifacts, subagents, tests, and pending decisions.

## Scripts (`scripts/`)

Helper Python CLIs mounted read-only at `/home/agent/.config/opencode/scripts/` in the devbox:

- **`opencode_sessions.py`** — export, import, and list OpenCode session backups. `export [FOLDER] [--project DIR] [--sanitize]` writes `<project>_<session>.json` files (defaults to `$WORKSPACE/session-exports`) atomically; `import [FOLDER]` imports every non-hidden `.json`; `list [FOLDER]` prints sizes, dates, and count. Run it directly or via `make sessions ARGS="..."`.
- **`sbx_virtualhost.py`** — generates `dynamic/sandboxes.yml` from `sbx ls --json` for Traefik's file provider. Only running sandboxes exposing TCP port `MAIN_PORT` (default `4096`) are routed, stripping the `opencode-devbox-` prefix to produce `Host(<name>.<DOMAIN>)` with `DOMAIN` defaulting to `sbx.localhost`. Upstream is `http://UPSTREAM:<host_port>` with `UPSTREAM` defaulting to `host.docker.internal`. The file is written atomically only when it changes, and the script leaves it untouched when the `sbx` daemon is not running. Run `make sbx-virtualhost` after starting or stopping sandboxes.

## Commands (`commands/`)

| Command       | Description                                                                                                                                               |
| ------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `/changelog`  | Updates `CHANGELOG.md` (Keep a Changelog format), computes the SemVer bump, updates the manifest, and creates the release commit.                         |
| `/format`     | Formats Python (`ruff`/`black`/`isort`), Terraform (`terraform fmt`), or Go (`gofmt`/`goimports`) code and shows `git diff --stat`.                       |
| `/versioning` | Audits and implements version support (`--version`, `/version` endpoint, `__version__`, …) based on project type, integrating with OpenSpec when present. |

## Skills (`skills/`)

### Active

| Skill                     | Description                                                                                                                                                          |
| ------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `cli-developer`           | Designs and builds cross-platform CLI tools (`commander`, `click`/`typer`, `cobra`) with shell completions, TTY detection, and UX patterns.                          |
| `conventional-commits`    | Analyzes the `git diff` and generates commit messages following Conventional Commits (`feat`, `fix`, `refactor`, `docs`, `perf`, `chore`, `!` for breaking changes). |
| `devops-engineer`         | Builds CI/CD pipelines (GitHub Actions, GitLab CI), Dockerfiles, Kubernetes/Terraform delivery, deployment strategies, and incident runbooks.                        |
| `fastapi-expert`          | Builds async Python APIs with FastAPI, Pydantic V2, async SQLAlchemy, PyJWT authentication, and `pytest`/`httpx` async tests.                                        |
| `golang-developer`        | Implements idiomatic concurrent Go services (goroutines, channels, generics, gRPC/REST, `pprof`, table-driven `-race` tests).                                        |
| `kubernetes-specialist`   | Authors and troubleshoots Kubernetes workloads, Helm charts, RBAC, NetworkPolicies, storage, service meshes, and GitOps pipelines.                                   |
| `mcp-developer`           | Builds, validates, and hardens Model Context Protocol (MCP) servers and clients in TypeScript (`zod`) or Python (`FastMCP`/`pydantic`).                              |
| `microservices-architect` | Designs bounded-context microservices, sync/async communication, saga/circuit-breaker resilience, and distributed observability.                                     |
| `network-proxy`           | Rules for running `curl`/`wget` behind a proxy; reads the proxy only from `HTTP_PROXY` and forbids proxy use if it isn't defined.                                    |
| `postgres-engineer`       | Optimizes PostgreSQL queries, indexes (B-tree/GIN/GiST/BRIN), JSONB, extensions, replication, and `VACUUM` maintenance.                                              |
| `python-developer`        | Builds modern Python 3.11+ applications with strict `mypy` typing, `asyncio`, `dataclasses`/`Protocol`, `pytest`, and `ruff`.                                        |
| `release-versioning`      | Updates `CHANGELOG.md` and SemVer bumps, audits/implements version reporting (`--version`, `/version`, `__version__`), and maintains the root `VERSION` file.        |
| `sql-architect`           | Writes and optimizes set-based SQL, CTEs, window functions, normalized schemas, and cross-dialect queries (PostgreSQL, MySQL, SQL Server, Oracle).                   |
| `terraform-engineer`      | Implements modular Terraform/OpenTofu IaC across AWS, Azure, GCP, and STACKIT with remote state, provider pinning, and `terraform test`.                             |

### Experimental (`skills/_experimental/`)

Nested under `skills/_experimental/` with IDs prefixed `experimental-*` (V2 discovers `SKILL.md` in grouping directories). The base config leaves `skill` at the default `allow`; each profile narrows it with explicit rules (`experimental-*` — `ask` in `personal`, `deny` in `work`):

`experimental-cloud-architect`, `experimental-code-reviewer`, `experimental-database-optimizer`, `experimental-monitoring-expert`, `experimental-secure-code-guardian`, `experimental-security-reviewer`, `experimental-sre-engineer`.

## OpenCode Configuration (`opencode.jsonc`)

- Uses the native OpenCode V2 schema: `agents` (`mode: primary | subagent | all`) and an ordered `permissions` array.
- `default_agent: resolver` (base fallback; profiles can override it).
- `build` and `plan` agents disabled.
- Denies reading/editing secret files (`.env*`, `*.pem`, `*.key`, `*.p12`, `*.pfx`, `*credentials*`, `*secret*`, `.ssh`, `.gcloud`, `.gnupg`, `.kube`, `.docker/config.json`) and blocks dangerous shell commands (`env`/`printenv`/`export`, `ssh`/`scp`, `docker`, cloud metadata `169.254.169.254`, `git push`, broad `rm -rf`).
- Allows `external_directory` access for `/workspace/**`, `/tmp/**`, `/private/tmp/**`, `~/.config/opencode/**`, `~/go/pkg/mod/**`, and `~/AppData/Local/Temp/**` (supporting sibling git worktrees and toolchain caches).
- The server listens on `0.0.0.0:4096` via the `ENTRYPOINT ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]` in `Dockerfile` (with `command: ["--log-level", "debug", "--print-logs"]` in `docker-compose.yaml`); V2 does not use the deprecated `server` config key.
- No plugins are loaded. OpenSpec integration is native (see below).
- `compaction`, `tool_output` limits and `experimental.subagent_depth` are supported but not set here; define them in `opencode.jsonc` or a profile to override the defaults.

TUI/CLI settings live in `cli.json` (V2 schema: `one-dark` theme, `ctrl+x` leader, `ctrl+p` command palette, scroll, diffs, mouse, and notifications) and belong at `~/.config/opencode/cli.json`; they do not affect `opencode serve`.

## OpenSpec Integration

OpenSpec integration does **not** use the legacy `opencode-plugin-openspec` V1 plugin, which is not compatible with OpenCode V2. OpenSpec ships native OpenCode support through its CLI, which generates standard skills and commands:

```bash
openspec init --tools opencode
```

Run it once per project (the `openspec` CLI is already installed in the devbox image, see [Docker Devbox](#docker-devbox)). It writes:

- `openspec/` at the repo root (`config.yaml`, `specs/`, `changes/`).
- `.opencode/skills/openspec-*/SKILL.md` — workflow skills.
- `.opencode/commands/opsx-*.md` — the equivalent `/opsx-*` slash commands.

Re-running `openspec init` (or `openspec update`) refreshes the generated files without touching `openspec/specs/` or `openspec/changes/`. Commit the generated `.opencode/skills/openspec-*` and `.opencode/commands/opsx-*` files like any other project file.

## Profiles (`profiles/`)

Separate **work** and **personal** configurations, each an `opencode.jsonc` that is **merged on top of** the base config (so it only needs the overrides, e.g. `model`/`small_model`, enabled subagents, and MCP servers):

- **`work`** (`profiles/work/opencode.example.jsonc`): sets a single default model (`google-vertex/gemini-4-neon`) for every agent (including `title`), allows all skills except `experimental-*`, and denies the `opencode` provider.
- **`personal`** (`profiles/personal/opencode.example.jsonc`): lightweight setup that keeps `resolver`, `developer`, and `unattended` enabled while disabling the multi-agent `spec_driven` pipeline and its subagents.

```
profiles/
├── work/opencode.example.jsonc        # copy to opencode.jsonc (gitignored)
└── personal/opencode.example.jsonc    # copy to opencode.jsonc (gitignored)
```

Select one with the `OPENCODE_CONFIG` environment variable:

```bash
export OPENCODE_CONFIG=~/.config/opencode/profiles/work/opencode.jsonc
```

In the Docker devbox, set `OPENCODE_PROFILE` (`work`, `personal`) in `.env`; the compose file wires it to `OPENCODE_CONFIG` automatically.

## Docker Devbox

Image based on `ubuntu:26.04` with the tooling required for the workflow:

- **Go** 1.27.5
- **Node.js** 26
- **Python** 3.15 (standalone, installed via `uv` 0.14.0)
- **OpenTofu** 1.13.13
- **OpenCode** 2.6.7
- **OpenSpec** 2.4.2
- **code-server** 4.151.0 (VS Code in the browser, optional `docker-compose-code.yaml` service sharing the devbox volumes, reachable at `http://code-<PROJECT_NAME>.docker.localhost`; uncomment its include entry in the example to enable)
- **CLI utilities**: `git`, `ripgrep`, `fd-find`, `jq`, `yq` (4.55.1), `curl`, `less`, `vim-tiny`, `tree`, `unzip`, `zip`, `kubectl` (1.38.0), `helm` (4.3.3), `make`, `glab` (GitLab CLI).

Tool and runtime versions (along with `DEVBOX_VERSION` for the image tag `opencode-devbox:${DEVBOX_VERSION}`) are defined in `VERSION` and exported by the `Makefile` into `docker-compose.yaml` (`build.args`). `DEVBOX_IMAGE` optionally overrides the image repository (default `opencode-devbox`). After bumping `VERSION`, run `make sync-examples` to update the pinned image tags in `examples/`. The `Dockerfile` ARGs intentionally have no defaults, so every build must go through Compose / `make` (or pass the args explicitly).

GitHub Actions (`.github/workflows/build.yml`) builds both architectures and pushes to Docker Hub (secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`) when a tag is pushed:

- `carlosgaro/opencode-devbox:${DEVBOX_VERSION}` — the devbox image (`make build-multiarch`).

`docker-compose.yaml` mounts:

- the working repo, mounted from `${PWD}` at `/workspace/${PROJECT_NAME}` (`PROJECT_NAME` is required — it names both the Compose project `opencode-devbox-${PROJECT_NAME}` and the container, and the stack fails fast if unset),
- `agents/`, `commands/`, `skills/`, `scripts/`, `opencode.jsonc`, `AGENTS.md`, and `profiles/` read-only into `/home/agent/.config/opencode/`,
- persistent volumes for `/home/agent` (tooling, OpenCode data/state) and `/workspace` (so git worktrees can be created as siblings of the repo).

The container runs `opencode serve` on port `4096`, reachable through the Traefik gateway at `http://<PROJECT_NAME>.docker.localhost`. An optional code-server service (`docker-compose-code.yaml`) shares the same home and workspace volumes and is reachable at `http://code-<PROJECT_NAME>.docker.localhost` (start the devbox first so the volumes exist). Hardening: non-root `agent` user (UID/GID `1000`), `read_only` root filesystem (with writable volumes for home and workspace plus a `/tmp` tmpfs), `cap_drop: ALL`, `no-new-privileges`, `pids_limit`, and fixed `mem_limit: 8g` / `cpus: 4.0`.

> **Security note:** `OPENCODE_SERVER_PASSWORD` is passed as a container environment variable and is therefore visible via `docker inspect`. OpenCode V2 uses the fixed username `opencode`; `OPENCODE_SERVER_USERNAME` is not read. Keep `.env` out of version control.

> **Using in a target repository:** copy `examples/docker-compose-devbox.yaml` into the target repository as `docker-compose-devbox.yaml`. It uses Compose `include:` to inherit `${HOME}/.config/opencode/docker-compose.yaml` (with `project_directory: .`) and overrides only project-specific settings (`working_dir`, `image`, `OPENCODE_PROFILE`, extra volumes/ports/env) and clears the inherited `build:` section (`build: !reset null`) so Compose never builds the target repository's own Dockerfile. It pulls the published image `carlosgaro/opencode-devbox:${DEVBOX_VERSION}`; if the Docker Hub repository is private, log in first with `docker login` (access token with read scope). To use a locally built image instead, set `image: opencode-devbox:<DEVBOX_VERSION>` after `make build`. Run it with `PROJECT_NAME=$(basename "$PWD") docker compose -f docker-compose-devbox.yaml up -d` (do not also pass `docker-compose.yaml`: `include:` already pulls in `${HOME}/.config/opencode/docker-compose.yaml`), or `make run-dev` (pass `COMPOSE_FILE=docker-compose-devbox.yaml` when the file is renamed). The pinned `image:` tag is synced with `VERSION` by `make sync-examples`.

> **code-server (optional):** the example also contains a commented include entry for `${HOME}/.config/opencode/docker-compose-code.yaml`. Uncomment it to enable the `code-server` service, which inherits the project name, network, hardening, and shared `home`/`workspace` volumes plus the `${PWD}:/workspace/${PROJECT_NAME}` bind mount of the working repo, and is reachable at `http://code-${PROJECT_NAME}.docker.localhost` (password `OPENCODE_SERVER_PASSWORD`, default `opencode`). Without the example, load both with `-f docker-compose.yaml -f docker-compose-code.yaml`; the base file alone omits code-server.

> **Build context:** `docker-compose.yaml` builds from `.` (this repository); `make build` (or `make build-multiarch`) is only needed for local development and the `sbx` workflow (`make sbx-build`), since target repositories pull the image published to Docker Hub by CI.

## Docker Sandboxes Devbox

An alternative to Compose, using [`sbx`](https://docs.docker.com/ai/sandboxes/) (Docker Sandboxes). Instead of a container it runs a microVM sandbox with its own Docker daemon, and it publishes the OpenCode server on a host loopback port rather than through Traefik.

- `sbxenv.yaml` defines the environment: `projectName`, `workspace`, `configDir`, `devboxVersion` (from `VERSION`), `profile` (`personal`/`work`), `serverPassword` (used by both OpenCode and code-server), ports `4096` and `8080`, and `2` CPUs / `4g` memory (`sandboxOptions`).
- `sbx/opencode-devbox/opencode-devbox.yaml` is a v3 sandbox kit (`schemaVersion: "3"`, `kind: workload`) that builds on top of the local `opencode-devbox:${DEVBOX_VERSION}` image (`FROM opencode-devbox:${DEVBOX_VERSION}`), reusing the exact same pre-baked toolchain as the Compose devbox, and starts `opencode serve` on `0.0.0.0:4096` as a background `lifecycle@1` `startup` hook (like code-server, so it also runs with `sbx env run --detach`). The attached agent session is a shell (`ENTRYPOINT ["/bin/bash"]`) and does not start a second OpenCode server.
- `sbx/code-server/code-server.yaml` is a v3 mixin (`kind: mixin`) that packages `code-server` from `codercom/code-server:${CODESERVER_VERSION}`, starts it in the background on port `8080` via `lifecycle@1`, publishes it with `port@1`, and keeps the sandbox running with `long-running@1`. It replaces the optional `docker-compose-code.yaml` service; there is no Traefik or shared Compose volume in `sbx` because it runs alongside `opencode` in the same sandbox.
- Run `make sbx-build` on first setup (and after `VERSION`/image updates) to build `opencode-devbox:<VERSION>` and load it into Docker Sandboxes via `sbx template load`.
- The config directory (`$HOME/.config/opencode` by default) is the workspace when running this repository's `sbxenv.yaml` (the repo is normally cloned there), or a read-only `additionalWorkspaces` entry in the target-repo example. Its contents are copied into `/home/agent/.config/opencode/` by the kit's `lifecycle@1` `install` hook (`cp -a`), so the same `opencode.jsonc`, agents, commands, skills, and profiles are used. Changes to the config require recreating the sandbox.
- `sbx` keeps the primary workspace at its host path; an `additionalWorkspaces` entry with `target: /workspace/${{ env.args.projectName }}` also exposes the repository at `/workspace/<projectName>`, and both OpenCode and code-server start there (`WORKSPACE_PATH`), matching the Compose devbox layout.
- Provider credentials (`com.docker.sandbox/credential@1`) can be enabled in `sbx/opencode-devbox/opencode-devbox.yaml` (includes a commented template for OpenAI) so they are injected by the sandbox proxy (`sbx secret set openai`).
- For target repositories, copy `examples/sbxenv-devbox.yaml` as `sbxenv-devbox.yaml` (unlike Compose, `sbxenv.yaml` has no `include:` keyword, so it points directly to the v3 kits at `${{ env.args.configDir }}/sbx/opencode-devbox` and `${{ env.args.configDir }}/sbx/code-server`, inheriting image, toolchain, default env, credentials, network policy, and CPU/RAM resources).

Prerequisites: `sbx` installed and signed in (`sbx login`). On Linux, local sandboxes also need KVM and membership in the `kvm` group; see the [installation guide](https://docs.docker.com/ai/sandboxes/install/).

```bash
make sbx-build                       # build devbox image and load into sbx
make sbx-plan                        # review the environment plan
make sbx-run                         # create/attach a shell with $PWD as workspace
make sbx-shell                       # shell inside the sandbox
make sbx-ports                       # show the published port
make sbx-stop                        # stop it
make sbx-rm                          # remove sandbox and its state
```

The OpenCode server is available at `http://localhost:4096` (username `opencode`) and code-server at `http://localhost:8080` (password `serverPassword`, default `opencode`). Both start on every sandbox boot via `lifecycle@1` `startup` hooks, and the `long-running@1` capability keeps the sandbox alive after sessions disconnect (including detached runs). Override defaults with `SBX_CONFIG_DIR`, `SBX_PROFILE`, `SBX_SERVER_PASSWORD`, `SBX_ENV_FILE`, or `SBX=...`.

With the Traefik gateway running, `make sbx-virtualhost` generates `dynamic/sandboxes.yml` (watched by Traefik) so each running sandbox exposing port `4096` is reachable at `http://<name>.sbx.localhost` (for example `http://myproject.sbx.localhost` for `opencode-devbox-myproject`).

> **Differences from Compose:** sandboxes do not join `traefik-net` (publish is loopback-only; use `sbx ports`, or opt into Traefik routing via `make sbx-virtualhost`), no named volumes (the sandbox persists until `sbx rm`, the workspace is a direct host mount), default resources are `2` CPUs / `4g` memory (vs. `4` CPUs / `8g` in Compose), and no container-level `read_only`/`cap_drop` hardening (isolation is the microVM boundary). Network egress is open (`**`) to match the Compose setup; narrow it in `sbx/opencode-devbox/opencode-devbox.yaml` if needed.
