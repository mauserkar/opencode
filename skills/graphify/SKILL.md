---
name: graphify
description: Turns a repository (code, docs, SQL schemas, configs) into a queryable knowledge graph and interactive graph visualizations. Use when the user asks to map or graph a codebase, generate architecture or dependency graphs, visualize how modules connect, build or refresh a knowledge graph, or answer codebase questions using graphify (query, path, explain, exports).
metadata:
  version: "1.1.0"
---

# Skill: graphify

Use the `graphify` CLI (upstream: [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify))
to build a local knowledge graph, query it, and export interactive
visualizations. Parsing is deterministic (tree-sitter), runs locally, and needs
no model or API key in code-only mode.

## Output location (mandatory)

**Always** store Graphify outputs in `docs/graphify/` inside the repository
root, never in the default `graphify-out/`.

- Run every command from the repository root with `GRAPHIFY_OUT=docs/graphify`.
- Do **not** use `extract --out <dir>`: it appends the output folder name under
  `<dir>` (for example `docs/graphify/`). `GRAPHIFY_OUT` alone sets the exact
  folder.
- Pass `--graph docs/graphify/graph.json` to read/export commands.
- The Docker devbox already sets `GRAPHIFY_OUT=docs/graphify`; outside the
  devbox, set it explicitly on every invocation (as shown below).

## Prerequisites

- `graphify --version` must work. It is preinstalled in the Docker devbox
  image (`graphifyy` in its own `uv` tool environment). Outside the devbox:
  `uv tool install graphifyy` (requires Python 3.11.5-3.14).
- Run commands from the repository root; `.gitignore` and `.graphifyignore`
  are honored, and nested `node_modules`/build directories are skipped.

## Procedure

### 1. Build the graph (code-only, local, no model)

```bash
GRAPHIFY_OUT=docs/graphify graphify extract . --code-only
GRAPHIFY_OUT=docs/graphify graphify cluster-only . --no-label
```

- `cluster-only . --no-label` writes `docs/graphify/GRAPH_REPORT.md` and
  `docs/graphify/graph.html`; drop `--no-label` only if an LLM backend is
  configured and the user wants model-named communities.
- `--mode deep` adds richer `INFERRED` edges; `--no-gitignore` / `--exclude`
  adjust what is scanned.
- For documents/papers/images (requires a configured model backend):
  `GRAPHIFY_OUT=docs/graphify graphify extract . --backend <backend>` only if
  the user asks.

### 2. Visualize / export

```bash
GRAPHIFY_OUT=docs/graphify graphify export html --graph docs/graphify/graph.json
GRAPHIFY_OUT=docs/graphify graphify export callflow-html \
    --graph docs/graphify/graph.json --output docs/graphify/callflow.html
GRAPHIFY_OUT=docs/graphify graphify tree \
    --graph docs/graphify/graph.json --output docs/graphify/GRAPH_TREE.html
GRAPHIFY_OUT=docs/graphify graphify export wiki --graph docs/graphify/graph.json
GRAPHIFY_OUT=docs/graphify graphify export obsidian \
    --graph docs/graphify/graph.json --dir docs/graphify/obsidian
GRAPHIFY_OUT=docs/graphify graphify export graphml --graph docs/graphify/graph.json
```

`export svg` requires the `svg` extra (`uv tool install "graphifyy[svg]"`).
All outputs must stay under `docs/graphify/`.

### 3. Query the graph

```bash
GRAPHIFY_OUT=docs/graphify graphify query "auth database" --budget 1000 \
    --graph docs/graphify/graph.json
GRAPHIFY_OUT=docs/graphify graphify path "ServiceA" "ServiceB" \
    --graph docs/graphify/graph.json
GRAPHIFY_OUT=docs/graphify graphify explain "SymbolName" \
    --graph docs/graphify/graph.json
GRAPHIFY_OUT=docs/graphify graphify god-nodes --top 10 \
    --graph docs/graphify/graph.json
```

- `query` matches words in node labels: use symbol or file names, not full
  sentences. Exit code `3` means the name is ambiguous (candidates printed);
  `4` means no matching node.
- `path` follows edge direction by default; add `--undirected` if no directed
  path exists. `explain --all` lists every neighbor.
- Every edge is tagged `EXTRACTED` (read from source), `INFERRED` (resolver),
  or `AMBIGUOUS`; prefer `EXTRACTED` claims and flag the others.

### 4. Keep the graph current

```bash
GRAPHIFY_OUT=docs/graphify graphify update .
GRAPHIFY_OUT=docs/graphify graphify update . --force   # after deleting files
```

Ask before installing git hooks (`graphify hook install`) or adding
`graphify update` to automation.

## Outputs

`docs/graphify/` contains `graph.json` (machine-readable graph used by all
commands), `graph.html` (interactive browser view), `GRAPH_REPORT.md`
(communities, hubs, suggested questions), `manifest.json`, `cache/`, and any
requested exports. If the user commits the graph files, suggest adding
`docs/graphify/cache/` to the repository's `.gitignore`; do not edit or commit
them on your own.

## Rules

- Always set `GRAPHIFY_OUT=docs/graphify` and target `docs/graphify/graph.json`;
  never write to `graphify-out/`.
- Do not run `--force`, delete the output directory, or commit generated files
  unless the user asks.
- Default to local code-only extraction; only use a model backend when the
  user requests document/image extraction and a backend is configured.
- Report the actual command outputs/exit codes; if a command fails, relay
  the error instead of retrying with different flags silently.
