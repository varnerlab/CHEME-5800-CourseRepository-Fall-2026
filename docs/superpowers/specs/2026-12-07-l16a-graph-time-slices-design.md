# L16a example: draw the time slices on the real social graph

Date: 2026-12-07. Size: a small change (one example notebook, one new function in `code/src`).

## Intent

The L16a example draws its time slices as a numbered square of tiles. Traders sit row by row in
trader-number order. Only on the grid do the tiles next to a trader mean anything. On the other
three graphs, side-by-side tiles have nothing to do with each other.

JV: "I think we should draw the actual graph, instead of forcing folks onto a grid. The grid is what
we did for Wolfram m = 4, but it's less intuitive here."

## Goals

- Both time-slice figures draw each trader as a dot on the real social graph, with its links:
  - Task 2, cell `budget-plot`: the orders each trader can back, closed and open market.
  - Task 3, cell `colors-plot`: the hidden colors, quiet control and panic.
- Each kind of graph keeps its own shape, as in `figs/Fig-Social-Graphs`.
- A trader sits in the same place in every panel of a figure, so students can follow it across steps.

## Non-goals

- No change to the market model, the runs, the panic table, or the other figures.
- No change to the lecture notebook, the deck, or the `Fig-Social-Graphs` schematic.

## Anti-goals

- A gray tangle of links that hides the dot colors.
- A picture that reads like a heatmap (see the no-heatmaps preference).
- Plotting helpers written inside the notebook.

## Approaches

- **A. Each kind in its own shape (picked by JV).** The grid is a lattice, the small world is a ring,
  and the random and preferential graphs use a spring layout that pulls the hubs to the middle.
  This matches the schematic students saw just before Task 3.
- **B. Hubs in the middle for every kind.** Distance from the center falls with the number of
  followers. Rejected: on the grid and the small world, every trader has about four followers, so
  both turn into a shapeless ring.
- **C. One spring layout for every kind.** Rejected: the grid and the ring lose their shapes.

JV also chose to redo both figures, not only Task 3.

## Calls made by Claude (JV can correct)

1. **Positions come from `code/src`, not the notebook.** A new public function in
   `code/src/SocialMarket.jl`, `traderpositions(graph; seed)`, returns an `N × 2` array with the
   `x` and `y` of each trader. It picks a private method by the kind of graph, as `_followlists`
   does:
   - grid: the lattice, row by row, as the grid builder numbers the traders;
   - small world: the ring, in trader-number order, as the small-world builder places them;
   - random and preferential attachment: a seeded spring layout (Fruchterman–Reingold) with a weak
     pull to the center, so a trader whom no one follows does not drift off.
   The code follows the beginner style: top-level functions, full docstrings, staged comments,
   no inner functions or splats. It gets an export line in `VLDataScienceMachineLearningPackage.jl`.
2. **No new package.** We write the spring layout ourselves rather than add NetworkLayout.jl or
   GraphRecipes.jl to the pinned environment.
3. **Links are thin, light, see-through gray lines with no arrowheads.** The grid's wrap-around
   links are not drawn, because they would cross the whole picture. The text says so.
4. **Dots.** The fill is the data, with today's palettes: the budget in Task 2, the hidden color in
   Task 3. A dot grows with the trader's number of followers, so hubs stand out. A black ring marks
   each trader of the panic group. A gray square marks each price-sensitive trader: filled with its
   budget color in Task 2, and gray in Task 3, where it has no hidden color.
5. **Figure layout.** Keep two rows of five steps and the legend panel on the right. Make the figure
   taller so each panel is square. Name the kind of graph in the figure title.
6. **Prose.** Rewrite the text that talks about tiles and row-by-row numbering: the visualization
   paragraphs before both figures, the "What do we see?" text after both figures, and the "Watch the
   grid" item in Things to Try. Re-describe the figures after rerunning, within the prose-density
   rules. Show JV before/after PNGs in `~/Desktop/L16a-mockups/` before keeping the prose.
7. **Uncommitted edits stay.** The working copy already holds edits to Task 3's opening, the policy
   cell, and the lecture notebook. Leave them as they are.

## Left to the builder

The spring constants and iteration count, the link alpha and width, the dot sizes, and the figure
size. Settle them by rendering all four kinds of graphs and looking at the figures.

## Verification

- Rerun the notebook with each of the four `graph_kind` values and look at both figures.
- Check that a trader's position is the same in every panel and between reruns with the same seed.
- Run `notebook_style_check.py --strict` on the example.
