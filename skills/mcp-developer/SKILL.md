---
name: mcp-developer
description: Use when building, debugging, or extending MCP servers or clients that connect AI systems with external tools and data sources. Invoke to implement tool handlers, configure resource providers, set up stdio/HTTP/SSE transport layers, validate schemas with Zod or Pydantic, debug protocol compliance issues, or scaffold complete MCP server/client projects using TypeScript or Python SDKs.
license: MIT
metadata:
  version: "1.1.0"
---

# Skill: mcp-developer

Design, implement, test, and harden Model Context Protocol (MCP) servers and clients in TypeScript or Python across `stdio` and HTTP/streamable-HTTP transports.

## Prerequisites

- Target SDK runtime: TypeScript/Node.js (`@modelcontextprotocol/sdk`, `zod`) or Python (`mcp` / `FastMCP`, `pydantic`).
- External API/data-source specification and transport requirement (`stdio` for local subprocesses, `streamable-http`/SSE for remote servers).

## Procedure

1. **Analyze requirements** — Identify external data sources, required tools/resources/prompts, trust boundaries, and target MCP clients.
2. **Initialize project** — Scaffold with `@modelcontextprotocol/sdk` (TypeScript) or `mcp` / `FastMCP` (Python).
3. **Design protocol surface** — Define resource URI schemes, strict tool input schemas (Zod or Pydantic), and clear tool descriptions.
4. **Implement** — Register async tool and resource handlers, wire the transport (`stdio` or HTTP), and ensure logs go to `stderr` (never corrupting `stdio` JSON-RPC frames).
5. **Test** — Verify JSON-RPC 2.0 compliance (`npx @modelcontextprotocol/inspector` or automated client tests): confirm tools list cleanly, schemas reject invalid inputs, and errors return structured responses. Fix any schema or serialization failures and re-test.
6. **Harden & deploy** — Configure authentication, rate limiting, timeouts, and environment-based secrets before deployment.

### Minimal Working Examples

#### TypeScript — Tool & Resource with Zod Validation

```typescript
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";

const server = new McpServer({ name: "my-server", version: "1.1.0" });

server.tool(
  "get_weather",
  "Fetch current weather for a location",
  {
    location: z.string().min(1).describe("City name or coordinates"),
    units: z.enum(["celsius", "fahrenheit"]).default("celsius"),
  },
  async ({ location, units }) => {
    const data = await fetchWeather(location, units);
    return {
      content: [{ type: "text", text: JSON.stringify(data) }],
    };
  },
);

server.resource("config://app", "Application configuration", async (uri) => ({
  contents: [
    {
      uri: uri.href,
      text: JSON.stringify(getConfig()),
      mimeType: "application/json",
    },
  ],
}));

const transport = new StdioServerTransport();
await server.connect(transport);
```

#### Python — FastMCP Server with Pydantic Validation

```python
import json
from mcp.server.fastmcp import FastMCP
from pydantic import BaseModel, Field

mcp = FastMCP("my-server")

class WeatherInput(BaseModel):
    location: str = Field(..., min_length=1, description="City name or coordinates")
    units: str = Field("celsius", pattern="^(celsius|fahrenheit)$")

@mcp.tool()
async def get_weather(location: str, units: str = "celsius") -> str:
    """Fetch current weather for a location."""
    inp = WeatherInput(location=location, units=units)
    data = await fetch_weather(inp.location, inp.units)
    return json.dumps(data)

@mcp.resource("config://app")
async def app_config() -> str:
    """Expose application configuration as a resource."""
    return json.dumps(get_config())

if __name__ == "__main__":
    mcp.run()  # defaults to stdio transport
```

## Reference Guide

Load detailed guidance based on context:

| Topic          | Reference                      | Load When                              |
| -------------- | ------------------------------ | -------------------------------------- |
| Protocol       | `references/protocol.md`       | Message types, lifecycle, JSON-RPC 2.0 |
| TypeScript SDK | `references/typescript-sdk.md` | Building servers/clients in Node.js    |
| Python SDK     | `references/python-sdk.md`     | Building servers/clients in Python     |
| Tools          | `references/tools.md`          | Tool definitions, schemas, execution   |
| Resources      | `references/resources.md`      | Resource providers, URIs, templates    |

## Rules

### Must Do

- Follow JSON-RPC 2.0 framing and MCP lifecycle negotiation strictly.
- Validate every tool argument and URI parameter with Zod or Pydantic schemas.
- Keep `stdout` reserved exclusively for JSON-RPC messages when using `stdio` transport (log to `stderr`).
- Implement timeouts, structured error handling, and input sanitization on external calls.
- Require authentication, authorization, and rate limiting on networked MCP transports.
- Test tool discovery, valid calls, and error paths before shipping.

### Must Not Do

- Accept unvalidated tool inputs or pass raw user arguments into shell/SQL/JQL queries.
- Expose secrets, tokens, or unauthorized local files through MCP resources or error messages.
- Block the async event loop with synchronous I/O inside handlers.
- Hardcode API credentials in source or MCP client configurations.

## Output

1. MCP server/client implementation module.
2. Validated tool, resource, and prompt schema definitions.
3. Transport and runtime configuration (without hardcoded secrets).
4. Verification steps and brief design rationale.
