# L16a Graph Time Slices Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redraw the two time-slice figures of the L16a example on the real social graph, with each kind of graph in its own shape.

**Architecture:** Two new public functions in `code/src/SocialMarket.jl` give the place of each trader and the links to draw. The two plot cells of the example call them and draw links as lines and traders as dots. The prose around both figures is rewritten after JV has looked at the new figures.

**Tech Stack:** Julia 1.13, Plots (GR), the course package `VLDataScienceMachineLearningPackage`, the week-16 `Test` suite.

**Spec:** `docs/superpowers/specs/2026-12-07-l16a-graph-time-slices-design.md`

## Global Constraints

- No new package in `Project.toml` or `Manifest.toml`.
- `code/src` code is beginner style: top-level functions only, full docstrings (signature, what it does, Arguments, Returns, Example), staged comments (`# initialize -`, `# main loop -`, `# return -`), no inner functions, no splats, no `while true`.
- No function definitions in notebook cells. Loops in plot cells are fine.
- Never two code cells in a row. Do not add cells.
- Notebook prose: at most 3 sentences or about 60 words per paragraph; one idea per sentence; no values copied from code cells (steps, seeds, counts); no positional cell references; plain words; JV's "we" teaching voice.
- No heatmaps. Transparent legend panel as today. Both `theme(:default)` and `theme(:dark)` must read well.
- Keep JV's uncommitted edits: the `policy` cell, the Task 3 bullets in cell `task-3`, and the lecture notebook. Do not touch the lecture notebook, the deck, or `figs/`.
- Work on `main`. Do not commit until JV says so (Task 5).

## Review Focus

- A trader whom no one follows and who follows no one (a price-sensitive trader on the random graph) must land inside the picture, not at `NaN` or far outside. Test in Task 1.
- Two traders that start at the same point must not divide by zero in the spring layout. Same test: every position finite and in `[-1, 1]`.
- Rerunning with the same seed must give the same picture, so JV's live reruns match the saved figures. Test in Task 1.
- `number_of_colors = 7` and `contrarian_fraction = 0.25` must still draw. The existing Things-to-Try testset renders both; keep it passing in Task 2.
- On the dark theme, the gray links and the black panic ring must stay visible. Checked by eye in Task 3's dark-theme renders.

---

## File map

- Modify `code/src/SocialMarket.jl`: add a section `# -- PICTURES OF A SOCIAL GRAPH --` between `followercounts` and `# -- THE MARKET --`.
- Modify `code/src/VLDataScienceMachineLearningPackage.jl`: export the two new names after `export followercounts;`.
- Modify `instructor/validation/week-16/runtests.jl`: the `social graphs` and `Example 1 runs` testsets.
- Modify `weeks/week-16/L16a/CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb`: code cells `budget-plot` and `colors-plot`; markdown cells `budget-plot-intro`, `task-3`, `colors-plot-intro`, `spread-intro`, `things-to-try`.
- Scratch, not in the repo: a render script and a base copy of the notebook in the session scratchpad.

Suite command used below:
`julia --startup-file=no --project=. instructor/validation/week-16/runtests.jl` (from the repo root).

---

### Task 0: Snapshot the notebook

- [ ] **Step 1:** Copy the example notebook, as it is on disk now, to `<scratchpad>/L16a-example-base.ipynb`. The before/after mock-ups in Task 4 diff against this copy, so JV's pending edits do not show up as ours.

---

### Task 1: Positions and links in `code/src`

**Files:**
- Modify: `code/src/SocialMarket.jl` (new section after `followercounts`, about line 338)
- Modify: `code/src/VLDataScienceMachineLearningPackage.jl:265`
- Test: `instructor/validation/week-16/runtests.jl`, testset `social graphs` (about line 110)

**Interfaces:**
- Produces:
  - `traderlinks(graph::MySocialGraphModel)::Vector{Tuple{Int64, Int64}}`: one entry `(i, j)` with `i < j` for each pair where `i` follows `j` or `j` follows `i`, each pair once. On a `GridSocialGraph`, pairs that wrap around an edge are left out.
  - `traderpositions(graph::MySocialGraphModel; seed::Int64 = 5800)::Array{Float64, 2}`: an `N × 2` array, column 1 the `x` and column 2 the `y` of each trader, every value in `[-1, 1]`.
  - Private methods, one per kind, each `_positions(kind, graph::MySocialGraphModel, rng::AbstractRNG)::Array{Float64, 2}`, with the same dispatch pattern as `_followlists`. The random and preferential methods both call `_springlayout(graph::MySocialGraphModel, rng::AbstractRNG)::Array{Float64, 2}`.

- [ ] **Step 1: Write the failing tests.** Add to testset `social graphs`, inside the existing `for kind in (...)` loop (where `g`, `N`, and `settings` exist):

```julia
xy = traderpositions(g)
@test size(xy) == (N, 2)
@test all(isfinite, xy) && all(-1.0 .<= xy .<= 1.0)                   # every trader inside the picture
@test traderpositions(build(MySocialGraphModel, settings)) == xy          # the seed fixes the picture
links = traderlinks(g)
@test all(i < j for (i, j) in links) && allunique(links)                  # each pair once
@test all((j in g.followed[i]) || (i in g.followed[j]) for (i, j) in links)
```

After the loop, using the existing `grid` (`N = 64`, no price-sensitive traders) and `pa` (`N = 400`):

```julia
side = isqrt(N)
gxy = traderpositions(grid)
@test length(unique(gxy[:, 1])) == side && length(unique(gxy[:, 2])) == side   # a lattice
@test gxy[1, 1] < gxy[2, 1] && gxy[1, 2] > gxy[side + 1, 2]                   # row by row, the first row on top
@test length(traderlinks(grid)) == 2 * side * (side - 1)                      # no wrap-around links
ring = build(MySocialGraphModel, (kind = SmallWorldSocialGraph(), number_of_traders = N, mean_followed = 4,
    attention = (0.5, 1.0), number_of_price_sensitive = 4, rewire = 0.1, seed = 5800))
rxy = traderpositions(ring)
@test all(abs(sqrt(rxy[k, 1]^2 + rxy[k, 2]^2) - 1.0) < 1e-9 for k in 1:N)    # a ring
pxy = traderpositions(pa)
r = [sqrt(pxy[k, 1]^2 + pxy[k, 2]^2) for k in 1:400]
@test r[argmax(followercounts(pa))] < median(r)                              # the biggest hub sits near the middle
```

(`median` comes from `Statistics`, which the L16a `Include.jl` loads at the top of `runtests.jl`.)

- [ ] **Step 2: Run the suite.** Expected: FAIL with `UndefVarError: traderpositions not defined`.

- [ ] **Step 3: Implement `traderlinks`.** Loop over each trader `i` and each `j` in `graph.followed[i]`, push `(min(i, j), max(i, j))` if not already present. For a grid, skip a pair whose rows differ by more than 1 or whose columns differ by more than 1 (trader `k` sits in row `div(k - 1, side) + 1`, column `mod1(k, side)`, as in `_followlists(::GridSocialGraph, ...)`).

- [ ] **Step 4: Implement `traderpositions` and the private methods.**
  - `traderpositions` makes `rng = Xoshiro(seed)` and calls `_positions(graph.kind, graph, rng)`.
  - Grid: trader `k` at row `r`, column `c`; `x = c`, `y = -r`, then scale linearly so both columns fill `[-1, 1]`.
  - Small world: trader `i` at angle `θ = π/2 - 2π(i - 1)/N`, so `x = cos(θ)`, `y = sin(θ)`: trader 1 on top, then clockwise, as the ring builder numbers them.
  - Random and preferential attachment: `_springlayout(graph, rng)`, a Fruchterman–Reingold layout on the pairs from `traderlinks(graph)`:

```text
start: each trader at a random point in [-1, 1]^2 from rng
k = sqrt(4 / N)                       # the ideal distance between traders
temperature = 0.1, falling linearly to 0 over 300 iterations
each iteration:
  move[i] = (0, 0) for each trader
  each pair i < j:  d = p[i] - p[j];  dist = max(norm(d), 1e-3)
                    move[i] += d / dist * k^2 / dist;  move[j] -= the same
  each link (i, j): d = p[i] - p[j];  dist = max(norm(d), 1e-3)
                    move[i] -= d / dist * dist^2 / k;  move[j] += the same
  each trader:      move[i] -= 0.1 * p[i]          # a weak pull to the middle, for traders with no links
                    p[i] += move[i] / max(norm(move[i]), 1e-9) * min(norm(move[i]), temperature)
end: shift and scale every coordinate so the layout fills [-1, 1] with the same scale on x and y
```

  Write the loops out (no broadcasting tricks). Tune the constants only if the Task 3 renders call for it, and keep the tests green.
  - Docstrings for both public functions, in the style of `followercounts`, with an Example block.

- [ ] **Step 5: Export.** After `export followercounts;` add `export traderpositions, traderlinks; # where each trader sits in a picture of the graph, and the links to draw`.

- [ ] **Step 6: Run the suite.** Expected: the `social graphs` testset passes; every other testset passes as before.

- [ ] **Step 7: Checkpoint** (no commit; see Task 5).

---

### Task 2: Draw the two plot cells on the graph

**Files:**
- Modify: notebook cells `budget-plot` and `colors-plot`
- Test: `instructor/validation/week-16/runtests.jl`, testset `Example 1 runs` (about line 373)

**Interfaces:**
- Consumes: `traderpositions(graph; seed)`, `traderlinks(graph)` from Task 1; `followercounts(graph)`; the notebook globals `closed_market`, `open_market`, `closed_run`, `open_run`, `panic_runs`, `graph_kind`, `seed`.
- Produces: the same two cell ids, each ending in the figure, so `run_example(...; render = true)` still renders them.

- [ ] **Step 1: Write the failing test.** In testset `Example 1 runs`, after the figure-file check:

```julia
for id in ("budget-plot", "colors-plot")                                     # the time slices draw the graph, not tiles
    source = join(only(c for c in JSON.parsefile(EXAMPLE1)["cells"] if c["id"] == id)["source"])
    @test occursin("traderpositions", source) && occursin("traderlinks", source)
    @test !occursin("heatmap", source)
end
for kind in (RandomSocialGraph(), SmallWorldSocialGraph())                   # the two kinds no other run renders
    run_example(EXAMPLE1; settings = (number_of_steps = 2000, graph_kind = kind), render = true)
end
```

- [ ] **Step 2: Run the suite.** Expected: FAIL on the `occursin("traderpositions", ...)` checks.

- [ ] **Step 3: Rewrite `budget-plot`.** Keep: `shown`, `runs`, `run_names`, the budget palette and its four classes, the legend panel, and the final `plot(pictures, legend_panel, ...)`. Replace the tiles:
  - The graph is `closed_market.graph` (both markets share it). Compute `positions = traderpositions(graph; seed = seed)`, `links = traderlinks(graph)`, and `followers = followercounts(graph)` once, before the panel loops.
  - Build the link segments once, in a visible loop: `xs` and `ys` vectors holding `x_i, x_j, NaN` for each link.
  - Each panel: `plot(xs, ys, ...)` with thin, see-through gray lines (`RGBA(0.5, 0.5, 0.5, alpha)`), `aspect_ratio = :equal`, no ticks, `framestyle = :box`, the same title `"$(run_names[r]), step $(t)"`. Then the social traders as circles and the price-sensitive traders as squares, each filled with its budget color, with a marker size that grows with `followers` (for example `2 + sqrt(followers[i])`). Draw the dots after the lines.
  - Name the kind of graph in the figure title (`plot_title`), using the same names as the `panic-plot` cell: grid, random, preferential attachment, small world.
  - Legend: add a square entry "price-sensitive trader" and a gray line entry for a link.
  - Make the figure taller than today's `(1250, 470)` so each panel is square.

- [ ] **Step 4: Rewrite `colors-plot` the same way.** The graph is `run.graph`, positions from `traderpositions(run.graph; seed = seed)`. Fill each social trader with its hidden color; draw the price-sensitive traders as gray squares; mark the panic group with a black ring (a thick black marker stroke). Keep `shown`, the palette, and the legend entries, changing "cross" to "square" and "dot" to "ring". Name the kind of graph in the figure title.

- [ ] **Step 5: Run the suite.** Expected: all testsets pass, including both Things-to-Try runs.

- [ ] **Step 6: Checkpoint.**

---

### Task 3: Render the figures for JV

**Files:**
- Create: `<scratchpad>/render_slices.jl` (not in the repo)
- Output: `~/Desktop/L16a-mockups/`

- [ ] **Step 1: Write the render script.** It runs the example's code cells in a fresh module, as `run_example` in `runtests.jl` does, with `graph_kind` replaced, and saves the figure each plot cell returns with `savefig`. Run it for the four kinds on the light theme, then for the default kind with `theme(:dark)`.

- [ ] **Step 2: Run it.** Expected files:
  - `01-task2-budgets-preferential.png`, `02-task2-budgets-grid.png`, `03-task2-budgets-random.png`, `04-task2-budgets-smallworld.png`
  - `05-task3-colors-preferential.png`, `06-task3-colors-grid.png`, `07-task3-colors-random.png`, `08-task3-colors-smallworld.png`
  - `09-task3-colors-preferential-dark.png`

- [ ] **Step 3: Look at every PNG.** Check: the links do not hide the dot colors; the hubs sit near the middle on the preferential graph; the grid has no wrap-around lines; the panic rings and the price-sensitive squares are visible on both themes; every panel is square. Tune line alpha, dot sizes, and the figure size in the cells, rerun, and look again.

- [ ] **Step 4: Stop for JV.** Give JV the folder and the file names. Wait for his reaction before Task 4, because the prose describes these figures.

---

### Task 4: Rewrite the prose around the figures

**Files:**
- Modify: notebook markdown cells `budget-plot-intro`, `task-3`, `colors-plot-intro`, `spread-intro`, `things-to-try`

- [ ] **Step 1: Rewrite what the figures show.** Only the sentences about tiles, numbering, and places change:
  - `budget-plot-intro`, the **Visualization** paragraph: each picture is a time slice, one dot per trader, a line for each pair where one trader follows the other, a bigger dot for more followers, a square for a price-sensitive trader, and the shape of the graph that `graph_kind` sets. Keep the color sentences and the "Let's picture…" lead-in.
  - `task-3`, the Task 2 **What do we see?** paragraphs only: replace "The price-sensitive traders hold the first tiles, row by row…" and its follow-up with what the squares show. Leave the `## Task 3` heading and everything after it as JV left it.
  - `colors-plot-intro`, the **Visualization** paragraph: "numbered as in Task 2" becomes "drawn as in Task 2"; the gray cross becomes a gray square; the black dot becomes a black ring.
  - `spread-intro`, the **What do we see?** paragraphs: re-read the new figure and say where on the graph the selling sits (for example, near the hubs in the middle). Keep the table paragraph.
  - `things-to-try`, the "Watch the grid" item: "follows the four tiles next to it" becomes the four traders next to it on the lattice.
  - Do not restate step numbers or counts from the code. Re-check every changed paragraph against the Global Constraints prose rules.

- [ ] **Step 2: Make the before/after mock-ups.** Run `~/.claude/tools/nbdiff_png.py` with `L16a=<notebook>@<scratchpad>/L16a-example-base.ipynb`, then headless Chrome with `--virtual-time-budget=15000`, one PNG per changed cell. Copy them to `~/Desktop/L16a-mockups/` as `10-…png` onward, named by cell (for example `10-task2-visualization-text.png`).

- [ ] **Step 3: Look at every PNG**, then stop for JV with the folder and the file names.

---

### Task 5: Outputs, checks, and the commit

- [ ] **Step 1: Refresh the two figure outputs.** Replace the outputs of `budget-plot` and `colors-plot` with the default-settings figures, in the same three mime types the cells hold today (`image/png`, `image/svg+xml`, `text/html` with an `<img src="data:image/png;base64,…">`). Leave every other cell's outputs and the notebook metadata alone. (JV may prefer to rerun in VS Code instead; ask.)

- [ ] **Step 2: Run the style check.** `python3 instructor/validation/notebook_style_check.py --strict weeks/week-16/L16a/CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb`. Expected: no findings, or only findings that were there before Task 0.

- [ ] **Step 3: Run the suite.** Expected: every testset passes.

- [ ] **Step 4: Ask JV before committing.** The notebook commit would also take in his pending edits to the same file (the `policy` cell and the Task 3 bullets). Commit on `main` only with his OK, with the spec and this plan, and the attribution line.
