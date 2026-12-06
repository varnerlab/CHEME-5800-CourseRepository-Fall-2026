# L16a: The End of the Beginning Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the last CHEME 5800 lecture: a theory notebook with the course story, a key-results deck, two example notebooks on a Wolfram market on a social graph, and the course-package code behind them.

**Architecture:** The market lives in the course package (`code/src`): a base-n Wolfram rule type, a social graph type built by graph kind, a dealer, and a market that sends orders into two `MyQueue`s. The examples build these with `build(...)` in visible cells and call `simulate(...)`. The week-16 validation suite tests the package code and runs both examples cell by cell, as the week-15 suite does.

**Tech Stack:** Julia (root environment), the course package `VLDataScienceMachineLearningPackage` (`code/src`), DataFrames, Plots, PrettyTables, Random, Distributions, Test; LaTeX beamer with the week-15 `vnslides.sty`; the 5660 Alpaca MCP server for one data pull.

**Spec:** `docs/superpowers/specs/2026-12-05-l16a-end-of-the-beginning-design.md`

## Global Constraints

- The lecture meets Monday 2026-12-07. Work in task order; Tasks 1–8 are what Jeff needs to present.
- No commits, pushes, or tags unless Jeff asks. Each task ends at a checkpoint, not a commit.
- Run Julia as `julia --startup-file=no --project=.` from the repository root.
- Every test goes in `instructor/validation/week-16/runtests.jl`, inside `@meeting "L16a" begin … end` blocks. Test helpers are top-level functions in that file.
- Course-package code is read by students: documented top-level functions, explicit loops and if-blocks, an in-line comment on every statement; no closures, `do` blocks, ternary chains, or `x || throw` one-liners (memories `course-package-commenting`, `lab-src-code-for-students`).
- Package names are lower case with no underscores (`ruletable`, not `rule_table`); data types are `My…Model`; graph kinds are singleton types, like `DijkstraAlgorithm()`.
- One code for what traders see, everywhere: Buy = `0`, Hold = `1`, Sell = `2`. Trader colors run `0 … n − 1`; color `0` places Buy and color `n − 1` places Sell.
- Lecture notebook: zero code cells, no Setup, five `##` sections; paragraphs ≤ 3 sentences or ~60 words; three learning objectives and three key takeaways of two plain sentences each.
- Example notebooks: about 20 cells and 1,200 words each; a "Let's …:" lead before every code cell; an in-line comment on every statement; no bare numbers in loops or checks; no run values in markdown or comments.
- Student text never names a lecture or week by number and never links to another week's folder.
- Every claim about market behavior in a notebook or slide is backed by a run from Task 5 or Task 9 (memory `verify-model-claims-before-stating`).
- The eigenvalue task is tabled. Build nothing for it, and leave λ out of Example 2.
- The pre-show reading rules and the writing-voice rules of `~/.claude/CLAUDE.md` apply to every notebook, slide, README, and docstring.

## Review Focus

1. A trader that no one follows and that follows no one (a price-sensitive trader nobody picked) must still be node `k` = trader `k` in the search graph, or every search level is shifted. Tested in Task 2.
2. The bin of a trader who follows one trader must stay in `0:8` (sum `2` → bin `8`); an off-by-one gives a `BoundsError` in the table lookup. Tested in Task 1.
3. The dealer must never sell its last share, even when the buy queue holds more orders than it can fill. Tested in Task 3.
4. An order placed at step `t` must still wait at step `t + patience − 1` and be canceled at step `t + patience`. Tested in Task 3.
5. Learning whom to follow must keep every attention weight in `[0, 1]`, because a weight is a chance of looking. Tested in Task 9.

---

### Task 1: Wolfram rules as base-n numbers

**Files:**
- Create: `code/src/SocialMarket.jl` (later tasks add to it)
- Modify: `code/src/Types.jl` (add `MyWolframRuleModel`), `code/src/Factory.jl` (its `build`), `code/src/VLDataScienceMachineLearningPackage.jl` (`using Random`; `include("SocialMarket.jl")` after `Eigen.jl`; exports)
- Modify: `weeks/week-16/L16a/Include.jl` (drop the `Week16Core` include and `using .Week16Core`; copy the IMPORTS block of `weeks/week-15/L15c/Include.jl` with `Test, DataFrames, PrettyTables, Plots, Random, Statistics, LinearAlgebra, CSV`)
- Test: `instructor/validation/week-16/runtests.jl` (replace both prototype `@meeting` blocks)

**Interfaces:**
- Produces:
  - `mutable struct MyWolframRuleModel` with `colors::Int64`, `table::Matrix{Int64}` (size `colors × 9`; row `c + 1` is own color `c`, column `b + 1` is bin `b`), `number::Integer`.
  - `build(MyWolframRuleModel, (colors = …, number = …))::MyWolframRuleModel`
  - `ruletable(number::Integer, colors::Int64)::Matrix{Int64}`
  - `rulenumber(table::Matrix{Int64})::Integer` — `Int64` when `colors^(9colors) − 1 ≤ typemax(Int64)`, else `Int128` when it fits, else `BigInt`.
  - `ladderrule(base::Int64, colors::Int64; reset::Bool = true)::Matrix{Int64}` — `base` is a 3-color rule number such as `19280`.
  - `neighborhoodbin(total::Int64, followed::Int64)::Int64`

- [ ] **Step 1: Write the failing tests**

```julia
@meeting "L16a" begin
    @testset "Wolfram rules as base-n numbers" begin
        ladder = [2 2 2 2 2 2 2 2 2;
                  2 0 0 0 1 1 2 2 2;
                  3 1 1 1 2 2 3 3 3;
                  4 2 2 2 3 3 4 4 4;
                  2 2 2 2 2 2 2 2 2]
        digits5 = "222222222444332224333221113222110002222222222"   # rows color 4 … 0, bins 8 … 0
        @test ladderrule(19280, 5) == ladder
        @test rulenumber(ladder) == parse(Int128, digits5, base = 5)
        @test rulenumber(ladder) == 14210861960908382543555913085937
        @test rulenumber(ladder) isa Int128
        @test ruletable(rulenumber(ladder), 5) == ladder
        @test_throws OverflowError parse(Int64, digits5, base = 5)
        same = repeat(permutedims(digits(19280, base = 3, pad = 9)), 3, 1)   # the 5660 market: three identical rows
        @test rulenumber(same) == 19280 * (1 + 3^9 + 3^18)
        @test rulenumber(same) isa Int64
        @test ladderrule(19280, 5; reset = false)[1, :] == [1, 0, 0, 0, 0, 0, 1, 1, 1]
        rule = build(MyWolframRuleModel, (colors = 5, number = rulenumber(ladder)))
        @test rule.table == ladder && rule.colors == 5
        @test_throws ArgumentError build(MyWolframRuleModel, (colors = 2, number = 0))
        # bins: the raw sum when following 4, the ends of the range when following 1
        @test neighborhoodbin(5, 4) == 5
        @test neighborhoodbin(0, 1) == 0 && neighborhoodbin(1, 1) == 4 && neighborhoodbin(2, 1) == 8
        @test all(0 <= neighborhoodbin(t, m) <= 8 for m in 1:30 for t in 0:2m)
        # sellers a middle-color trader needs to see before it moves toward Sell (spec §6.1)
        needed = Dict(1 => 1, 2 => 1, 3 => 2, 4 => 2, 5 => 2, 7 => 3, 10 => 4)
        for (m, k) in needed
            first_sell = findfirst(s -> ladder[3, neighborhoodbin(m + s, m) + 1] == 3, 0:m) - 1
            @test first_sell == k
        end
    end
end
```

- [ ] **Step 2: Run to see the failure**

Run: `julia --startup-file=no --project=. instructor/validation/week-16/runtests.jl`
Expected: FAIL with `UndefVarError: ladderrule not defined`.

- [ ] **Step 3: Implement in `code/src/SocialMarket.jl`**

- Digit order (spec §6.1): the entry for own color `c`, bin `b` is the base-n digit at position `9c + b`. `ruletable` reads `digits(number, base = colors, pad = 9colors)` row by row; `rulenumber` adds up in `BigInt`, then converts to the smallest type the Interfaces rule allows.
- A 3-color base rule's entry for bin `b` is `digits(base, base = 3, pad = 9)[b + 1]`.
- `ladderrule`: middle colors `1 … n − 2` move by the base entry (Buy → `c − 1`, Hold → `c`, Sell → `c + 1`, clamped to `0 … n − 1`). With `reset = true`, rows `0` and `n − 1` are all `div(n − 1, 2)`. With `reset = false`, they use the same clamped move.
- `neighborhoodbin(total, followed) = fld(8total + followed, 2followed)`, which is `4 · total / followed` rounded with ties up (my call; the spec leaves ties to the builder).
- `build(MyWolframRuleModel, data)` throws `ArgumentError` when `data.colors < 3`.

- [ ] **Step 4: Run to see the tests pass** (same command; the test set passes).
- [ ] **Step 5: Checkpoint**

### Task 2: Social graphs by kind, and the search graph

**Files:**
- Modify: `code/src/Types.jl` (`AbstractSocialGraphKind`, `GridSocialGraph`, `RandomSocialGraph`, `PreferentialSocialGraph`, `SmallWorldSocialGraph`, `MySocialGraphModel`), `code/src/Factory.jl` (its `build`), `code/src/SocialMarket.jl` (`searchgraph`, `followercounts`), exports
- Test: `instructor/validation/week-16/runtests.jl`

**Interfaces:**
- Consumes: `build(MyGraphEdgeModel, (id, source, target, weight))`, `build(MySimpleDirectedGraphModel, edges::Dict{Int64, MyGraphEdgeModel})` (renumbers nodes `1 … n` in sorted order), `findshortestpath(graph, start; algorithm = DijkstraAlgorithm())`.
- Produces:
  - `mutable struct MySocialGraphModel` with `kind::AbstractSocialGraphKind`, `followed::Vector{Vector{Int64}}` (the traders that trader `i` follows), `attention::Vector{Vector{Float64}}` (same shape; the chance of looking), `pricesensitive::Vector{Int64}`.
  - `build(MySocialGraphModel, (kind, number_of_traders, mean_followed, attention::Tuple{Float64,Float64}, number_of_price_sensitive, rewire::Float64, seed))`
  - `searchgraph(graph::MySocialGraphModel)::MySimpleDirectedGraphModel` — an edge `j → i` of weight `1.0` for each `i` that follows `j`, and a weight-`0.0` self-loop at every trader, so node `k` is trader `k`.
  - `followercounts(graph::MySocialGraphModel)::Vector{Int64}` — entry `j` is the number of traders who follow `j`.

- [ ] **Step 1: Write the failing tests**

```julia
@meeting "L16a" begin
    @testset "social graphs" begin
        N = 64
        for kind in (GridSocialGraph(), RandomSocialGraph(), PreferentialSocialGraph(), SmallWorldSocialGraph())
            settings = (kind = kind, number_of_traders = N, mean_followed = 4, attention = (0.5, 1.0),
                number_of_price_sensitive = 4, rewire = 0.1, seed = 5800)
            g = build(MySocialGraphModel, settings)
            social = setdiff(1:N, g.pricesensitive)
            @test length(g.followed) == N && length(g.attention) == N
            @test all(isempty(g.followed[k]) for k in g.pricesensitive)
            @test all(length(g.followed[i]) >= 1 for i in social)
            @test all(!(i in g.followed[i]) && allunique(g.followed[i]) for i in 1:N)
            @test all(0.5 <= w <= 1.0 for ws in g.attention for w in ws)
            @test build(MySocialGraphModel, settings).followed == g.followed   # the seed fixes the graph
            s = searchgraph(g)
            @test sort(collect(keys(s.nodes))) == collect(1:N)                 # node k is trader k
            i = last(social)
            j = first(g.followed[i])
            (d, _) = findshortestpath(s, s.nodes[j]; algorithm = DijkstraAlgorithm())
            @test d[i] == 1.0 && d[j] == 0.0
        end
        grid = build(MySocialGraphModel, (kind = GridSocialGraph(), number_of_traders = N, mean_followed = 4,
            attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 1))
        @test all(length(f) == 4 for f in grid.followed)                       # the 5660 grid
        @test_throws ArgumentError build(MySocialGraphModel, (kind = GridSocialGraph(), number_of_traders = N - 1,
            mean_followed = 4, attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 1))
        large = (number_of_traders = 400, mean_followed = 4, attention = (0.5, 1.0),
            number_of_price_sensitive = 0, rewire = 0.0, seed = 5800)
        pa = build(MySocialGraphModel, merge(large, (kind = PreferentialSocialGraph(),)))
        rnd = build(MySocialGraphModel, merge(large, (kind = RandomSocialGraph(),)))
        @test maximum(followercounts(pa)) > 2 * maximum(followercounts(rnd))   # hubs form only by preference
        @test sum(followercounts(pa)) == sum(length.(pa.followed))
    end
end
```

- [ ] **Step 2: Run to see the failure** — Expected: `UndefVarError: MySocialGraphModel not defined`.

- [ ] **Step 3: Implement the four kinds in `build(MySocialGraphModel, data)`**

Every kind draws from `Xoshiro(data.seed)`. Traders `1:number_of_price_sensitive` are price-sensitive and follow no one. Each attention weight is drawn uniformly from the `data.attention` range.
- `GridSocialGraph`: `number_of_traders` must be a perfect square (else `ArgumentError`). The grid is periodic, and each trader follows its 4 neighbors (up, down, left, right); `mean_followed` is ignored.
- `RandomSocialGraph`: each social trader follows `max(1, n)` traders, with `n` drawn from `Poisson(mean_followed)`, chosen uniformly without repeats.
- `PreferentialSocialGraph`: traders join in a random order; each follows `max(1, n)` earlier traders (`n` as above, capped at the number available) chosen with probability proportional to `1 + followers so far`.
- `SmallWorldSocialGraph`: a ring where each trader follows its `mean_followed` nearest traders (the extra one on the left when odd); each link moves to a uniform random trader with probability `rewire`, with no self-links and no repeats.

- [ ] **Step 4: Run to see the tests pass.**
- [ ] **Step 5: Checkpoint**

### Task 3: The dealer, the queues, and one market step

**Files:**
- Modify: `code/src/Types.jl` (`MyOrderModel`, `MyDealerModel`, `MySocialMarketModel`), `code/src/Factory.jl` (their `build`), `code/src/SocialMarket.jl` (`dealerprice`, `step!`), exports
- Test: `instructor/validation/week-16/runtests.jl`

**Interfaces:**
- Consumes: Task 1 (`MyWolframRuleModel`, `neighborhoodbin`), Task 2 (`MySocialGraphModel`), `MyQueue{T}` with `push!`, `popfirst!`, `peek`, `isempty`, `length`.
- Produces:
  - `struct MyOrderModel` with `trader::Int64`, `side::Int64` (`0` Buy, `2` Sell), `step::Int64`.
  - `mutable struct MyDealerModel` with `cash::Float64`, `shares::Float64`, `limit::Int64`; `build(MyDealerModel, (price, depth, number_of_traders, limit))` sets `shares = depth · number_of_traders` and `cash = price · shares`.
  - `dealerprice(dealer::MyDealerModel)::Float64` = `cash / shares`. (`quote` is a Julia keyword.)
  - `mutable struct MySocialMarketModel` with `graph`, `rule`, `dealer`, `colors::Vector{Int64}`, `lastorders::Vector{Int64}`, `buyqueue::MyQueue{MyOrderModel}`, `sellqueue::MyQueue{MyOrderModel}`, `news::Float64`, `patience::Int64`, `activity::Float64`, `window::Vector{Float64}`, `band::Vector{Float64}`, `average::Vector{Float64}`, `spread::Vector{Float64}` (the last four indexed like `graph.pricesensitive`), `attentiontotal::Vector{Float64}`, `rng::Xoshiro`.
  - `build(MySocialMarketModel, (graph, rule, dealer, news, patience, activity, windows::Tuple{Float64,Float64}, bands::Tuple{Float64,Float64}, seed))`: every color starts at `div(rule.colors − 1, 2)` and every last order at `1`; each price-sensitive trader draws its window and band uniformly from the two ranges; `average` starts at the dealer's price and `spread` at 1% of it; `attentiontotal[i] = sum(graph.attention[i])`.
  - `step!(market::MySocialMarketModel, t::Int64; outsideprice::Union{Nothing,Float64} = nothing, panic::Vector{Int64} = Int64[])::NamedTuple` returning `(price, buys, sells, matched, dealer, canceled, buyqueue, sellqueue)`; `dealer` is `x`, the net shares the dealer sold (negative when it filled sells).

- [ ] **Step 1: Write the failing tests**

```julia
@meeting "L16a" begin
    @testset "dealer, queues, and one step" begin
        N = 20; limit = 3; patience = 4; P0 = 100.0; depth = 5.0
        d = build(MyDealerModel, (price = P0, depth = depth, number_of_traders = N, limit = limit))
        @test d.shares == depth * N && dealerprice(d) == P0
        g = build(MySocialGraphModel, (kind = RandomSocialGraph(), number_of_traders = N, mean_followed = 3,
            attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 3))
        rule = build(MyWolframRuleModel, (colors = 5, number = rulenumber(ladderrule(19280, 5))))
        m = build(MySocialMarketModel, (graph = g, rule = rule, dealer = d, news = 0.0, patience = patience,
            activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0), seed = 1))
        K = d.cash * d.shares
        Q = d.shares
        # every trader panics at step 1: N sells, and the dealer fills `limit` of them
        r = step!(m, 1; panic = collect(1:N))
        @test r.sells == N && r.buys == 0 && r.matched == 0 && r.dealer == -limit
        @test r.sellqueue == N - limit
        @test r.price ≈ P0 * (Q / (Q + limit))^2          # P_t = P_{t-1} (Q/(Q - x))^2 with x = -limit
        @test m.dealer.cash * m.dealer.shares ≈ K         # W·Q is fixed
        # the panic traders return to the middle color, so no new orders arrive while the dealer fills
        for t in 2:patience
            step!(m, t)
        end
        @test length(m.sellqueue) == N - patience * limit # step-1 orders still wait at step `patience`
        r_cancel = step!(m, 1 + patience)
        @test r_cancel.canceled == N - patience * limit && r_cancel.sellqueue == 0
        # the dealer never sells its last share
        small = build(MyDealerModel, (price = P0, depth = 2.0 / N, number_of_traders = N, limit = 10))
        m2 = build(MySocialMarketModel, (graph = g, rule = rule, dealer = small, news = 0.0, patience = patience,
            activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0), seed = 2))
        for k in 1:5
            push!(m2.buyqueue, MyOrderModel(k, 0, 1))
        end
        r2 = step!(m2, 1)
        @test r2.dealer == 1 && m2.dealer.shares >= 1.0
    end
end
```

- [ ] **Step 2: Run to see the failure** — Expected: `UndefVarError: MyDealerModel not defined`.

- [ ] **Step 3: Implement `step!` in this order (spec §6.2)**

1. Social trader `i` reads `lastorders` from the step before (all traders update together): `total` adds `lastorders[j]` for each followed `j` it looks at (`rand(rng) < w_ij`) and `1` for each it does not; `bin = neighborhoodbin(total, length(followed[i]))`; new color `rule.table[color + 1, bin + 1]`; with probability `news`, one color up or down (clamped); a trader in `panic` takes color `n − 1`. Color `0` places Buy and color `n − 1` places Sell.
2. Price-sensitive trader `k` reads `p = outsideprice`, or `dealerprice(dealer)` when it is `nothing`; updates `average += (p − average) / window` and `spread += (abs(p − average) − spread) / window`; then, with probability `activity`, places Buy when `p < average − band · spread` and Sell when `p > average + band · spread`.
3. New orders join their queues in a random order (`shuffle(rng, …)`), each as `MyOrderModel(trader, side, t)`.
4. Cancel: while the front order of a queue has `t − order.step ≥ patience`, pop it and count it in `canceled`.
5. Match: while both queues hold orders, pop one from each front and count the pair in `matched`.
6. Dealer: fill up to `limit` orders, one share each, from the queue that still holds orders, never leaving the dealer with fewer than one share. With `x` = buys filled − sells filled, the fill price is `cash / (shares − x)`, then `cash += fill · x` and `shares −= x`.
7. `lastorders` holds this step's orders, with `1` for traders who placed none.

- [ ] **Step 4: Run to see the tests pass.**
- [ ] **Step 5: Checkpoint**

### Task 4: `simulate(...)`

**Files:** Modify `code/src/SocialMarket.jl`, exports. Test: `instructor/validation/week-16/runtests.jl`.

**Interfaces:**
- Consumes: Task 3 `step!`, Task 2 `followercounts`.
- Produces: `simulate(market::MySocialMarketModel, number_of_steps::Int64; panicgroup::Vector{Int64} = Int64[], panicsteps::UnitRange{Int64} = 1:0, outsideprices::Union{Nothing,Vector{Float64}} = nothing)::NamedTuple` returning `(record::DataFrame, firstsell::Vector{Int64})`. The record has one row per step with columns `step, price, buys, sells, matched, dealer, canceled, buyqueue, sellqueue`. Entry `firstsell[i]` is the first step trader `i` placed a Sell order, or `0` if never. Step `t` passes `outsideprices[t]` to `step!`; fewer prices than steps throws `ArgumentError`.
- Test helper (top level in `runtests.jl`, reused in Task 9): `testmarket(seed::Int64)::MySocialMarketModel` — preferential graph of 100 traders, `mean_followed = 4`, attention `(0.5, 1.0)`, 5 price-sensitive traders; the ladder rule; dealer price `100.0`, depth `5.0`, limit `5`; `news = 0.01`, `patience = 5`, `activity = 0.1`, windows `(10.0, 40.0)`, bands `(1.0, 2.0)`.

- [ ] **Step 1: Write the failing tests**

```julia
@meeting "L16a" begin
    @testset "simulate" begin
        number_of_steps = 200
        panicsteps = 50:60
        market = testmarket(5800)
        counts = followercounts(market.graph)
        social = setdiff(1:length(counts), market.graph.pricesensitive)
        group = social[sortperm(counts[social]; rev = true)[1:5]]
        out = simulate(market, number_of_steps; panicgroup = group, panicsteps = panicsteps)
        @test out.record.step == collect(1:number_of_steps)
        @test all(1 <= out.firstsell[i] <= first(panicsteps) for i in group)
        @test all(p > 0 for p in out.record.price)
        @test simulate(testmarket(9), number_of_steps).record == simulate(testmarket(9), number_of_steps).record
        @test_throws ArgumentError simulate(testmarket(9), 10; outsideprices = fill(100.0, 9))
    end
end
```

- [ ] **Step 2: Run to see the failure** — Expected: `MethodError` or `UndefVarError` for `simulate`.
- [ ] **Step 3: Implement** `simulate` as a loop over `step!`, passing `panicgroup` on steps in `panicsteps`.
- [ ] **Step 4: Run to see the tests pass.**
- [ ] **Step 5: Checkpoint**

### Task 5: Re-run the checks under the n-color rule (gate for the example claims)

**Files:**
- Create: `instructor/validation/week-16/market_checks.jl` (instructor only; prints a table)
- Modify: spec §6.3 (append the new results, dated)

- [ ] **Step 1: Write the script.** For each graph kind (a grid of 196, and random, preferential, and small-world graphs of 200 social plus 20 price-sensitive traders), seeds 1–5, and the ladder rule, measure:
  - a quiet market of 5,000 steps: excess kurtosis of the one-step log growth, its one-step autocorrelation, the mean `abs` autocorrelation at lags 1–10, the share of steps with no price change, and the mean and largest queue lengths;
  - a panic of the 10 social traders with the most followers, steps 1001–1050: the lowest price against a same-seed run without the panic, the share of social traders who sold after step 1050, and the largest sell queue;
  - the median first-sell step at each search level from the panic group (levels from `findshortestpath` on `searchgraph`, the minimum over the group).
- [ ] **Step 2: Run it:** `julia --startup-file=no --project=. instructor/validation/week-16/market_checks.jl`. Tune depth, limit, patience, activity, news, the attention range, and `mean_followed` until the quiet price neither runs off nor stays flat on most steps and the panic visibly moves the price on at least one graph kind.
- [ ] **Step 3: Record** the settings and the results table in spec §6.3.
- [ ] **Step 4: Gate.** If first sells do not follow search levels, or the graph kinds do not differ under the panic, stop and show Jeff the table before writing Example 1. Write no claim the table does not show.

### Task 6: Example 1, "Contagion on a social graph"

**Files:**
- Create: `weeks/week-16/L16a/CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb`
- Create: `weeks/week-16/L16a/figs/Fig-Hidden-Attention/` (the `.svg`, `.pdf`, `.png`, and `.tex` of `../CHEME-5660-CourseRepository-Fall-2026/lectures/instructor/archive/L15b-research-projects-2026-12-02/figs/Fig-L15b-Hidden-Attention`, unchanged except for the file names)
- Test: `instructor/validation/week-16/runtests.jl` (copy the week-15 `run_example`, `nbvar`, and `cell_source` helpers, with the notebook path as an argument; add `import JSON` and `import REPL`)

**Interfaces:** Consumes Tasks 1–4 and the settings recorded in Task 5.

- [ ] **Step 1: Write the failing test**

```julia
@meeting "L16a" begin
    @testset "Example 1 runs" begin
        ws = run_example(EXAMPLE1)
        @test nbvar(ws, :rule).number == rulenumber(ladderrule(19280, 5))
        @test nbvar(ws, :rule).number isa Int128
        @test Set(typeof.(collect(keys(nbvar(ws, :panic_runs))))) ==
            Set([GridSocialGraph, RandomSocialGraph, PreferentialSocialGraph, SmallWorldSocialGraph])
    end
end
```

- [ ] **Step 2: Run** — Expected: FAIL, the notebook does not exist.
- [ ] **Step 3: Write the notebook** with nbformat 4.5 cell ids (`settings` on the settings cell, ids ending in `-plot` on plot cells), the L15c Setup cell, and spec §7's tasks:
  - Task 1, build the market: the rule from `parse(Int128, "…", base = 5)` with its table shown by `ruletable`; a graph from `build(MySocialGraphModel, …)`; the dealer and market from `build(...)`; a quiet run; one figure of the price and the two queue lengths.
  - Task 2, start a panic: the panic group from `followercounts`; search levels from `findshortestpath` on `searchgraph`, the minimum over the group in a visible loop; one figure of first-sell step against level, with the price and the sell queue.
  - Task 3, which graph kinds let a panic spread: the same panic on each kind, stored in `panic_runs::Dict{AbstractSocialGraphKind, NamedTuple}`; one figure of the four price paths.
  - Figures follow memory `figure-style-5660-recipe`; tables follow `pretty-table-style-5660`.
- [ ] **Step 4: Run the suite**; then run the notebook in the VS Code kernel harness (memory `vscode-notebook-kernel-harness`) and look at every figure.
- [ ] **Step 5: Read every markdown cell** against the house rules and the voice rules, and scan for sentences that start with a backticked name.
- [ ] **Step 6: Checkpoint**

### Task 7: The lecture notebook

**Files:**
- Create: `weeks/week-16/L16a/CHEME-5800-L16a-Lecture-TheEndOfTheBeginning-Fall-2026.ipynb`
- Create: `weeks/week-16/L16a/figs/Fig-Queues-Dealer/Fig-Queues-Dealer.{tex,svg,pdf}` (house SVG recipe: memories `svg-dark-theme-recipe`, `week-03-reorg-decisions`)
- Delete: `weeks/week-16/L16a/CHEME-5800-L16a-Lecture-CourseSynthesis-Fall-2026.ipynb`, `weeks/week-16/src/`
- Test: `instructor/validation/week-16/runtests.jl`

- [ ] **Step 1: Write the failing test**

```julia
@meeting "L16a" begin
    @testset "lecture notebook shape" begin
        nb = JSON.parsefile(LECTURE)
        @test count(c -> c["cell_type"] == "code", nb["cells"]) == 0
        headings = String[]
        for c in nb["cells"]
            c["cell_type"] == "markdown" || continue
            append!(headings, [m.match for m in eachmatch(r"(?m)^## .+$", join(c["source"]))])
        end
        @test headings == ["## Examples", "## The End of the Beginning", "## A Market on a Social Graph",
                           "## Next Steps", "## Summary"]
        @test !isdir(joinpath(WEEK_ROOT, "src"))
    end
end
```

- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Write the notebook** from spec §5, in the shape of `../CHEME-5660-CourseRepository-Fall-2026/lectures/week-15/L15b/CHEME-5660-L15b-Lecture-The-End-of-the-Beginning-Fall-2026.ipynb`. The market section defines every term the examples use: the graph and the chance of looking, colors and the rule table, the base-n rule number, the bin, the two kinds of traders, the two queues, canceling after a wait, and the dealer with P_t = P_{t−1}(Q_{t−1}/(Q_{t−1} − x_t))². It holds both figures. Next Steps names the 5820 topics of spec §5 item 5 and links `https://classes.cornell.edu/browse/roster/SP27/class/CHEME/5820`.
- [ ] **Step 4: Run the suite and the style check:** `python3 instructor/validation/notebook_style_check.py weeks/week-16/L16a/*.ipynb --strict`.
- [ ] **Step 5: Read every paragraph as a student** and fix it.
- [ ] **Step 6: Checkpoint**

### Task 8: The key-results deck

**Files:**
- Create: `weeks/week-16/L16a/slides/CHEME-5800-L16a-Slides-Fall-2026.tex`; a `Makefile` from `weeks/week-15/L15a/slides/Makefile` with `TEXFILE`, `BUILD_DIR`, and `FIGURE_STEMS` changed; copies of `vnslides.sty`, `vnslides-base.sty`, `vnflow.sty`, and `assets/cornell-seal.pdf`

- [ ] **Step 1: Write the deck** in the shape of `../CHEME-5660-CourseRepository-Fall-2026/lectures/week-15/L15b/slides/CHEME-5660-L15b-Key-Results-Slides-Fall-2026.tex`: a title slide; "The Course in Three Parts"; a divider for each part listing the topics of spec §5 item 3; one slide per key result or algorithm, copied with its notation from the deck that teaches it (`weeks/week-NN/L*/slides/*.tex`), and written from the notebooks for weeks 1–3 and 8; a "Used later" note on beginning and middle slides and a "Builds on" note on end slides; two example slides (the market schematic and the Task 6 panic figure); one Next Steps slide; a closing slide. At most two short sentences under a figure (memory `slide-density`).
- [ ] **Step 2: Build:** `make -C weeks/week-16/L16a/slides`. Expected: a PDF, no LaTeX errors, and no overfull box wider than 5pt.
- [ ] **Step 3: Read every slide** in the PDF and check each copied result against its source deck.
- [ ] **Step 4: Checkpoint**

### Task 9: Example 2, "Replay a past day"

**Files:**
- Create: `weeks/week-16/L16a/data/SPY-1min-<date>.csv` (columns `timestamp, open, high, low, close, volume`)
- Modify: `code/src/SocialMarket.jl` (`learnattention!`), exports
- Create: `weeks/week-16/L16a/CHEME-5800-L16a-Example-ReplayPastDay-Fall-2026.ipynb`
- Test: `instructor/validation/week-16/runtests.jl`

**Interfaces:**
- Produces: `learnattention!(market::MySocialMarketModel, move::Int64; η::Float64)::Nothing`. For each social trader, each followed trader whose last order was Buy when `move < 0`, or Sell when `move > 0`, has its weight multiplied by `1 − η`. The trader's weights are then rescaled to `attentiontotal[i]`, and each weight is capped at `1.0`. Nothing changes when `move == 0`. The `move` is the sign of the next change in the price the price-sensitive traders read.

- [ ] **Step 1: Pull the data.** Using Jeff's Alpaca paper credentials (`~/.alpaca/apidata.toml`, market data only), call the `get_bars` tool of the 5660 Alpaca MCP server (`../CHEME-5660-CourseRepository-Fall-2026/lectures/week-15/L15b/paper-test/alpaca-mcp`) for SPY one-minute bars over one regular session with a sharp intraday drop. Start from 2024-08-05 and confirm the drop in the bars. Save the CSV. Never write the key or secret into any file in this repository.
- [ ] **Step 2: Write the failing tests**

```julia
@meeting "L16a" begin
    @testset "learning whom to follow" begin
        η = 0.5
        market = testmarket(5800)
        i = first(setdiff(1:length(market.graph.followed), market.graph.pricesensitive))   # a social trader
        buyer = market.graph.pricesensitive[1]
        seller = market.graph.pricesensitive[2]
        market.graph.followed[i] = [buyer, seller]
        market.graph.attention[i] = [0.5, 0.5]
        market.attentiontotal[i] = 1.0
        market.lastorders[buyer] = 0
        market.lastorders[seller] = 2
        learnattention!(market, -1; η = η)                 # the price fell, so the seller was right
        w = 0.5 * (1 - η)
        @test market.graph.attention[i] ≈ [w, 0.5] ./ (w + 0.5)
        market.graph.attention[i] = [0.9, 0.9]             # rescaling would push the seller's weight above 1
        market.attentiontotal[i] = 1.8
        learnattention!(market, -1; η = η)
        @test market.graph.attention[i][2] == 1.0
        @test all(0.0 <= x <= 1.0 for ws in market.graph.attention for x in ws)
        before = deepcopy(market.graph.attention)
        learnattention!(market, 0; η = η)
        @test market.graph.attention == before
    end
end
@meeting "L16a" begin
    @testset "Example 2 runs" begin
        ws = run_example(EXAMPLE2)
        @test length(nbvar(ws, :spy_close)) == nrow(nbvar(ws, :replay).record)
    end
end
```

- [ ] **Step 3: Run to see them fail; implement `learnattention!`; run to see the learning test pass.**
- [ ] **Step 4: Write the notebook** (spec §8). Task 1 reads the CSV and shows, in a markdown cell, the request Jeff typed into Claude Code. Task 2 replays the day with `simulate(...; outsideprices = …)` and plots SPY against the market's price and the queues. Task 3 calls `learnattention!` after each minute and plots the share of attention on price-sensitive traders. Run the replay and the learning and look at the figures before writing any claim; if the learning shows nothing visible, report to Jeff instead.
- [ ] **Step 5: Run, execute in the kernel harness, and read every cell** (as in Task 6, Steps 4–5).
- [ ] **Step 6: Checkpoint**

### Task 10: Release files and the full validation

**Files:**
- Modify: `weeks/week-16/README.md` and `weeks/week-16/release.toml` (`version = "1.0"`, `status = "ready"`; `entry_notebooks` = the lecture; `supporting_notebooks` = both examples; `datasets` = the CSV, both figures' `.svg`, and the slides PDF; `student_paths = ["README.md", "L16a"]`; `[validation] external_packages_required = true`)

- [ ] **Step 1: Update both files**, following `weeks/week-15/README.md` and `weeks/week-15/release.toml`.
- [ ] **Step 2: Run the full validation:** `julia --startup-file=no --project=. instructor/validation/week-16/runtests.jl` and `python3 -m unittest discover -s instructor/validation -p 'test_week_bundles.py'`. Expected: both pass.
- [ ] **Step 3: Run one batched codex review of the whole diff** (read-only sandbox; memories `verify-with-codex-before-reporting`, `codex-review-use-read-only-sandbox`) and fix what it confirms.
- [ ] **Step 4: Report to Jeff** what was built and verified, with at most one question. Do not commit, tag, or push until he asks.
