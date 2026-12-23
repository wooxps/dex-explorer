<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/dex-cover.png">
    <img src="docs/dex-cover-light.png" width="760" alt="Dex Explorer">
  </picture>
</p>

<p align="center">An in-game Explorer for Roblox</p>

<p align="center">
  <a href="https://luau.org/"><img src="https://img.shields.io/badge/language-Luau-5e6ad2?style=flat-square" alt="Language: Luau"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-64748b?style=flat-square" alt="License: MIT"></a>
</p>

<p align="center">
  <a href="#run-dex"><strong>Run Dex</strong></a>
  &nbsp;·&nbsp;
  <a href="https://wooxps.github.io/dex-explorer-docs/docs/using-dex/">User guide</a>
  &nbsp;·&nbsp;
  <a href="https://wooxps.github.io/dex-explorer-docs/docs/data-inspector/">Data Inspector</a>
  &nbsp;·&nbsp;
  <a href="https://wooxps.github.io/dex-explorer-docs/docs/plugins/">Plugins</a>
  &nbsp;·&nbsp;
  <a href="https://wooxps.github.io/dex-explorer-docs/docs/dex-mcp/">Dex MCP</a>
</p>

## Run Dex

Paste this into your executor.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/wooxps/dex-explorer/main/loader.lua"))()
```

<p align="center">
  <a href="docs/explorer-preview.webp">
    <img src="docs/explorer-preview.webp" width="760" alt="Explorer search results and the Properties panel in Roblox">
  </a>
</p>

## Features

- [Explorer and Properties](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#explorer-and-properties): search the hierarchy and edit one or many objects.
- [Script Editor](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#script-editor): autocomplete, hover docs, formatting, and go to definition.
- [Find in Place](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#find-in-place): search across scripts.
- [Data Inspector](https://wooxps.github.io/dex-explorer-docs/docs/data-inspector/): inspect accessible live values, threads, functions, and references. Source-only matches are static.
- [Assets and 3D Viewer](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#assets-and-3d-previews): preview assets and models.
- [Save Instance](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#save-instance) and [Input Macros](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/#input-macros).
- [Plugins](https://wooxps.github.io/dex-explorer-docs/docs/plugins/) and [Dex MCP](https://wooxps.github.io/dex-explorer-docs/docs/dex-mcp/).

See the [user guide](https://wooxps.github.io/dex-explorer-docs/docs/using-dex/) for Terminal, Transform Tools, Reconstructor, and other tools.

## Performance

Local Luau CLI benchmark against [original Dex](https://github.com/LorekeeperZinnia/Dex):

| Task | Original Dex | Dex Explorer | Improvement |
| :--- | ---: | ---: | :--- |
| Find objects by name among 70,000 objects | 42.93 ms | 1.55 ms | **27.7× faster** |
| Repeat a search with 70,000 matches | 64.92 ms | 0.0103 ms | **6,315× faster** |
| Update syntax colors after an edit in a 10,000 line script | 19.25 ms | 0.00271 ms | **7,104× faster** |

Simulated objects, with the search index ready. These are function timings, not gameplay FPS.

<details>
<summary>Benchmark details</summary>

Each column reports the median of nine runs of the same Luau CLI benchmark on an Intel Core i7-12700H. The original Dex functions come from [d6286cf](https://github.com/LorekeeperZinnia/Dex/commit/d6286cf27c77af749ad515d517d2500330f63ff2).

- **Name search:** a different search each run, with the same 70,000 simulated parts in both versions. Both return the same objects. Dex Explorer's initial index build is excluded.
- **Repeat search:** an unchanged query returning all 70,000 parts. Dex Explorer reuses its previous results; original Dex scans again.
- **Syntax colors:** ordinary edits near the start of a 10,000 line script. This measures updating the colors, not autocomplete or the rest of the editor.

Sorting, frame waits, and UI rendering are excluded. Results vary by game, executor, and hardware.

[Recorded results](tests/fixtures/original-dex-benchmark.json) · [Run the benchmark](https://wooxps.github.io/dex-explorer-docs/docs/building/#performance-reports) · [Benchmark source](tests/benchmark_dex.py)

</details>

## Documentation

[Read the docs](https://wooxps.github.io/dex-explorer-docs/) for guides, the plugin API, MCP setup, and building from source.

## Help

[Report a bug](https://github.com/wooxps/dex-explorer/issues/new) with the steps to reproduce it, your executor, and the error text. For UI bugs, include a screenshot or recording.

## Credits

Developed by [Wooxps](https://github.com/wooxps).

Based on [Dex++ by Chillz](https://github.com/AZYsGithub/DexPlusPlus) and [Moon's Dex](https://github.com/LorekeeperZinnia/Dex). [MIT License](LICENSE).
