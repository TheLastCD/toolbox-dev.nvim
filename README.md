# toolbox-compile.nvim

Run CMake, Make, and SCons builds inside a Fedora Toolbox container, with live output in a Neovim floating terminal.

## Requirements

- Neovim 0.10+
- `toolbox` in `PATH`
- The selected build tools inside the Toolbox container

## Installation

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
  "<your-user>/toolbox-dev.nvim",
  config = function()
    require("toolbox_compile").setup({
      container = nil, -- nil uses Toolbox's default container
      build_dir = "build",
      float = true,
      close_on_success = false,
      cmake_args = {},
      make_args = { "-j4" },
      scons_args = {},
    })
  end,
}
```

## Usage

Open Neovim in the project directory, then run:

```vim
:ToolboxCompile cmake
:ToolboxCompile make
:ToolboxCompile scons
```

Select a container per build by passing it as the second argument:

```vim
:ToolboxCompile cmake fedora-toolbox-42
:ToolboxCompile make devbox -j8
:ToolboxCompile scons ci-env -j8
```

`ToolboxCompile` can also auto-detect a build system:

```vim
:ToolboxCompile
```

Convenience commands are also available:

```vim
:ToolboxCMake
:ToolboxMake
:ToolboxSCons
```

All commands accept extra arguments. For example:

```vim
:ToolboxCMake -GNinja
:ToolboxMake -j8 clean
:ToolboxSCons -j8
```

Convenience commands also accept an optional first argument for container:

```vim
:ToolboxMake fedora-toolbox-42 -j8 clean
:ToolboxCMake devbox -GNinja
```

- Press `q` in terminal mode or normal mode to close the output window.
- A success or failure notification is shown when the build exits.

## Configuration

```lua
require("toolbox_compile").setup({
  container = "development", -- nil uses the default Toolbox container
  build_dir = "build",       -- CMake build directory
  float = true,
  float_width = 0.8,
  float_height = 0.7,
  close_on_success = false,
  cmake_args = { "-GNinja" },
  make_args = {},
  scons_args = {},
})
```

The plugin runs under the hood `toolbox run -c <container> bash -lc '<build command>'`.

Command completion behavior:

- First argument completes build method (`cmake`, `make`, `scons`)
- Second argument completes available Toolbox container names from `toolbox list --containers`

## Wilder integration

`ToolboxCompile` already provides native command completion. For a Wilder command-line integration, add this source where your Wilder configuration is set:

```lua
local wilder_source = require("toolbox_compile.wilder").source()

-- Example custom pipeline entry:
-- wilder.set_option("pipeline", {
--   wilder.branch(
--     wilder.cmdline_pipeline({ fuzzy = 1 }),
--     wilder_source
--   ),
-- })
```

Call `require("toolbox_compile.wilder").setup()` only if you already manage your Wilder setup and need the helper pipeline enabled.

## Tests

```sh
make test

```

## Contribution
Currently I've only built this plugin to use toolbox containers i use in my day to day development so if you use a different build system and want to add it feel free to make a PR/ Fork
