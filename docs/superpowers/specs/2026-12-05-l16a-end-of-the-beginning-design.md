# L16a design: The End of the Beginning (course story, key results, and a market on a social graph)

**Date:** 2026-12-05. **Status:** approved by Jeff 2026-12-05. Plan: `docs/superpowers/plans/2026-12-05-l16a-end-of-the-beginning.md`. **Meeting:** Monday 2026-12-07, the last
CHEME 5800 lecture. **Scope:** the L16a lecture notebook, a key-results slide deck, two example
notebooks built on one new market model, the course-package code for that model, one data file, the
figures, and the week-16 release files. It replaces the prototype `CourseSynthesis` notebook and
`weeks/week-16/src/Week16Core.jl`.

## 1. Intent

Jeff wants the last 5800 lecture to be fun. It closes the semester the way the CHEME 5660 L15b lecture
did, with a story in three parts and a deck of the course's key results, and then it runs one new
example that pulls a thread from every part of the course. The example is a market on a social graph:
traders listen to other traders, carry a hidden state, and send orders into a buy queue and a sell queue.
The lecture ends by pointing to CHEME 5820.

The lecture has four parts, in this order (Jeff, 2026-12-05):

1. **The End of the Beginning story,** from 5660 L15b, with a new beginning, middle, and end for 5800.
2. **Key-results slides** for all the major concepts, in the shape of the 5660 key-results deck.
3. **The example,** which illustrates many course themes, built with the course's code organization:
   types, `build(...)` methods, simple explicit code, queues for orders, and a graph for who listens to
   whom.
4. **Next steps:** CHEME 5820.

## 2. Goals, non-goals, anti-goals

**Goals**

- Students see the semester as one story in three parts, and can name what each part gave them.
- Students have one deck that states each key result and algorithm of the course, with notes on where
  the course used each result again.
- The example uses, in visible cells, code that students wrote or used this semester: a type with a
  `build(...)` method, `MyQueue`, the week 4 directed graph model and its search, a Markov chain,
  eigenvalues, weighted majority, and an MCP data pull.
- Students leave with a concrete picture of what 5820 adds, tied to pieces of the example.

**Non-goals**

- A compressed 5820 lecture. Neural networks, attention, and graph neural networks are named as next
  steps, not taught.
- A limit order book. Jeff chose one queue per side; the order book with a queue at each price is saved
  for later (memory: `wolfram-market-lob-variant-saved`).
- Trader cash and share accounts. The paper tracks them; this market does not (decided below).
- A student task or graded work. L16a has no lab and no problem set.

**Anti-goals (failure even if every notebook runs)**

- An example claim the code does not show. Every claim about the market's behavior is checked by a run
  before it is written (memory: `verify-model-claims-before-stating`). The throwaway test in §6 already
  disproved one guess.
- An example that is a tour of disconnected snippets. Each theme does a job in the market.
- An example that is too long to run in lecture. Each example stays within the example budget of about
  20 cells and 1,200 words (memory: `examples-keep-tight`).
- A deck that restates the lectures at length. One result per slide, short notes (memory:
  `slide-density`).

## 3. Constraints

- **Schedule.** Today is Saturday 12-05; the lecture is Monday 12-07. The order of work in §10 puts the
  pieces Jeff needs to present first.
- **House rules** (shared notebook style guide, `AGENTS.md`, and memory):
  - The lecture notebook is theory only: zero code cells, no Setup, at most six `##` sections counting
    Examples and Summary.
  - Prose: paragraphs of at most three sentences or about 60 words, one idea per sentence; learning
    objectives and key takeaways are exactly three bullets of two plain sentences.
  - No run values in markdown or comments; figures and at most one load-bearing table carry numbers.
  - No cross-week links and no lecture numbers in student text; refer to earlier weeks in words.
  - Every example code cell gets a "Let's …:" lead; every statement gets an in-line comment; no bare
    numbers in loops or checks.
  - Lecture code lives in `code/src` (the course package), not a week-level `src/`.
  - Figures follow the 5660 Plots style with the 5800 dark-theme changes; schematics follow the house
    SVG recipe.
- **Student background.** 5800 students have not seen a Wolfram rule this year (the last 5800 Wolfram
  material was the Rule 30 lab of Fall 2024), a dealer, or a market model. The example must define each
  term at first use (memory: `define-every-term-mentioned`).
- **Data access.** The SPY bars come from Alpaca, which needs keys from a free paper account. Students
  must be able to run the example without keys.

## 4. Approaches considered for the example

1. **Two examples (picked by Jeff, 2026-12-05).** Example 1, "Contagion on a social graph," builds the
   market and studies a panic. Example 2, "Replay a past day," drives the market with real SPY prices
   and lets traders learn whom to follow. Each fits the example budget, and the lecture has two
   examples, as 5660 L15b did. Most work.
2. **One example with five short tasks.** Least writing, but every theme gets one figure and almost no
   room. Rejected: too tight for 20 cells.
3. **One core example plus an advanced notebook.** Least lecture time, but it sidelines two themes Jeff
   said he loves (learning whom to follow, and the MCP replay). Rejected.

## 5. The lecture notebook

File: `weeks/week-16/L16a/CHEME-5800-L16a-Lecture-TheEndOfTheBeginning-Fall-2026.ipynb`. Shape copied
from 5660 L15b, with no code cells.

1. **Title block.** One-paragraph opening ("Previously, … Today, …"), three learning objectives, and the
   "What you need to know" box (core concepts and "for understanding").
2. **`## Examples`.** The two example links, each with a two-sentence description.
3. **`## The End of the Beginning`.** The three-part story (Jeff called the split "crazy good"):
   - **The beginning (weeks 1–5): how a computer stores data and runs algorithms.** Types, floating point,
     functions and tests, text, stacks and queues, recursion, sorting, graphs, search, shortest paths,
     maximum flow, and linear programming.
   - **The middle (weeks 6–9): linear algebra and learning from data.** Flux balance analysis, iterative
     solvers, the SVD, least squares, regularization and cross-validation, classification, and gradient
     descent.
   - **The end (weeks 10–15): decisions, connections, and dynamics.** Online learning and bandits, Markov
     models and MDPs, Q-learning, REST and MCP, linear state space models, ODE solvers, and structured
     state space models.
   - One sentence links to the key-results deck.
   - `### But Is the End Really the End?` with the Churchill quote, as in 5660.
4. **`## A Market on a Social Graph`.** *(My call, from the builder check.)* The theory of the example,
   so the examples stay within budget and Next Steps refers only to defined terms: the graph and its
   attention weights (the chance of looking), the n-color Wolfram rule table and its base-n rule number,
   the two kinds of traders, the two queues, and the dealer. It holds the Hidden-Attention figure and the
   queue-and-dealer schematic. (If the tabled eigenvalue task comes back, its derivation goes here too.) The lecture then has five `##` sections.
   The three learning objectives cover the story, the market, and the step to 5820.
5. **`## Next Steps`.** The 5820 bridge, tied to the example: a trader's hidden color is a hidden state
   (recurrent networks and LSTMs in 5820); the weights on whom a trader follows are attention
   (transformers and self-attention); the market is a graph (graph neural networks); learning whom to
   follow is training. (A power-iteration link, to 5820's eigendecomposition lecture, only if the tabled
   eigenvalue task comes back.) Then independent study (CHEME 4900/5999) and the 5820 roster link for Spring 2027.
   These topics are from the Spring 2026 5820 lectures; the builder confirms them against the Spring 2027
   schedule if one exists.
6. **`## Summary`** with three key takeaways, and a closing line ("not the end, but perhaps the end of the
   beginning").

## 6. The market model

### 6.1 What Jeff decided

- **Traders on a social graph.** A directed, weighted graph: an edge from trader j to trader i with weight
  w_ij means trader i pays attention to trader j. The Hidden-Attention figure (5660 archive,
  `lectures/instructor/archive/L15b-research-projects-2026-12-02/figs/Fig-L15b-Hidden-Attention`) shows it.
- **Hidden decision states as an n-color Wolfram rule** (Jeff, 2026-12-05). Each social trader has a
  color from 0 to n − 1. Color 0 places a Buy order, color n − 1 places a Sell order, and the middle colors
  all look like Hold to other traders, who see only the orders. The hidden ladder of the Hidden-Attention
  figure is one particular rule table, not a separate mechanism. Default n = 5.
- **Attention weights are the chance of looking** (Jeff). Each step, trader i looks at trader j with
  probability w_ij ≤ 1. A followed trader that i does not look at counts as Hold. *(Unseen = Hold is my
  call.)*
- **The graph model sets how many traders each trader follows** (Jeff: "some follow 4, other follows 7,
  some 1"). Every trader still uses one 9-column rule table: trader i, who follows m_i traders, adds up
  what it sees (Buy = 0, Hold = 1, Sell = 2), rescales the sum to 4 × sum / m_i, and rounds to a bin from 0
  to 8. With m_i = 4 this is the 5660 neighborhood sum. Under Rule 19280 a trader then needs a share of its
  followed traders to sell (1 seller when following 1–2, 2 when following 3–5, 3 when following 7, 4 when
  following 10), so the graph type decides how easily a panic spreads (Watts's cascade model, PNAS 2002).
  The rounding of ties is the builder's call.
- **The rule table and its number** (Jeff: encode as a base-b number, "part of the class"). The rule is an
  n × 9 table f(own color, bin) → next color. Its number is N = Σ f(c, b) · n^(9c + b): color 0 and bin 0
  are the lowest digit, and the base-n string lists the rows from color n − 1 down to color 0, each from bin
  8 down to bin 0, the order of the 5660 rule numbers. Julia: `parse(Int128, s, base = 5)` encodes and
  `permutedims(reshape(digits(N, base = 5, pad = 45), 9, 5))` decodes (both checked). A 5-color rule
  needs `Int128` (`Int64` throws `OverflowError`); 3 colors fit `Int64`, 7 need `BigInt`. The 5660 market
  is the 3-color table with identical rows, number 19280 · (1 + 3⁹ + 3¹⁸).
- **Default rule: the 5-color ladder of Rule 19280, reset after trading.** Middle colors move one color
  per signal (Rule 19280's entry Buy → one color down, Hold → stay, Sell → one color up); colors 0 and 4
  trade and return to color 2. Its number is
  `222222222 444332224 333221113 222110002 222222222` in base 5 (spaces between rows), which is
  14210861960908382543555913085937. The row for color 1 is Rule 19280's own base-3 string.
- **Graph types** (Jeff wants several). Each is a type with a `build(...)` method that returns the follow
  graph as a `MySimpleDirectedGraphModel` with attention weights: the 5660 grid (everyone follows 4
  neighbors with weight 1, a check against 5660), a random graph, a preferential-attachment graph, and a
  small-world ring. The exact list is the builder's call.
- **Two kinds of traders.** A few price-sensitive traders read the price; the rest are price-insensitive
  social traders who read only the graph. Jeff found this split interesting (2026-12-05).
- **One queue per side.** Orders go into a buy queue and a sell queue, first in, first out ("more like
  market orders only," Jeff, option A).
- **The paper's dealer sets the price.** The constant-product dealer of the Wolfram-markets paper
  (`Wolfram-markets-abm-paper/paper-arxiv/sections/methods.tex`).

### 6.2 One step of the market

1. **Social traders.** Trader i looks at each followed trader j with probability w_ij and reads that
   trader's last order (Buy, Hold, or Sell); unseen traders read as Hold. It rescales the sum to a bin and
   moves to the color f(own color, bin) of the rule table. A trader whose new color is 0 places a Buy order,
   and one whose new color is n − 1 places a Sell order. A small news probability ε, if kept, moves a
   trader one color either way (builder's call, checked by runs).
2. **Price-sensitive traders.** Each keeps an exponential moving average μ of the price it reads and the
   average distance σ from it, with its own window and band width β. Each acts on a fraction of steps: Buy
   when the price is below μ − βσ, Sell when above μ + βσ. Price-sensitive traders are nodes of the graph
   that social traders can follow, but they follow no one. *(My call: as in the throwaway test. In the
   replay they are the only traders who carry SPY information into the graph.)*
3. **Queues.** Each new order (trader, side, step) joins the back of its queue, in random order within the
   step.
4. **Matching.** Pairs from the fronts of the two queues fill against each other at the dealer's quoted
   price.
5. **Dealer.** The dealer holds Q shares and W cash, with W·Q fixed. It fills at most D orders per step from
   the front of the longer queue, keeping at least one share. For a net purchase of x shares the fill price
   is W/(Q − x), and the next quoted price is P_t = P_{t−1}(Q_{t−1}/(Q_{t−1} − x_t))². Depth h sets the
   starting shares, Q₀ = h × (number of traders), and W₀ = P₀Q₀. The dealer is never restocked.
6. **Waiting and canceling.** Unfilled orders wait in their queue and cancel after H steps.

Neighbors read orders as placed, filled or not (the paper's public intentions).

### 6.3 What the throwaway test showed (2026-12-05)

Scripts: `/private/tmp/claude-502/s/766535920897/scratchpad/spike/` (throwaway; 200 social traders, each
following 4 traders by preferential attachment, attention weights c × Exp(1)/4, a few seeds).

**The test used an earlier rule** (one push per seller seen, with probability equal to the attention), not
the n-color Wolfram rule above. The dealer and queue results should carry over; the spreading results
must be re-run, because Rule 19280 needs two sellers for most traders.

- **Selling arrives in order of search level.** Panic pinned at the trader with the most followers:
  median first-sell step 5, 25, 50, 93 at levels 1–4. Holds at every attention scale tried.
- **The eigenvalue rule holds without hidden states.** With K = 1, a 50-step burst of selling dies out
  when the largest eigenvalue λ of the attention matrix is at most 1.1 and sustains itself at λ ≥ 1.25.
  With a trader who sells at every step, the sell rates match the linear steady state (I − W/K)⁻¹ b when
  λ/K ≤ 0.5 and fall below it as λ/K nears 1.
- **Hidden ladders break the linear prediction.** "Spreads when λ > K" is false. With K = 2 a burst
  sustains only near λ/K ≈ 2; with K ≥ 3 it never sustained, even at λ/K = 3. The cause is not checked.
- **Price rule.** Moving the price by the count of waiting orders made it trend (one-step autocorrelation
  about 0.97) or collapse to zero. Price-sensitive traders acting every step made it swing (−0.8). The
  dealer, with price-sensitive traders acting on 10% of steps, gives excess kurtosis 3–4, one-step
  autocorrelation about 0.15, and some volatility clustering. A 50-step panic dropped the price 12–15%
  with a shallow dealer (h = 5, D = 10).

### 6.4 My calls in the model (Jeff can overrule)

- ~~No trader cash or share accounts: only the dealer limits trades.~~ **Replaced (Jeff, 2026-12-05):** each
  trader starts with cash and shares; a Buy needs the cash for one share at the dealer's price, and a Sell
  needs a share. Without budgets the ladder of Rule 19280 ran the price up without bound.
- The dealer fills at most D orders per step, so that a panic builds a visible sell queue.
- Orders cancel after H steps.
- Price-sensitive traders act on a fraction of steps.
- A followed trader that is not looked at reads as Hold.

### 6.5 Rules, closed and open markets, and what the built example shows (2026-12-05)

- **Rules are a setting** (Jeff): each trader has its own rule, so a market can mix rules, and
  `assignrule!(...)` switches a group of traders to another rule partway through a run. The panic of
  Example 1 is a switch to the rule whose every entry is the Sell end, for a few steps, and then back.
- **Closed and open markets** (Jeff: "closed gives me equilibrium behavior, while open is open - so at most a
  steady-state"). A closed market (`refresh = 0`) keeps the same traders, and its price levels off as most
  traders run out of the cash for one share. In an open market, a new player takes a social trader's seat
  with the chance `refresh` per step, with fresh cash and shares; its price rises to about a newcomer's
  cash and stays near it (preferential graph, seeds 5800, 1, and 2).
- **The panic, as built** (Example 1, 225 traders, the 10 most-followed social traders, 10 steps): the price
  falls on every graph, and a long sell queue builds only on the preferential-attachment graph. Traders who
  follow two or more panicking traders join the selling on the random, preferential, and small-world
  graphs (71–98% against 0–14% in the quiet control, default seed); no trader on the grid follows two of them. The search-level table of §7 was replaced by the number of panicking traders
  each trader follows, because on the preferential graph nearly every trader is one step from a hub.

## 7. Example 1: Contagion on a social graph

File: `weeks/week-16/L16a/CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb`. About 20 cells.

- **Setup.**
- **Task 1: build the market.** Build the rule from its base-5 number and print its table; build a follow
  graph with a graph type's `build(...)`; build the traders and the dealer; run a quiet market. One figure:
  price, and the lengths of the two queues. Themes: base-b numbers and integer types (weeks 1–2), types and
  `build(...)`, graphs, queues, the dealer.
- **Task 2: start a panic.** Pin a group of traders at Sell for a short burst (under Rule 19280 one trader
  alone cannot move traders who follow three or more). Compute each trader's search level from the group
  with the week 4 code (unit-weight `findshortestpath(...)` gives levels; the builder confirms this or adds
  a small level function). One figure: first-sell step against level, plus the price and the sell queue
  during the panic. Themes: graph search, a trader's color as a Markov chain. **Re-test** that first sells
  follow search levels under the n-color rule before writing the claim.
- **Task 3 while the eigenvalue task is tabled (my proposal): which graph types let a panic spread?** Run
  the same panic on each graph type and compare the price paths and the share of traders that sold. This
  is the graph-type comparison Jeff asked for; it needs a run to see whether the types differ enough to show.
- **Tabled task: does the panic spread?** Compute λ with `maximum(abs.(eigvals(W)))`. With K = 1, run the panic
  in a market with λ below 1 and one with λ above 1. Then run the second market with K = 2. One figure: the
  three price paths. Themes: eigenvalues and stability (week 14), power iteration (weeks 11 and 14),
  PageRank. **Tabled by Jeff on 2026-12-05 until he has seen the math written out.** *Fallback if Jeff cuts it (my proposal):* run the
  same panic with a deep and a shallow dealer, and rank the panic trader by followers instead of the
  left eigenvector; Next Steps then drops the power-iteration link.

## 8. Example 2: Replay a past day

**Dropped (Jeff, 2026-12-05).** With the Alpaca keys failing (401), the learning was tried on QQQ one-minute
closes (2024-03-08 and 2024-03-05, from the Wolfram markets paper data), with Jeff's rule that a Hold before a
move is wrong. Shuffling the moves gave the same attention shares, so the learning rewarded traders who act, not
traders who call the price. The replayed market's price rose 12–43% while QQQ fell, with minute-change
correlation −0.05 to −0.11. L16a ships with Example 1 only; `learnattention!(...)` stays in the package with its
tests. The text below is the original design.

File: `weeks/week-16/L16a/CHEME-5800-L16a-Example-ReplayPastDay-Fall-2026.ipynb`. About 20 cells.

- **Task 1: pull the data.** The instructor pulls SPY one-minute bars for one past day with an AI
  assistant (Claude Code) connected to the 5660 Alpaca server, through its `get_bars` tool, and saves them
  to `weeks/week-16/L16a/data/` as CSV. Historical bars are available with the market closed, so this can
  be a live demo in the 8 AM lecture. The notebook shows the request in a markdown cell and reads the CSV,
  so it runs without keys. *(My call, for the Monday deadline: no MCP client or server code is copied into
  week 16.)* Theme: REST and MCP (the server is built like the week 13 servers, with
  `build(MyMCPToolModel, ...)`).
- **Task 2: replay the day.** Price-sensitive traders read the real SPY price each minute; social traders
  read the graph. The market's own price does not feed back to the traders (the paper's Model A uses the
  same open design with QQQ minute bars). One figure: SPY against the market's price, with the queues.
- **Task 3: learn whom to follow.** Each social trader updates its attention weights with weighted
  majority after each minute: a followed trader whose last order disagreed with the next price move has
  its weight multiplied by (1 − η). Then the trader rescales its weights back to its own fixed total
  attention. *(My call, from the builder check: weighted majority predicts by each expert's share of the
  weight, so the shares are what it learns. Without the rescaling every weight only shrinks and λ can only
  fall, a foregone result.)* With the rescaling, learning moves attention between traders, and λ changes
  only through where the attention goes. Track λ and the share of attention on price-sensitive traders over
  the day; whether λ rises or falls is a test result, not a claim. Themes: online learning, eigenvalues.
  **Untested:** the throwaway test did not cover the replay with real data or the learning.

## 9. Code, data, figures, slides, release

- **Course package.** New file `code/src/SocialMarket.jl` (name is the builder's call) for the simulate
  function; types in `Types.jl` and `build(...)` methods in `Factory.jl`, following weeks 14 and 15.
  Reuses `MyQueue` and `MySimpleDirectedGraphModel`. Plain course-style Julia, documented, explicit loops.
- **Data.** One CSV of SPY one-minute bars for the chosen day. Day: a day with a sharp intraday drop; the
  builder proposes one (for example 2024-08-05) and checks the bars.
- **Figures.** Reuse the Hidden-Attention figure as is (memory: `ask-before-swapping-instructor-assets`);
  add one schematic of the queues and the dealer in the house SVG style.
- **Slides.** One deck, `weeks/week-16/L16a/slides/CHEME-5800-L16a-Slides-Fall-2026.tex`, with the
  `vnslides.sty` of week 15: title, "The course in three parts," a divider and one slide per key result or
  algorithm for each part (with "Used later" and "Builds on" notes), slides for the example, next steps,
  and a closing slide. Results are copied from each lecture deck with that deck's notation; weeks 1–3 and
  week 8 have no deck, so their slides are written from the notebooks. My call: one deck rather than the
  5660 pair of decks.
- **Release.** Update `weeks/week-16/README.md` and `release.toml`, remove the prototype notebook and
  `weeks/week-16/src`, and update `instructor/validation/week-16/runtests.jl` to run both examples.

## 10. Order of work

1. Course-package market code and its tests; re-run the §6.3 checks on the package code.
2. Example 1.
3. The lecture notebook.
4. The deck.
5. Example 2, including the data pull and an untested-pieces check.
6. Figures, release files, validation.

## 11. Open items for Jeff

- The eigenvalue task (Example 1, Task 3) is tabled (Jeff, 2026-12-05: "I need to see the math - not some
  animation"). When it comes back, start from a written derivation. Build the rest of the example first.
- The eigenvalue math under the n-color rule: with a threshold rule (two sellers for most traders), the
  linear argument of the explainer applies only to traders who move on one seller. The derivation must
  account for this before the task comes back.

## 12. Left to the builder

Parameter values (graph size, number of colors beyond the default, ε, D, H, h, windows, band widths, η),
the list of graph types, rounding of ties in the bin, function and file names, the replay day, figure
layout, and the exact wording, all within the house rules and checked by runs.
