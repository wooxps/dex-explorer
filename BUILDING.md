[Dex Explorer](README.md) / Building

# Building Dex Explorer

You need Git and Python 3. The MCP server has its own [Node.js setup](docs/mcp/SETUP.md).

## Build from source

```powershell
git clone https://github.com/wooxps/dex-explorer.git
cd dex-explorer
python build.py build
```

The build writes `out.lua` by default. Run `python build.py output` to see the output path or pass a new path to change it.

Run `python build.py` for the builder menu, or open `build.bat` on Windows.

## Development commands

Run these from the repo root:

| Command | Action |
| :--- | :--- |
| `python build.py build` | Build `out.lua`. |
| `python build.py watch` | Rebuild when a source file changes. Press Ctrl+C to stop. |
| `python build.py test` | Run the Luau tests and check the loader. |
| `python build.py check` | Check Luau compilation. |
| `python build.py format --check` | Check formatting without changing files. |
| `python build.py lint` | Check for common code errors. |
| `python build.py setup` | Install Luau, StyLua, and Selene under `.tools/bin`. |

The test command downloads Luau if needed. Tool versions are listed in [tools.lock.json](tools.lock.json).

## Source layout

| Path | Contents |
| --- | --- |
| [main.lua](main.lua) | Startup, settings, and the tool menu |
| [src/Apps](src/Apps) | Dex tools |
| [src/Shared](src/Shared) | Shared UI and runtime code |
| [src/Runtime](src/Runtime) | Hosted loader |
| [mcp](mcp) | Dex MCP server |
| [tests](tests) | Tests and fixtures |

Each `.lua` file under `src` needs a unique filename. The loader uses that name, without the extension, as the module name.

Run `python scripts/package_runtime.py` to generate the hosted files in `dist/github`. This also updates the root `manifest.json`.

## Performance reports

To rerun the README comparison with original Dex:

```powershell
python build.py setup --tools luau
python tests/benchmark_dex.py
```

The benchmark downloads two source files from a fixed original Dex commit and compares their search and syntax coloring functions with the local source. It checks that both searches return the same objects and saves the measurements to `.build/original-dex-benchmark.json`. Use `--runs` to change the sample count or `--luau` to choose a Luau executable.

For a comparison between the two recent Dex Explorer search builds, run `python tests/benchmark_explorer_scan.py`. That saves `.build/explorer-scan-benchmark.json` and accepts `--before` and `--after` commit references. A shallow clone needs both commits fetched first.

To inspect performance in a running Dex session:

```luau
getgenv().DexPlus.Main.Performance.Snapshot()
```

The report contains Dex counters and recent slow frames. Frame timings cover the whole Roblox client.

## Publishing

To publish to `wooxps/dex-explorer`, sign in through Git Credential Manager with an account that has push access, then run:

```powershell
python scripts/publish_github.py --publish --message "Update Dex"
```

The script runs the tests and commits the source. It then updates `loader.lua` to use that commit and pushes `main`.

If you're only editing docs, commit and push normally.

## Studio property visibility

Dex reads category names from property metadata. A new row in a category covered by `WhenCategory` inherits that category’s visibility rule. A more specific field rule takes precedence. When the category is unavailable, Dex uses the fallback names in `PropertyVisibility.lua`.

On Windows, the publish command can compare the installed Studio Properties filters against a local baseline. To enable this optional check, run the following commands from the repository root.

```powershell
python -m pip install --target .tools/studio-properties capstone==5.0.9
python scripts/check_studio_properties.py
```

The first scan records `.tools/studio-properties.json`. Later scans write a comparison to `.build/studio-properties.json`. Use `--studio` to select a particular RobloxStudioBeta.exe. After reviewing any changes, run `python scripts/check_studio_properties.py --accept` to replace the baseline.

The check reads the local Windows Studio file without running it. It looks for property references, possible category names and changes to the code that filters rows. A compiler update can change a filter's signature without changing its behavior. Changes inside helper functions, runtime flags and unrelated Studio plugins can go undetected. The report is advisory and never edits the rules.

## Workspace files

Dex Explorer keeps its settings in `dex-explorer/settings.json` inside the executor workspace. Plugins, macros, layouts, and caches also live under `dex-explorer/`.

<details>
<summary>Migrating from an older version</summary>

To move your Dex Explorer data from the old `dex/` folder:

1. Close Dex and copy the files you want to keep into `dex-explorer/`.
2. Put `.dexplugin` files in `dex-explorer/plugins/`, then install them from the menu.
3. If you have a settings backup from Dex Explorer, copy it to `dex-explorer/settings.json` while Dex is closed.

If an older Dex build gives a `ShowAttributes` error, close Roblox and rename `DexSettings.json` in the executor workspace to `DexSettings.backup.json`. Start the older Dex again to use its defaults.

</details>

## Licenses

- [Luau](docs/LUAU-LICENSE.txt)
- [UniversalSynSaveInstance](docs/USSI-LICENSE.txt)
- [React Lua](src/Packages/React/THIRD_PARTY_NOTICES.md)
- [Luau RegEx](src/Packages/Regex/LICENSE)

---

[Readme](README.md) · [User guide](docs/USAGE.md) · [Plugins](docs/PLUGINS.md) · [Dex MCP](docs/mcp/SETUP.md)
