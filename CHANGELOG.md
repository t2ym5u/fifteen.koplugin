# Changelog

All notable changes to this project will be documented in this file.

Reconstructed from this repository's git history: each release lists the
feature and fix commits it carried. Version bumps, screenshot additions
and CI syncs are left out.

## [1.3.2] - 2026-12-09

### Changed
- Picks up game-common 1.26.0: countdowns and timers measure fractions of a
  second (a round ends on time), and in the board zoom several short drags
  add up.

## [1.3.1] - 2026-12-09

### Changed
- Picks up game-common 1.25.0: thick lines from the Display setting reach
  more boards, the board zoom keeps clue bands on every side, and board
  refreshes go through the screen.

## [1.3.0] - 2026-12-09

### Added
- Hint: marks the next piece to slide on the way to the solution, without
  playing it. Following hints always ends solved (pieces go back in order,
  row by row then column by column: not always the shortest way). A puzzle
  solved after a hint does not count in the records or for the best.
- Records (menu → Records): puzzles solved and the best time per size, the
  streak of days with at least one, and the best streak. A puzzle finished
  with a hint or with the solution shown does not count.

### Changed
- Picks up game-common 1.24.0: the shared Display setting (larger text,
  thicker grid lines, landscape controls on the left), Records and Daily
  Challenge solves, board zoom where cells are small.


## [1.2.13] - 2026-12-09

### Fixed
- Memory: the picture of the board is kept for the current picture and size
  only (the one it replaces is freed), and freed when the game closes. It
  used to keep one full-board image per picture, size and orientation until
  KOReader restarted.

### Changed
- Picks up game-common 1.23.0: timers and play time stop while the reader
  sleeps, and a saved game that can no longer be read offers to start a new
  one instead of keeping the game from opening.


## [1.2.12] - 2026-12-09

### Changed
- Picks up game-common 1.22.1: the category table knows the games released
  on 2026-11-30. No change to this game.

## [1.2.11] - 2026-11-30

### Changed
- Picks up game-common 1.22.0: grid topology and hexagon drawing for the new
  board variants, and the Daily Challenge's board of the day. No change to
  this game.

## [1.2.10] - 2026-11-24

### Changed
- Picks up game-common 1.20.0: a deferred action no longer runs once the
  game is closed or a new game has started, and the game is saved a few
  seconds after a move instead of after every one, and at once on close,
  suspend or power-off.

## [1.2.9] - 2026-11-24

### Changed
- Picks up game-common 1.19.0: with the Dashboard installed, the title bar's
  close icon becomes a house that goes back to it.

## [1.2.8] - 2026-11-24

### Changed
- Picks up game-common 1.18.0: a status line cut off with "…" opens in full
  when tapped, so a long hint can be read.

## [1.2.7] - 2026-11-18

### Changed
- Picks up game-common 1.17.0 (a board redraw fix used by chess, binairo and
  tatami; no change in this game).

## [1.2.6] - 2026-11-12

### Changed
- Picks up game-common 1.16.0: games for two readers (new Two readers
  category) and the shared Start / Join dialog.

## [1.2.5] - 2026-11-04

### Fixed
- A game no longer crashes when an outdated plugin is installed alongside:
  shared modules left behind by an older plugin are replaced by this
  plugin's own copy instead of being used as they are.

## [1.2.4] - 2026-11-04

### Changed
- Uses less memory: the game loads when you open it, not when KOReader
  starts, so it no longer takes memory or startup time while unplayed.

## [1.2.3] - 2026-11-03

### Changed
- Picks up game-common 1.11.0: the shared on-screen keyboard (where used)
  gives every key the same letter size, and the no-repeat history helper.

## [1.2.2] - 2026-11-02

### Changed
- Picks up game-common 1.10.0: the shared Tools → Games menu also lists
  the games' new "· multiplayer" entries under Party & quiz.

## [1.2.1] - 2026-11-02

### Changed
- Listed under **Tools → Games**, grouped by category, instead of its own
  entry in the Tools menu (game-common 1.9.1).

## [1.2.0] - 2026-10-30

### Changed
- Redesigned play screen: the board fills the room the status line leaves,
  with one edge around it. Once the picture is reassembled, a "New game" bar
  appears under the status.
- The status line reads "4×4 · Moves: 12 · Time: 1:05 · Best: 80" (Best only
  once there is one, instead of "-") and wraps in landscape.
- The size entry in the title-bar menu reads "Size: 4×4" instead of a bare
  "4×4".

### Fixed
- Tile numbers were scaled by DPI twice and overflowed their tiles on high-DPI
  screens; they are now fitted to them.

## [1.1.19] - 2026-10-07

### Fixed
- The Tools menu entry is translated again. `main.lua` took `_` from
  KOReader's `gettext`, which knows nothing of this plugin's strings, so the
  menu label stayed English while the game's own screen, which goes through
  `i18n`, was translated. `_` now comes from `i18n` here too.


## [1.1.18] - 2026-10-01

### Fixed
- Picks up game-common v1.5.0. Play statistics were recorded under a key no
  tool could match: `ReaderUI`/`FileManager:registerModule()` rewrite a plugin
  instance's `name` to `reader<id>` / `filemanager<id>` right after it is
  built, so this game's sessions were split across two rows and neither
  carried its plugin id. Rows written under the old keys are merged back on
  first read. The same release brings the `stopPlugin()` /
  `deletePluginSettings()` hooks KOReader 2026.07 calls when a plugin is
  deleted from the device (PR #15240).

  No change to this plugin's own code -- it inherits all of it from the
  shared library.

## [1.1.17] - 2026-08-05

### Added
- Add ES and DE translations

### Changed
- Add screenshot to README
- Add issue/PR templates and CONTRIBUTING.md

## [1.1.16] - 2026-08-04

### Changed
- Symlink common/ to shared game-common

## [1.1.13] - 2026-07-29

### Fixed
- Drop deprecated name field from _meta.lua

## [1.1.10] - 2026-07-28

### Added
- Replace placeholder icons with real grayscale photographs

### Changed
- Add GPL-3.0 LICENSE

## [1.1.7] - 2026-07-21

### Added
- Own translations locally instead of via game-common

## [1.1.5] - 2026-07-15

### Added
- Add picture mode (slice a bundled image across the tiles)
- Adopt TitleBar header, sync common/ with game-common

## [1.1.4] - 2026-07-13

### Fixed
- OnCellTap gesture arg was nil (crash on tap) (v1.1.4)

## [1.1.3] - 2026-07-10

### Fixed
- Wire cellTapCallback/cellHoldCallback in screen (broke after rename)

## [1.1.2] - 2026-07-10

### Changed
- Remove ../game-common/ fallback from package.path

### Fixed
- Gesture tap detection (GestureRange range function)

## [1.1.1] - 2026-07-10

### Changed
- Rename onCellTap/onCellHold → cellTapCallback/cellHoldCallback + v1.1.1

## [1.1.0] - 2026-07-08

### Added
- I18n FR/EN translation + bump to 1.1.0

## [1.0.1] - 2026-07-07

### Fixed
- Correct text vertical centering in board widget
