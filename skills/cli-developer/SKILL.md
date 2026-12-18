---
name: cli-developer
description: Use when building CLI tools, implementing argument parsing, or adding interactive prompts. Invoke for parsing flags and subcommands, displaying progress bars and spinners, generating bash/zsh/fish completion scripts, CLI design, shell completions, and cross-platform terminal applications using commander, click, typer, or cobra.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: cli-developer

Design and implement fast, ergonomic, cross-platform command-line interfaces with consistent flag conventions, interactive/non-interactive support, and shell completions.

## Prerequisites

- Target language runtime and CLI framework identified (Node.js with `commander`/`yargs`, Python with `click`/`typer`/`argparse`, or Go with `cobra`/`viper`).
- Expected command hierarchy, flags, and target platforms (Linux, macOS, Windows).

## Procedure

1. **Analyze UX** — Identify user workflows, command hierarchy, and common tasks. Validate by listing all commands and their expected `--help` output before writing code.
2. **Design commands** — Plan subcommands, flags, arguments, and configuration precedence (flags > env vars > config files > defaults). Confirm flag naming is consistent and no existing signatures are broken.
3. **Implement** — Build with the appropriate CLI framework for the language (see Reference Guide). After wiring up commands, run `<cli> --help` to verify help text renders correctly and `<cli> --version` to confirm version output.
4. **Polish** — Add shell completions, actionable error messages, and progress indicators. Verify TTY detection for color output and graceful `SIGINT` handling.
5. **Test** — Run cross-platform smoke tests and benchmark startup time (target: `<50ms`).

### Quick-Start Example (Node.js / commander)

```js
#!/usr/bin/env node
// npm install commander
const { program } = require("commander");

program.name("mytool").description("Example CLI").version("1.0.0");

program
  .command("greet <name>")
  .description("Greet a user")
  .option("-l, --loud", "uppercase the greeting")
  .action((name, opts) => {
    const msg = `Hello, ${name}!`;
    console.log(opts.loud ? msg.toUpperCase() : msg);
  });

program.parse();
```

For Python (`click`/`typer`) and Go (`cobra`) quick-start examples, see `references/python-cli.md` and `references/go-cli.md`.

## Reference Guide

Load detailed guidance based on context:

| Topic           | Reference                       | Load When                                |
| --------------- | ------------------------------- | ---------------------------------------- |
| Design Patterns | `references/design-patterns.md` | Subcommands, flags, config, architecture |
| Node.js CLIs    | `references/node-cli.md`        | commander, yargs, inquirer, chalk        |
| Python CLIs     | `references/python-cli.md`      | click, typer, argparse, rich             |
| Go CLIs         | `references/go-cli.md`          | cobra, viper, bubbletea                  |
| UX Patterns     | `references/ux-patterns.md`     | Progress bars, colors, help text         |

## Rules

### Must Do

- Keep startup time under 50ms.
- Provide clear, actionable error messages.
- Support `--help` and `--version` flags.
- Use consistent flag naming conventions.
- Handle `SIGINT` (`Ctrl+C`) gracefully.
- Validate user input early.
- Support both interactive and non-interactive modes.
- Test on Windows, macOS, and Linux.

### Must Not Do

- **Block on synchronous I/O unnecessarily** — use async reads or stream processing instead.
- **Print diagnostics to stdout when output will be piped** — write logs and diagnostics to `stderr`.
- **Use colors when output is not a TTY** — detect before applying color:

  ```js
  // Node.js
  const useColor = process.stdout.isTTY;
  ```

  ```python
  # Python
  import sys
  use_color = sys.stdout.isatty()
  ```

  ```go
  // Go
  import "golang.org/x/term"
  useColor := term.IsTerminal(int(os.Stdout.Fd()))
  ```

- **Break existing command signatures** — treat flag/subcommand renames as breaking changes.
- **Require interactive input in CI/CD environments** — always provide non-interactive fallbacks via flags or environment variables.
- **Hardcode paths or platform-specific logic** — use `os.homedir()` / `os.UserHomeDir()` / `Path.home()` instead.
- **Ship without shell completions** — generate bash/zsh/fish completions via the CLI framework.

## Output

1. Command structure (main entry point and subcommands).
2. Configuration handling (files, environment variables, flags).
3. Core implementation with error handling and TTY/signal support.
4. Shell completion scripts if applicable.
5. Brief explanation of UX decisions.
