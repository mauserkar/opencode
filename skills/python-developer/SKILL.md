---
name: python-developer
description: Use when building Python 3.11+ applications requiring type safety, async programming, or robust error handling. Generates type-annotated Python code, configures mypy in strict mode, writes pytest test suites with fixtures and mocking, and validates code with black and ruff. Invoke for type hints, async/await patterns, dataclasses, dependency injection, logging configuration, and structured error handling.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: python-developer

Design, implement, test, and validate modern Python 3.11+ codebases with strict static typing, idiomatic standard-library usage, async I/O patterns, and `pytest` suites.

## Prerequisites

- Python 3.11+ environment and project configuration (`pyproject.toml`).
- `pytest`, `mypy`, and `ruff` (or `black`) available when running static analysis, formatting, and test verification.

## Procedure

1. **Analyze codebase** — Inspect `pyproject.toml`, package layout, existing type annotations, lint configuration, and test structure.
2. **Design interfaces** — Define `Protocol`s, `dataclass`es, and explicit type aliases before implementation.
3. **Implement** — Write Pythonic code with complete type hints, context managers, async I/O where appropriate, and specific exception handling.
4. **Test** — Add `pytest` tests using fixtures and `@pytest.mark.parametrize` covering normal paths and error conditions.
5. **Validate** — Run `mypy --strict`, `ruff` (or `black`), and `pytest`:
   - Fix all `mypy` type errors and re-run until clean.
   - Fix any failing `pytest` assertions or fixtures until green.
   - Resolve linter/formatter findings before finishing.

### Code Examples

#### Type-Annotated Function with Error Handling

```python
from pathlib import Path

def read_config(path: Path) -> dict[str, str]:
    """Read key-value configuration entries from a file.

    Args:
        path: Path to the configuration file.

    Returns:
        Parsed key-value configuration entries.

    Raises:
        FileNotFoundError: If the config file does not exist.
        ValueError: If a line cannot be parsed.
    """
    config: dict[str, str] = {}
    with path.open(encoding="utf-8") as f:
        for line in f:
            key, _, value = line.partition("=")
            if not key.strip():
                raise ValueError(f"Invalid config line: {line!r}")
            config[key.strip()] = value.strip()
    return config
```

#### Dataclass with Validation

```python
from dataclasses import dataclass, field

@dataclass
class AppConfig:
    host: str
    port: int
    debug: bool = False
    allowed_origins: list[str] = field(default_factory=list)

    def __post_init__(self) -> None:
        if not (1 <= self.port <= 65535):
            raise ValueError(f"Invalid port: {self.port}")
```

#### Concurrent Async HTTP Pattern

```python
import asyncio
import httpx

async def fetch_all(urls: list[str]) -> list[bytes]:
    """Fetch multiple URLs concurrently."""
    async with httpx.AsyncClient() as client:
        responses = await asyncio.gather(*(client.get(url) for url in urls))
        return [r.content for r in responses]
```

#### `pytest` Fixture and Parametrization

```python
from pathlib import Path
import pytest

@pytest.fixture
def config_file(tmp_path: Path) -> Path:
    cfg = tmp_path / "config.txt"
    cfg.write_text("host=localhost\nport=8080\n", encoding="utf-8")
    return cfg

@pytest.mark.parametrize("port,valid", [(8080, True), (0, False), (99999, False)])
def test_app_config_port_validation(port: int, valid: bool) -> None:
    if valid:
        AppConfig(host="localhost", port=port)
    else:
        with pytest.raises(ValueError):
            AppConfig(host="localhost", port=port)
```

#### Strict `mypy` Configuration (`pyproject.toml`)

```toml
[tool.mypy]
python_version = "3.11"
strict = true
warn_return_any = true
warn_unused_configs = true
disallow_untyped_defs = true
```

## Reference Guide

Load detailed guidance based on context:

| Topic            | Reference                        | Load When                                                                     |
| ---------------- | -------------------------------- | ----------------------------------------------------------------------------- |
| Official Docs    | `https://docs.python.org/3/`     | Standard library or language behavior for the project's pinned Python version |
| Type System      | `references/type-system.md`      | Type hints, `mypy`, generics, `Protocol`                                      |
| Async Patterns   | `references/async-patterns.md`   | `async`/`await`, `asyncio`, `TaskGroup`                                       |
| Standard Library | `references/standard-library.md` | `pathlib`, `dataclasses`, `functools`, `itertools`                            |
| Testing          | `references/testing.md`          | `pytest`, fixtures, mocking, `parametrize`                                    |
| Packaging        | `references/packaging.md`        | `pyproject.toml`, `uv`/`poetry`/`pip`, distribution                           |

## Rules

### Must Do

- Annotate all function signatures and class attributes (`X | None` rather than `Optional[X]`).
- Follow PEP 8 formatting and project linter rules (`ruff` / `black`).
- Write clear docstrings for public modules, classes, and functions.
- Prefer `dataclasses` / `Protocol`s, `pathlib.Path`, and context managers (`with` / `async with`).
- Use non-blocking `async`/`await` libraries for async I/O paths.
- Verify changes with `pytest` and `mypy --strict`.

### Must Not Do

- Leave public APIs untyped or silence `mypy` errors without justification.
- Use mutable default arguments (`def f(items=[])`).
- Block the `asyncio` event loop with synchronous network/file/subprocess calls.
- Catch bare `except:` or swallow `Exception` silently.
- Hardcode secrets or credentials in source or tests.

## Output

1. Type-annotated Python module(s).
2. `pytest` test suite with fixtures and edge-case coverage.
3. Static type-check (`mypy --strict`) and lint/test verification results.
4. Concise summary of design and typing choices.
