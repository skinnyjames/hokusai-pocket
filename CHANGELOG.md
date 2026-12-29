# Changelog

## 0.11.2

### Added

* Adds `Hokusai::Keyboard#type` for manually adding keys

### Changed

* `Hokusai::Painter` tracks level on blocks when z-indexing

### Bugfix

* `Automation::DriverCommands::TriggerMouseDown` sets `clicked` to `true`
* Multiple dependencies overrode their asset registration
* Simplifies loop logic
  * Fixes a crash when rows move after the list changes
  * if conditions on loop nodes work correctly on mount
  * if conditions on loop nodes toggle correctly
  * blocks containing a loop still get props when the list hasn't changed
  * destroy hooks work
  * Loops previously broke when inserting the front or the middle of the iterated values

## 0.11.1

### Added

* Adds `Hokusai.screenshot(path)`

### Bugfix

* Don't swallow exceptions from `hokusai-pocket run`
* Automation
  * adds missing mousedown command
  * fixes missing behavior for selector conversion
  * throws if client response is nil
  * fixes uppercase keys in send_keys
  * send_keys waits until all keys are processed before responding

## 0.11.0

### Added

* Adds initial dependency management via `hokusai-pocket install`
* Adds initial automation / e2e testing via `Hokusai::Automation`
* Adds layouting features (align/justify/gap) and ability to use percentages in width/height props
* blend_mode_begin("mask") is now supported for masking commands onto a texture
* new methods: `Hokusai.monitor_size` and `Hokusai.set_window_position(x,y)`

### Modified

* font spacing / measuring is improved.

### Bugfix

* In certain cases, a nested provision was not shadowing an outer one.

## 0.10.0

* Adds mruby-cbor to dependencies.
* Simplifies libuv work: `http.c` and `loop.c`

## 0.9.0

* Bumps mruby to latest
* Allows specifying mruby branch with `MRUBY_BRANCH`
* Allows specifying hokusai-pocket branch on rebuild/publish with `HOKUSAI_BRANCH`

## 0.8.0

### Added

* Adds entry level accessiblity support via TTS and ASR
* Adds paste support for `Hokusai::Blocks::Input`
* Adds `Hokusai.on_exit` callback
* Adds `Hokusai.set_title` method

## Modified

* Rewrite of Input/Text/Selectable blocks and `Hokusai::Util::Selection`
* Clicks on z-indexed blocks will blur any blocks underneath
* Specify which remote branch to rebuild from: `HOKUSAI_BRANCH=feature/accessibility hokusai-pocket @rebuild` or `HOKUSAI_BRANCH=main hokusai-pocket publish` 

## Modified

## 0.7.3

## Modified

* Fixes bug in publish with embedded docker template

## 0.7.2

## Modified

* Fixes bugs with panel scrolling/text placement
* Updates README.md sample to use endless methods
* Updates README.md with links to rubyforum discussion

## 0.7.0

## Added

* Hot reloading via `config.hot_reload = "entrypoint.rb"`
* http client via tlsuv

## Modified

* Blocks can now mount with existing providers

## 0.6.1

* Updated arm64 build script to use alpine/musl

## 0.6.0

## Added

* Mobile support via SDL Backend and Hokusai::Touch

## 0.5.0

## Added

* Introduces a DSL for building templates `Hokusai::NodeBuilder`

## Modified

* Moves `Hokusai::Ast` into Ruby space
* Moves event capturing logic inside the components `render` block.

## Removed

* Removes `src/ast/**.c`

## 0.4.6

## Added

* Adds `KeyDownEvent` to Keyboard Events

## Modified

* Changes `Commands::Image` to use slices

## Bugfix

* Fixes bug in `Hokusai::Node` where a prop wouldn't be nilable

## 0.4.5

### Modified

* Fixes build scripts to use working mruby version
* Fixes build scripts for windows

## 0.4.2

### Modified

* Fixes `build_templates.rb` to publish from the correct branch

## 0.4.1

### Added

* Added tests in `tests/`, run with `hokusai-pocket run:target=tests/entrypoint.rb`

### Fixed

* Fixed bug with template directive updates
* Fixed bug with conditional directive 

## 0.4.0

### Added

* Added support for async io via [libuv](https://github.com/libuv/libuv)
* Added `Hokusai::Work` for starting async work and `Hokusai.worker#queue`

### Changed

* Modified `Brewfile` to make loading hokusai more composable
* Adds vendored `libuv.a`
* Changes `<backend.c>` to run a `UV::Loop` inside the draw loop.

## 0.3.3

### Added

* Added `Hokusai::Texture#dup` to duplicate textures
* Added `Hokusai::Rect#merge` to merge rects

## 0.3.2

### Added

* Added licenses for dependencies

### Bugfix

* Support additions from 0.3.1 release in `hokusai-pocket publish` command.

## 0.3.1

### Added

* Added Native dialog handling `Hokusai::on_open_file(opts)` and `Hokusai.on_save_file(opts)`
* Added `blend_mode_begin` and `blend_mode_end` to `Hokusai::Commands`
* Added `Hokusai::open_file`, `Hokusai::save_file`, and `Hokusai::open_files`
* Added `Commands::Texture#rotation=` to set rotation on a texture

### Changed

* Modified `Hokusai.set_window_position` to take positional parameters
* Modified `src/backend.c` to support blend mode commands and file dialog commands
* Modified `Brewfile` to fetch and build https://github.com/mlabbe/nativefiledialog.git

### Bugfix

* Fixed segfault where style parsing on a template pointed to unallocated memory that was later freed
