[Dex Explorer](../README.md) / User guide

# Using Dex

Hover over an icon in the main menu to see the tool's name. Open a tool from there, then drag its header or borders to move or resize it.

- [Explorer and Properties](#explorer-and-properties)
- [Script Editor](#script-editor)
- [Find in Place](#find-in-place)
- [Data Inspector](#data-inspector)
- [Assets and 3D previews](#assets-and-3d-previews)
- [Save Instance](#save-instance)
- [Input Macros](#input-macros)
- [Transform Tools](#transform-tools)
- [Terminal](#terminal)
- [Reconstructor](#reconstructor)
- [Settings and saved files](#settings-and-saved-files)
- [Plugins and Dex MCP](#plugins-and-dex-mcp)

## Explorer and Properties

Select an object in Explorer to show its properties. Select several objects to change their properties together.

Right-click a property name or value to open its menu. **Copy Value** uses the displayed formatting and copies strings in full. **Copy Value as Luau** copies a paste-ready expression, such as `Color3.fromRGB(255, 128, 0)`. When several objects are selected, you can copy a value they share, including an individual component such as Position.X.

For a property that points to another instance, choose **Show in Explorer** to select that instance and reveal its location. Dex clears the Explorer search if it hides the target. The property stays unchanged.

Type in the Explorer search field to filter the tree. You can search for a name or combine a class with property values:

| Search | Finds |
| :--- | :--- |
| `Door` | Objects whose names contain `Door` |
| `is:BasePart` | Parts, including classes that inherit from BasePart |
| `is:BasePart and Anchored=false` | Unanchored parts |
| `is:Sound` | Sounds |

Clear the field to return to the full tree.

Right click an object for its actions. Players have **View Player** and **Listen To**. Use **Highlight** to mark an object in the game.

Open the same menu to stop an action: **Stop Viewing Player**, **Stop Listening To**, or **Remove Highlight** replaces the action you started.

**Find References** looks for uses of the selected object elsewhere in the game. Select a result to go to that object in Explorer.

## Script Editor

Double click a script in Explorer to open it. Dex reads or decompiles its source using the functions your executor provides.

While editing:

- Autocomplete includes Roblox APIs, local tables, and modules you require.
- Hover over a name for its type and documentation.
- Hold Ctrl and click a name to open its definition.
- Code is formatted as you type and paste.

Use the editor's find and replace controls to search the current document. Use **Find in Place** to search across scripts.

## Find in Place

Open **Find in Place** from the main menu and enter the text to search for. Click a result to open the script at that line. Replacement edits the source in editor tabs.

Searches can only include source available to your client and executor. They skip CoreScripts.

## Data Inspector

Open **Data Inspector** from the launcher or type `/open Data Inspector` in Terminal. To start with one script, choose **Inspect Script Data** from the Explorer context menu or the Script Editor's **…** menu.

**Search** automatically includes game attributes, value objects, the current Luau context's `shared` table and open editor documents, including unsaved changes. When the executor supports runtime inspection, it also includes running scripts, their accessible environments and main closures. Searches for constants and upvalues include loaded modules. Runtime function details show current upvalue values and constants. Choose **Filters** and then **Game** to see only attributes and value objects. They're grouped by service. Search by instance path, field name or value. Double-click a game value to see the other fields on its instance.

Visible game values and the selected entry update as they change. Use **Refresh** after adding, moving or renaming instances, adding attributes or changing values outside the visible rows. It also rereads shared tables, threads and scripts. Tab accepts the suggested name. Press Enter to remember a search.

Choose **Filters → Constants** to find literals and field names, or **Filters → Upvalues** to find variables a function captures by name. With **Source → All sources** selected, Dex automatically searches readable scripts in the place, including closed scripts. You don't need to open or run them. The first search builds an index that later searches and saved signatures reuse. Unsaved Dex edits take priority, followed by Studio editor text when available.

Source matches include readable scripts regardless of whether they're running. Runtime matches come from accessible live closures and environments. Upvalue names in runtime results use their indexes when the executor supplies values without names. **Top level** groups source literals outside functions. Select a result to see details, then use **Open Script** to jump to the source. Use **Refresh** after editing scripts or to reread runtime values. The status bar reports unavailable sources or indexing limits.

Select a result to see its details. Double-click to open a tab. In a narrow dock, **Details** and **List** switch panes. Right-click an entry for copy and reference actions. Double-click a source reference to jump to its line in Script Editor.

Functions show references, constants and upvalues. Accessible runtime functions can also show their current environment, script path and a decompiled source preview when the executor provides them. Use **Find References** to look for reachable tables, function upvalues, metatables and supported callback owners that point to the selected value; open a result in its own tab to continue exploring. The scan can miss references held outside the data the executor exposes.

Source functions show a source preview, captured locals and the globals they use. Source analysis reports declarations and initial values. A script can change those values when it runs. Source references follow bindings and recognizable table fields within the document. Dynamic calls and computed keys can be missing.

To find functions that share particular constants, choose **Create Signature** from a function's menu. Select the constants and click **Save Signature**. Use the history button in **Search** to run or remove a saved signature. Dex stores the chosen text in settings when file saving is available.

**Threads** shows coroutines already reachable from `shared`, plus runs started from Script Editor while the inspector is open and threads in returned values or [registered plugin data](PLUGINS.md#data-inspector). When supported, it also shows threads associated with running scripts and other VM threads. Select a thread to see its state, available stack frames and environment. The inspector keeps the most recent 12 runs and their first return values in memory until the panel closes or deactivates. Opening the panel does not execute scripts.

The inspector searches all indexed entries and formats rows as you scroll. Large searches run in batches. Table inspection stops at 24 levels of nesting. Closed scripts have a separate budget of 2 MiB of source, 512 KiB per script and 2,048 scripts.

## Assets and 3D previews

Open **Asset Manager**, choose an asset type, and select an entry. The panel shows its preview and the objects that use it. Click one of those references to select the object in Explorer.

Use **Copy ID**, **Copy link**, or **Download** for the selected asset. Downloads require file and asset access from your executor.

Sounds and animations have playback controls. For an animation, choose an R6 or R15 rig that matches it. You can also use a selected rig.

**3D Viewer** opens parts and models in a separate viewport. Its camera controls let you inspect them without moving the game camera.

## Save Instance

1. Open **Save Instance** from the main menu.
2. Choose **Place** or **Selection** under **Objects**.
3. Enter a file name, or leave it blank for the automatic name.
4. Set any options you need and click **Save**.

The default provider, **Universal (USSI)**, uses UniversalSynSaveInstance. Choose **Executor** under **Provider** to use your executor's `saveinstance` instead.

Search the options by name. Open an option's details to read its description and check the default. File saving requires executor support.

## Input Macros

1. Open **Input Macros** and click **+** to create a recording.
2. Click **Record**, then perform the keyboard and mouse actions.
3. Press **F8** or click the recording bar's stop button.
4. Click **Play** to replay it. **F8** also stops playback.

Use the speed control to change playback speed or **Loop** to repeat it. Select an event to edit **Delay (s)**. **Trim** removes events before or after the selection, and **Hotkey** assigns a shortcut to the macro.

Recording over an existing macro replaces its events. Dex asks you to click **Record** again before doing that. Playback depends on the input functions available in your executor.

## Transform Tools

Select an object in Explorer or use the part and UI selection tools to pick one on screen. Open **Transform Tools** to move, rotate, or resize the selection.

## Terminal

Type `/` to see commands. Use **↑** and **↓** to highlight one, then **Tab** or click to fill it in. Press **Enter** or **Run** to submit. **Esc** closes the list.

| Command | What it does |
| --- | --- |
| `/help` | List all commands. Try `/help select` for one command. |
| `/search is:BasePart` | Search in Explorer. Use `/search` alone to clear the search. |
| `/select Workspace.Map` | Select an instance by path. For names containing dots, use `/select /Workspace/Map.v2`. |
| `/selection` | Show the paths and classes of selected instances. |
| `/children` | List children of the selected instance. You can also give a path, as in `/children Workspace`. |
| `/parent` | Move the selection up one level. |
| `/open Asset Manager` | Open or focus any panel in the launcher. Run `/open` to list panels, or type a space after it to see suggestions. |
| `/clear` | Clear output. |
| `/clearhistory` | Clear command history. |

The history button shows your last 50 distinct entries for this session. With the list closed, **↑** recalls an entry and **↓** brings you back to your draft. Recalling an entry lets you edit it before running it.

Filter output by text, message type, or context. Choose **Terminal** under **All Contexts** to see only Dex command output. In narrow windows, **All Messages** contains both filters. Plain Luau still runs when your executor supports it. Built-in commands work independently.

## Reconstructor

The Reconstructor builds an inferred object hierarchy from the paths it finds. You can add script source or a traceback and inspect the resulting tree and its evidence. You can also copy paths or export the tree as JSON.

## Settings and saved files

Open Settings from the gear in the main menu. Dex stores its settings in `dex-explorer/settings.json` in your executor workspace. Plugins, macros, layouts, and caches use the same `dex-explorer/` folder.

For files from an older version, see [Workspace files](../BUILDING.md#workspace-files).

## Plugins and Dex MCP

For custom tools, see [Installing and writing plugins](PLUGINS.md). For access from an MCP client, see [Dex MCP setup](mcp/SETUP.md).

---

[Readme](../README.md) · [Plugins](PLUGINS.md) · [Dex MCP](mcp/SETUP.md) · [Building](../BUILDING.md)
