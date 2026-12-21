[Dex Explorer](../../README.md) / Dex MCP

# Dex MCP

Use Dex from Codex or another MCP client on the same PC as Roblox.

[Build](#1-build-the-server) · [Configure](#2-configure-your-mcp-client) · [Pair](#3-pair-dex) · [Permissions](#permissions-and-activity) · [Troubleshooting](#troubleshooting)

## 1. Build the server

Install [Rust and Cargo](https://rustup.rs/) and [Node.js](https://nodejs.org/) 22 or newer. On Windows, use the MSVC toolchain with the Visual Studio C++ build tools. Clone the repo and build both parts of the server.

```powershell
git clone https://github.com/wooxps/dex-explorer.git
cd dex-explorer/mcp
npm ci --ignore-scripts
npm run build
```

If you already have the repo, start in its `mcp` folder and run the two npm commands. Rust handles MCP over stdio, including initialization, the tool catalog, request IDs and cancellation. A single Node worker runs the existing tool handlers, validates their inputs and manages the local connection to Dex.

Keep `mcp/dist/dex-mcp.exe` and the matching `dex-tools-*.mjs` worker together. The build prints the worker filename. On macOS and Linux the binary is `dex-mcp`. You can still build the original Node server alone with `npm run build:node` and launch it with `node dist/dex-mcp.mjs`.

## 2. Configure your MCP client

Add `dex_mcp` as a stdio server. Your MCP client starts it.

Replace `C:\Tools\dex-explorer` with your repo folder. Change the Node path if needed. If Node is on your MCP client's PATH, you can omit the entire `args` setting.

<details>
<summary>Codex</summary>

Add this to `%USERPROFILE%\.codex\config.toml`.

```toml
[mcp_servers.dex_mcp]
command = 'C:\Tools\dex-explorer\mcp\dist\dex-mcp.exe'
args = ['--node', 'C:\Program Files\nodejs\node.exe']
```

</details>

<details>
<summary>Claude Desktop</summary>

Open `%APPDATA%\Claude\claude_desktop_config.json` and add the `dex_mcp` entry under `mcpServers`.

```json
{
  "mcpServers": {
    "dex_mcp": {
      "command": "C:\\Tools\\dex-explorer\\mcp\\dist\\dex-mcp.exe",
      "args": ["--node", "C:\\Program Files\\nodejs\\node.exe"]
    }
  }
}
```

</details>

Save the config, then restart your MCP client or reload its servers. Dex tools should now appear in the client.

## 3. Pair Dex

1. In Roblox, open **Dex MCP**, then go to **Connection**.
2. Ask your MCP client to run `dex_create_pairing` and show the full code.
3. Click **Paste & Connect**, or enter the code and click **Connect**. Codes work once and expire after two minutes.
4. Select an object in Explorer, then ask the client: **"Show my current Dex selection."**

If several Roblox sessions are paired, use `dex_list_sessions` to choose one before running commands.

## Finding a tool

When the right command is unclear, ask the client to call `dex_suggest_tools` with a short task in `search`, such as “show properties of the selected object”. Suggestions for common tasks include a brief description and the names of required and optional inputs. Optional session and command IDs are left out of those hints.

- Pass `sessionId` to narrow suggestions to the paired session's grants, enabled tools and advertised commands. The filter updates when these change.
- Use `dex_tool_schema` for the exact input types and constraints of one command. For common tools, `getSelection`, `get-selection` and `dex_get_selection` all resolve to the same command.
- Use `dex_list_tools` for a paginated keyword search or the full catalog. Both search tools accept `category`, `sessionId` and `limit`.

Discovery runs locally and never executes a suggested command. Your MCP client's own tool search may rank tools differently.

## Keeping a long session manageable

Each connection starts in `normal` mode. The four tools below take the paired `sessionId` and require Inspect.

### Shorter replies

`normal` keeps supported JSON results up to 8 KiB intact and previews larger ones. Use `dex_set_response_mode` to change `detail` to `compact` for 2 KiB previews or `full` for complete replies. Both preview modes include a `resultId`. A shortened reply reports its original size and what was omitted. The settings apply to Dex results. Your MCP client manages the chat history.

`dex_read_result` reads a retained reply without sending the command again. Use the `resultId` or a completed native Inspect command's `commandId`.

- For the complete retained payload, request `detail` of `full`. This cannot recover data the original tool omitted.
- To read a portion, set `path` to a JSON Pointer such as `/rows`, choose `fields` such as `["name", "className"]`, and set `limit`. Pass `page.nextOffset` as the next `offset` until it is null. Pages count array items, object fields or text characters.
- To see what changed, pass the older result ID as `since` and the newer one as `resultId`. Both observations must use the same tool and inputs. Changes are reported by key or array index at the selected path.

The broker keeps the last 32 command outcomes. Supported imported reads have a separate 16-result cache in preview modes. Reconnecting clears access to prior result IDs and resets the mode to `normal`.

### Picking up where you left off

`dex_resume_session` returns recent activity and any saved checkpoint. Dex groups consecutive calls with matching inputs and outcomes, keeping the latest counts, errors and available result IDs. The summary keeps up to 32 groups and reports how many calls are outside the requested window. The detailed session log keeps 64 calls.

Ask your client to **save a Dex checkpoint with the goal, verified findings, assumptions, finished work and next steps**. Use `dex_session_checkpoint` with `operation` set to `save`, an `objective` and optional lists named `verified`, `assumptions`, `completed` and `remaining`. Each save replaces the previous notes for the paired Roblox user and place under `~/.dex-explorer/checkpoints/`. Keep credentials out of notes. Use `clear` to delete the checkpoint.

After pairing again, ask your client to **resume this Dex session**. When `needsRevalidation` is true, verify the saved findings and get fresh object IDs before acting. Only explicitly saved notes carry over between connections.

## Permissions and activity

| Permission | Access | Default |
| :--- | :--- | :--- |
| **Inspect** | Read objects and client data. | On while paired |
| **Edit objects** | Change objects in the current Roblox session. | Off |
| **Run code** | Execute Luau with your executor's permissions. | Off |

All commands start enabled. Use **Commands** to disable individual tools. Permissions still apply to enabled commands.

In **Activity**, click a call to inspect its arguments and result. Click the connection status to pause or disconnect.

Dex connects over localhost. Your MCP client may send tool results to its model provider. Logs come from the Roblox client. Clearing them empties Dex's buffer without clearing Roblox Output.

## Troubleshooting

| Problem | Check |
| :--- | :--- |
| Dex tools do not appear | Confirm the executable and Node paths. Rebuild if the worker file is missing, then reload your MCP client. |
| Dex cannot connect | Confirm the server is running through your MCP client and your executor supports HTTP and WebSockets. Request a fresh pairing code. |
| A command is denied | Check its switch under **Commands** and its required permission under **Connection**. |

## Updating

Stop Dex MCP before replacing an active Windows executable. Pull the latest repo changes and run these commands from `mcp`.

```powershell
npm ci --ignore-scripts
npm run build
```

Reload the MCP server in your client and pair Dex again. Run `npm test` from `mcp` to check the server.

Use `npm run benchmark` to compare the Rust and Node hosts. It alternates fresh processes, reports the median of seven runs and uses a local mock client for Explorer selection. It does not measure Roblox rendering or network latency.

Adapted tools retain the [Executor MCP license](../../mcp/third-party/executor-mcp/LICENSE).

---

[Readme](../../README.md) · [User guide](../USAGE.md) · [Plugins](../PLUGINS.md) · [Building](../../BUILDING.md)
