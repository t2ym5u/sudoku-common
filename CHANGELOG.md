# Changelog

All notable changes to this project will be documented in this file.

## [1.14.0] - 2026-11-30

### Added
- Pair relations `nonconsec` (Consecutive grids that show every white
  dot), `x` / `v` / `xv_none` (XV grids: sum 10, sum 5, neither) and `diff`
  (anti-knight, anti-king), beside Kropki's `white` / `black` / `none`.
- `puzzle_generator.fillWithDiffPairs(n, box_rows, box_cols, pairs, randInt,
  max_restarts)`: a solved grid whose paired cells differ (the rule binds
  the solution, unlike dots read off it). Units of fewer than n cells only
  keep their digits apart in the fill.
- `BaseScreen:techniqueLabel(technique)`: how a hint names a technique; a
  game overrides it to name its own marks for the solver's pair step.

## [1.13.0] - 2026-11-30

### Added
- `puzzle_generator.tryFillBoard(n, box_rows, box_cols, extra_regions,
  randInt, max_restarts)`: a solved grid for the given regions, or nil
  after `max_restarts` bounded tries. `generateSolvedBoard` searches to the
  end when every bounded try fails, which never ends on regions that cannot
  be filled; a variant whose regions change from game to game (irregular
  sudoku) uses this instead.
- `logic_solver`: optional cell constraints (`cons`): digits allowed per
  cell (even/odd cells) and Kropki dots between side-by-side cells
  (consecutive, double, or neither). A cell starts with its allowed digits,
  placing a digit strikes what its dotted partners can no longer hold, and a
  new technique, `kropki` (tier SINGLES), removes a candidate its partner
  cannot sit next to. `otherSolution` respects them too. Passed as
  `opts.cons` to `solve` / `nextStep` / `nextPlacement`, as `cons` to
  `candidates`, `digState` and `createPuzzle`. Without them every grid,
  rating and hint is unchanged (60 classic, 6x6 and Windoku puzzles compared
  with 1.12.0, identical).
- `createPuzzle(..., cons)`: digs against the constraints, with deeper
  ratios (Easy 0.55, Medium 0.66, Hard 0.74 on 9x9) since the grid carries
  information besides its clues.
- `BaseBoard:getConstraints()` (nil by default) and hints that pass it to the
  solver; the hint names the Kropki rule ("the dots between cells").

### Fixed
- The difficulty floor's "do the singles finish it?" test now runs the
  singles' tier through `deduce`, so it counts the Kropki rule as basic;
  without constraints it is the same test.

## [1.12.0] - 2026-11-24

### Added
- `BaseScreen:onFlushSettings()`: KOReader's FlushSettings event (sent before
  suspend and power-off) writes the game's pending save. The sudoku variants
  now write their settings file 3 seconds after a move instead of after
  every one, as game-common 1.20.0 does.

## [1.11.0] - 2026-11-24

### Added
- With the Dashboard installed, the title bar's close icon becomes a house:
  it saves and closes the game, then opens the Dashboard (`goHome()`), as
  in game-common 1.19.0. Without the Dashboard the close icon stays; the
  Back key always just closes.

## [1.10.0] - 2026-11-09

### Changed
- 16×16 Hard stops digging at 60% of the cells (about 102 clues left),
  so 16×16 Expert is the harder level again. Both used to dig the very
  same grid (about 92 clues), because Hard already reached its 65% limit
  and Expert's extra techniques could not remove a single clue more.
  Other sizes and levels are unchanged.

## [1.9.0] - 2026-11-06

### Changed
- Medium, Hard and Expert are now different puzzles, not just fewer clues:
  on 9×9 and larger grids each has a floor on what it asks past the singles
  (Medium: at least one locked candidate or naked pair; Hard: three such
  steps or a hidden pair/triple/quad; Expert: five, or an X-Wing, Swordfish
  or XY-Wing). Before, 100% of 9×9 Medium, 90% of Hard and 73% of Expert
  grids needed nothing but singles, as did every Sudoku X and Windoku grid
  below Expert. The generator digs on past the level's clue count until the
  floor holds, then puts clues back while it still does; when it cannot get
  there it re-digs the hardest grid so far, a fixed number of times (never
  a time limit: a seed still gives the same puzzle on every device), and
  keeps the hardest grid seen. The floor holds on 99% of 9×9 Medium, 96% of
  Hard and 88% of Expert grids (500 seeds); Sudoku X, Windoku and 12×12
  meet it on every grid measured. Easy, 4×4 and 6×6 grids, and every grid
  that already met its floor, are unchanged. Generation takes longer on
  the levels that now retry: worst 9×9 grid ~40 ms on a desktop (about 1 s
  on a Kobo Aura), up to ~95 ms for Sudoku X Expert and ~115 ms for 12×12
  Expert.
- Digging tests above the singles first look for a second solution with a
  small, counted search (`logic_solver.otherSolution`) before running the
  subsets and fish: same answers, same puzzles, less work near the end of a
  dig.

### Added
- `createPuzzle`'s info table also reports `steps` (deductions needed past
  the singles), `floor_met` and `attempts`.
- `test_difficulty_floor_spec.lua`.

## [1.8.0] - 2026-11-04

### Fixed
- A sudoku no longer runs on an outdated `logic_solver`, `sudoku_grid_utils`
  or `stats_exporter` left in Lua's shared module cache by an older sudoku
  variant still installed: `module_guard.lua` (a verbatim copy of
  game-common's) replaces such copies with the variant's own.

### Added
- `module_guard.lua` and `sudoku_common_version.lua` (this copy's version and
  module list; bump `version` with every release, a spec checks it against
  this changelog).

## [1.7.0] - 2026-11-04

### Changed
- Digging out a puzzle's clues takes less work, with the same result: the
  generator used to re-solve the whole grid from its bare clues for every
  clue it tried to remove; it now keeps what the clues already settled
  carry over, stops as soon as the removed clue is deduced again, and skips
  re-scanning parts of the grid that have not changed. The puzzles are
  identical (cross-checked on 6,000 puzzles and 332,594 removal tests, 0
  differences). About 1.5× faster on 16×16 Hard and Expert, a few percent on
  smaller grids; ratings and hints are unchanged.

## [1.6.0] - 2026-11-04

### Changed
- Generating a puzzle is faster in every variant, and deals the same
  puzzles: the deduction solver that vets each clue the generator digs out
  skips every digit, subset and fish that cannot produce a step (one pass per
  unit builds the masks that used to be rescanned digit by digit), and its
  inner loops no longer create closures or recurse, which LuaJIT could not
  compile and which kept flushing its trace cache. Worst case on a desktop:
  9×9 Expert 54 → 35 ms, 12×12 Expert 167 → 90 ms, 16×16 Hard 0.9 → 0.13 s,
  16×16 Expert 1.06 → 0.21 s (about 5 s instead of 26 s on a Kobo).
- Windoku and Sudoku X fill their solution grid by bitmask backtracking on the
  most constrained cell or digit, restarting a fill that wanders past a fixed
  number of placements (a count, never a timer, so a seed still gives the
  same grid on every device). Worst case 0.34 s → 13 ms on a desktop; it was
  80% of generating a Windoku. These two variants deal different puzzles for
  a given seed than 1.5.0; every other variant deals the same ones.

### Added
- `test_logic_solver_spec.lua` pins the 1.5.0 output of seeded generation
  (checksums over 9×9, 6×6, 12×12 and a windoku grid), so a later speed-up
  cannot change the puzzles unnoticed, and checks that windoku/sudokux fills
  respect every region and repeat for the same seed.

## [1.5.0] - 2026-10-30

### Added
- Shared screen layout for the eight variants, matching game-common's:
  `getGutter()`, `getControlsWidth()`, `buildActionBar()`, `buildNumberPad()`
  (up to nine digits on one row, two even rows for 12 and 16), `joinStatus()`,
  `getBoardBudget()`, plus `buildKeypadControls()`, `getBoardMaxSize()` and
  `placeBoard()`, which build the pad, the tool bar and a board that fills the
  room they leave, in portrait and landscape.
- A shared `updateStatus()`: "9×9 · Medium · Empty: 45", with variants adding
  their own parts through `getStatusExtra()`.
- `BaseBoardWidget` takes `max_size`, and `fitFontSize()` sizes digits and
  notes to their cell.
- Round-over action bar: once the puzzle is solved, the tool bar shows "New
  game" in place of Note/Erase/Check/Hint/Undo, at the same height, and an
  Undo that un-solves the grid brings the tools back.

### Changed
- "Show result" / "Hide result" read "Show solution" / "Hide solution", like
  every other game's menu.

### Fixed
- Digits overflowed their cells: the font fit accepted every size (it
  measured with the cell width as the cut-off and took a negative ink height).
- 16×16 notes were clipped: their font had a floor too big for a 14 px mini
  cell, and box lines covered the first row of notes.

## [1.4.0] - 2026-10-01

### Added
- `stats_exporter.lua`, a verbatim copy of game-common's. The two shared
  libraries are mutually exclusive per plugin -- a sudoku variant mounts
  sudoku-common and never sees game-common -- but both write the same
  `game_stats.lua`, so the sudoku variants had no way to report a play
  session at all. `scripts/check_sudoku_common_drift.sh` now diffs the two
  copies and fails if they diverge.

## [1.3.0] - 2026-09-30

### Added
- `drawConflictMark()` in `base_board_widget.lua`, exported alongside
  `drawLine`/`drawDiagonalLine`: draws the bar that marks a cell whose digit
  conflicts with another. Greyscale-only by design -- every shade dark enough
  to read as "wrong" is already taken by givens, entries and revealed
  solutions, so the marker carries the meaning in its shape.

## [1.1.0] - 2026-09-30

### Added
- `logic_solver.lua` — a human-technique solver (naked/hidden singles, locked
  candidates, naked/hidden subsets, X-Wing, Swordfish, XY-Wing) expressed over
  generic units, so `extra_regions` variants (sudokux, windoku) are supported
  with no special-casing. It grades a grid's difficulty and answers "what is
  the next deduction here?".
- Hint support on the shared classes: `BaseScreen:onHint()` (three taps: where
  to look, why, then the value), plus `BaseBoard:getWorkingGrid`,
  `findWrongEntry`, `applyHint`, `getHintsUsed` and `getExtraRegions`.

### Changed
- `createPuzzle` now digs clues out against the logic solver: a clue may only
  be removed if what remains is still solvable by deduction alone, within the
  difficulty's technique tier. A grid solvable by pure logic necessarily has a
  unique solution, so this **replaces** the old `countSolutions(...) == 1`
  check rather than adding to it — and made generation much faster (12x12
  Expert 3.5s -> 0.13s, 16x16 Expert over 60s -> 1.1s).
- `createPuzzle` returns a second value describing what it actually produced:
  `tier_cap`, `max_tier`, `counts` and `clues`.

### Fixed
- `base_screen.lua` asked KOReader's gettext directly for strings only the
  per-plugin `i18n.lua` knows, so the whole shared UI stayed English on a
  French device. It now prefers `i18n` when reachable, falling back to the old
  shim.
