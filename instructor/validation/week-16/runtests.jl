using LinearAlgebra
using Test
import Random # seeded random states
import JSON # reads the notebooks
import REPL # runs notebook cells with the soft scope of a notebook

const WEEK_ROOT = normpath(joinpath(@__DIR__, "..", "..", "..", "weeks", "week-16"))
include(joinpath(@__DIR__, "..", "release_scope.jl"))

# Plot rendering runs in CI without a window server.
get!(ENV, "GKSwstype", "100")

# A random-number generator that gives the same number every time, so every trader of a spring layout starts at
# the same point. The tests use it to check that the layout never divides by zero.
struct SameStartRNG <: Random.AbstractRNG end
Random.rand(::SameStartRNG, ::Random.SamplerTrivial{Random.CloseOpen01{Float64}}) = 0.3

released("L16a") && include(joinpath(WEEK_ROOT, "L16a", "Include.jl"))
const LECTURE = joinpath(WEEK_ROOT, "L16a", "CHEME-5800-L16a-Lecture-TheEndOfTheBeginning-Fall-2026.ipynb")
const EXAMPLE1 = joinpath(WEEK_ROOT, "L16a", "CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb")

"""
Run an example notebook in a fresh module. Replace named settings before evaluation. Render plots on request
to catch failures hidden by lazy drawing.
"""
function run_example(path::String; settings = (;), render = false)
    workspace = Module(:L16aExampleValidation)
    Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path)))
    for (i, cell) in enumerate(JSON.parsefile(path)["cells"])
        cell["cell_type"] == "code" || continue
        source = join(cell["source"])
        id = cell["id"]
        if id == "settings"
            for (name, value) in pairs(settings)
                pattern = Regex("^$(name) = [^;]*;", "m")
                @assert occursin(pattern, source) "unknown example setting: $(name)"
                source = replace(source, pattern => "$(name) = $(repr(value));"; count = 1)
            end
        end
        result = Base.include_string(REPL.softscope, workspace, source, joinpath(dirname(path), "validation-cell-$(i).jl"))
        if render && endswith(id, "-plot")
            svg = Base.invokelatest(repr, MIME("image/svg+xml"), result)
            @test occursin("<svg", svg)
        end
    end
    return workspace
end

"""Read a global set by the notebook's code cells."""
nbvar(ws::Module, name::Symbol) = Core.eval(ws, name)

"""Build an n-color policy that gives every middle color the same base rule."""
function samepolicy(base::Int64, colors::Int64)
    K = div(colors - 1, 2)
    rules = Dict{Int64, Int64}()
    for s in (-K + 1):(K - 1)
        rules[s] = base
    end
    return build(MyTraderPolicyModel, (colors = colors, rules = rules))
end

"""Build the 100-trader preferential market of the simulate and learning tests."""
function testmarket(seed::Int64)
    graph = build(MySocialGraphModel, (kind = PreferentialSocialGraph(), number_of_traders = 100, mean_followed = 4,
        attention = (0.5, 1.0), number_of_price_sensitive = 5, rewire = 0.0, seed = seed))
    policy = samepolicy(6426, 5)
    dealer = build(MyDealerModel, (price = 100.0, depth = 5.0, number_of_traders = 100, limit = 5))
    return build(MySocialMarketModel, (graph = graph, policy = policy, dealer = dealer, news = 0.01, patience = 5,
        activity = 0.1, windows = (10.0, 40.0), bands = (1.0, 2.0), cash = 1000.0, holdings = 10, refresh = 0.0, seed = seed))
end

@meeting "L16a" begin
    @testset "trader policies and the ladder" begin
        # rows: own colors -2 (the Sell end) to 2 (the Buy end); columns: bins -4 to 4
        ladder = [ 0  0  0  0  0  0  0  0  0;
                  -2 -2 -2 -1 -1  0  0  0 -2;
                  -1 -1 -1  0  0  1  1  1 -1;
                   0  0  0  1  1  2  2  2  0;
                   0  0  0  0  0  0  0  0  0]
        signals = digits(6426, base = 3, pad = 9) .- 1                              # Rule 6426, bins -4 … 4
        policy = samepolicy(6426, 5)
        @test policy.colors == 5 && policy.rules == Dict(-1 => 6426, 0 => 6426, 1 => 6426)
        @test policy.table == ladder                                                # the policy and the ladder give the next color
        @test [policy(s, b) for s in -1:1, b in -4:4] == repeat(permutedims(signals), 3, 1)
        @test policy(0, 3) == 1 && policy(0, 0) == 0 && policy(0, -3) == -1 && policy(0, 4) == -1
        mixed = build(MyTraderPolicyModel, (colors = 5, rules = Dict(-1 => 6426, 0 => 6426, 1 => 377)))
        @test mixed.table[[1, 2, 3, 5], :] == ladder[[1, 2, 3, 5], :]
        @test mixed.table[4, :] == 1 .+ digits(377, base = 3, pad = 9) .- 1           # color 1 steps by the signals of Rule 377
        @test mixed(1, -4) == 1 && mixed(1, 4) == -1                                # Rule 377: Buy in bin -4, Sell in bin 4
        seven = samepolicy(6426, 7)
        @test size(seven.table) == (7, 9) && all(seven.table[[1, 7], :] .== 0)      # both ends return to color 0
        @test seven.table[2:6, :] == (-2:2) .+ permutedims(signals)
        @test_throws ArgumentError build(MyTraderPolicyModel, (colors = 2, rules = Dict{Int64, Int64}()))
        @test_throws ArgumentError build(MyTraderPolicyModel, (colors = 4, rules = Dict(0 => 6426, 1 => 6426)))   # no middle color
        @test_throws ArgumentError build(MyTraderPolicyModel, (colors = 5, rules = Dict(-1 => 6426, 0 => 6426)))   # color 1 has no rule
        @test_throws ArgumentError build(MyTraderPolicyModel, (colors = 5, rules = Dict(-2 => 0, -1 => 6426, 0 => 6426, 1 => 6426)))   # an end has no rule
        @test_throws ArgumentError build(MyTraderPolicyModel, (colors = 5, rules = Dict(-1 => 3^9, 0 => 6426, 1 => 6426)))   # nine base-3 digits at most
        @test_throws ArgumentError policy(2, 0)                                     # the ladder, not the policy, moves an end
        @test_throws ArgumentError policy(0, 5)                                     # the bins run from -4 to 4
        # bins: the raw sum when following 4, the ends of the range when following 1, halves toward Sell
        @test neighborhoodbin(-1, 4) == -1
        @test neighborhoodbin(-1, 1) == -4 && neighborhoodbin(0, 1) == 0 && neighborhoodbin(1, 1) == 4
        @test neighborhoodbin(1, 8) == 0 && neighborhoodbin(-1, 8) == -1            # 4 ⋅ 1/8 = 1/2 rounds down to 0, -1/2 to -1
        @test all(-4 <= neighborhoodbin(t, m) <= 4 for m in 1:30 for t in -m:m)
        # sellers a middle-color trader needs to see, with the rest holding, before it moves toward Sell (spec §6.1)
        needed = Dict(1 => 1, 2 => 1, 3 => 2, 4 => 2, 5 => 2, 7 => 3, 10 => 4)
        for (m, k) in needed
            first_sell = findfirst(sellers -> ladder[3, neighborhoodbin(-sellers, m) + 5] == -1, 0:m) - 1
            @test first_sell == k
        end
    end
end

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
            @test all(length(g.attention[i]) == length(g.followed[i]) for i in 1:N)
            @test all(0.5 <= w <= 1.0 for ws in g.attention for w in ws)
            @test build(MySocialGraphModel, settings).followed == g.followed   # the seed fixes the graph
            s = searchgraph(g)
            @test sort(collect(keys(s.nodes))) == collect(1:N)                 # node k is trader k
            i = last(social)
            j = first(g.followed[i])
            (d, _) = findshortestpath(s, s.nodes[j]; algorithm = DijkstraAlgorithm())
            @test d[i] == 1.0 && d[j] == 0.0
            xy = traderpositions(g)                                            # the picture of the graph
            @test size(xy) == (N, 2)
            @test all(isfinite, xy) && all(-1.0 .<= xy .<= 1.0)                # every trader inside the picture
            @test traderpositions(build(MySocialGraphModel, settings)) == xy   # the seed fixes the picture
            links = traderlinks(g)
            @test all(i < j for (i, j) in links) && allunique(links)           # each pair once
            @test all((j in g.followed[i]) || (i in g.followed[j]) for (i, j) in links)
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
        notebook = build(MySocialGraphModel, (kind = PreferentialSocialGraph(), number_of_traders = 225, mean_followed = 4,
            attention = (0.5, 1.0), number_of_price_sensitive = 20, rewire = 0.1, seed = 5800))  # the example's graph
        linked = Set{Int64}()
        for (i, j) in traderlinks(notebook)
            push!(linked, i, j)
        end
        lonely = setdiff(1:225, linked)                                              # traders with no links
        @test !isempty(lonely)
        nxy = traderpositions(notebook)
        radius = [sqrt(nxy[k, 1]^2 + nxy[k, 2]^2) for k in 1:225]
        @test all(abs(radius[k] - 1.0) < 1e-9 for k in lonely)                       # a trader with no links sits on the outer ring
        @test all(radius[k] <= 0.85 + 1e-9 for k in linked)                          # the linked traders fill the middle
        @test maximum(radius[k] for k in linked) > 0.85 - 1e-9                       # and reach the edge of the middle
        inside = count(radius[k] <= 0.85 / 2 for k in linked) / length(linked)      # the share of linked traders inside half the radius
        @test abs(inside - 0.25) < 0.02                                              # the dots fill the middle evenly: a quarter of the area holds a quarter of the traders
        linked_list = sort(collect(linked))
        distance(i, j) = sqrt((nxy[i, 1] - nxy[j, 1])^2 + (nxy[i, 2] - nxy[j, 2])^2)
        link_mean = sum(distance(i, j) for (i, j) in traderlinks(notebook)) / length(traderlinks(notebook))
        pair_mean = sum(distance(linked_list[a], linked_list[b]) for a in eachindex(linked_list) for b in (a + 1):length(linked_list)) /
            (length(linked_list) * (length(linked_list) - 1) / 2)
        @test link_mean < 0.75 * pair_mean                                           # the springs pull linked traders together: a link is shorter than a random pair
        same = VLDataScienceMachineLearningPackage._springlayout(notebook, SameStartRNG())   # every trader starts at the same point
        @test all(isfinite, same) && all(-1.0 .<= same .<= 1.0)                     # no division by zero
        handmade = MySocialGraphModel()                                              # a grid built by hand, not by build(...)
        handmade.kind = GridSocialGraph()
        handmade.followed = [Int64[] for _ in 1:10]
        handmade.attention = [Float64[] for _ in 1:10]
        handmade.pricesensitive = Int64[]
        @test_throws ArgumentError traderpositions(handmade)                         # 10 traders do not fill a square
        handmade.followed = [Int64[]]
        handmade.attention = [Float64[]]
        @test_throws ArgumentError traderpositions(handmade)                         # one trader is not a lattice
    end
end

@meeting "L16a" begin
    @testset "dealer, queues, and one step" begin
        N = 20; limit = 3; patience = 4; P0 = 100.0; depth = 5.0
        d = build(MyDealerModel, (price = P0, depth = depth, number_of_traders = N, limit = limit))
        @test d.shares == depth * N && dealerprice(d) == P0
        g = build(MySocialGraphModel, (kind = RandomSocialGraph(), number_of_traders = N, mean_followed = 3,
            attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 3))
        policy = samepolicy(6426, 5)
        m = build(MySocialMarketModel, (graph = g, policy = policy, dealer = d, news = 0.0, patience = patience,
            activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0), cash = 1000.0, holdings = 10, refresh = 0.0, seed = 1))
        @test all(m.colors .== 0) && all(m.lastorders .== 0)
        @test m.attentiontotal ≈ [sum(w) for w in g.attention]
        K = d.cash * d.shares
        Q = d.shares
        # every trader panics at step 1: N sells, and the dealer fills `limit` of them
        r = step!(m, 1; panic = collect(1:N))
        @test r.sells == N && r.buys == 0 && r.matched == 0 && r.dealer == -limit
        @test r.sellqueue == N - limit && r.buyqueue == 0
        @test all(o.side == -1 for o in m.sellqueue.items)  # a Sell order has the side -1
        @test r.price ≈ P0 * (Q / (Q + limit))^2          # P_t = P_{t-1} (Q/(Q - x))^2 with x = -limit
        @test m.dealer.cash * m.dealer.shares ≈ K         # W·Q is fixed
        @test all(m.lastorders .== -1)
        # the panic traders return to color 0, so no new orders arrive while the dealer fills
        for t in 2:patience
            step!(m, t)
        end
        @test length(m.sellqueue) == N - patience * limit # step-1 orders still wait at step `patience`
        r_cancel = step!(m, 1 + patience)
        @test r_cancel.canceled == N - patience * limit && r_cancel.sellqueue == 0
        # a Buy and a Sell at the fronts of the queues fill against each other
        push!(m.buyqueue, MyOrderModel(1, 1, 6)); push!(m.sellqueue, MyOrderModel(2, -1, 6))
        r_match = step!(m, 6)
        @test r_match.matched == 1 && r_match.dealer == 0 && r_match.buyqueue == 0 && r_match.sellqueue == 0
        # the dealer never sells its last share
        small = build(MyDealerModel, (price = P0, depth = 2.0 / N, number_of_traders = N, limit = 10))
        m2 = build(MySocialMarketModel, (graph = g, policy = policy, dealer = small, news = 0.0, patience = patience,
            activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0), cash = 1000.0, holdings = 10, refresh = 0.0, seed = 2))
        for k in 1:5
            push!(m2.buyqueue, MyOrderModel(k, 1, 1))
        end
        r2 = step!(m2, 1)
        @test r2.dealer == 1 && m2.dealer.shares >= 1.0
    end
end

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
        @test names(out.record) == ["step", "price", "buys", "sells", "matched", "dealer", "canceled", "rejected", "buyqueue", "sellqueue"]
        @test all(out.firstsell[i] == first(panicsteps) for i in group)            # counted from the start of the panic
        @test all((out.firstsell[i] == 0) || (out.firstsell[i] >= first(panicsteps)) for i in eachindex(out.firstsell))
        N = length(counts)
        K = div(market.policies[1].colors - 1, 2)
        @test size(out.colors) == (number_of_steps, N) && size(out.cash) == (number_of_steps, N) && size(out.holdings) == (number_of_steps, N)
        @test out.colors[end, :] == market.colors && out.cash[end, :] == market.cash && out.holdings[end, :] == market.holdings
        @test all(-K .<= out.colors .<= K)                                        # every color is on the ladder
        @test all(out.colors[panicsteps, group] .== -K)                           # the panic group sits at the Sell end
        @test all(out.holdings .>= 0) && all(out.cash .>= 0.0)                    # a trader never owes a share or cash
        twin = testmarket(5800)                                                   # the same market, stepped by hand
        for t in 1:number_of_steps
            step!(twin, t; panic = (t in panicsteps) ? group : Int64[])
            @test out.colors[t, :] == twin.colors && out.cash[t, :] == twin.cash && out.holdings[t, :] == twin.holdings
        end
        quiet = simulate(testmarket(5800), first(panicsteps) - 1)
        @test any(quiet.firstsell .> 0)                     # traders sell before the panic, and those sells are not counted above
        @test all(p > 0 for p in out.record.price)
        @test simulate(testmarket(9), number_of_steps).record == simulate(testmarket(9), number_of_steps).record
        @test_throws ArgumentError simulate(testmarket(9), 10; outsideprices = fill(100.0, 9))
        flat = simulate(testmarket(9), 10; outsideprices = fill(100.0, 10))
        @test nrow(flat.record) == 10
    end
end

@meeting "L16a" begin
    @testset "trader budgets" begin
        N = 20; P0 = 100.0; cash = 1000.0; holdings = 10
        g = build(MySocialGraphModel, (kind = RandomSocialGraph(), number_of_traders = N, mean_followed = 3,
            attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 3))
        policy = samepolicy(6426, 5)
        newmarket(limit) = build(MySocialMarketModel, (graph = g, policy = policy,
            dealer = build(MyDealerModel, (price = P0, depth = 5.0, number_of_traders = N, limit = limit)),
            news = 0.0, patience = 4, activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0),
            cash = cash, holdings = holdings, refresh = 0.0, seed = 1))
        m = newmarket(3)
        @test m.cash == fill(cash, N) && m.holdings == fill(holdings, N)
        totalcash = sum(m.cash) + m.dealer.cash
        totalshares = sum(m.holdings) + m.dealer.shares
        # a seller receives cash and gives up a share; cash and shares are conserved
        r = step!(m, 1; panic = collect(1:N))
        @test r.dealer == -3
        @test sum(m.cash) + m.dealer.cash ≈ totalcash
        @test sum(m.holdings) + m.dealer.shares ≈ totalshares
        @test count(m.holdings .== holdings - 1) == 3 && all(m.cash[m.holdings .== holdings - 1] .> cash)
        # a trader with no shares places no Sell order, but its neighbors still read its intention to sell
        m = newmarket(3)
        m.holdings[1] = 0
        r = step!(m, 1; panic = [1, 2])
        @test r.sells == 1 && r.rejected == 1 && m.lastorders[1] == -1
        # a trader without the cash for the price places no Buy order, but its neighbors still read its intention
        allbuy = samepolicy(3^9 - 1, 5)                                         # Rule 19682 signals Buy in every bin
        m = build(MySocialMarketModel, (graph = g, policy = allbuy,
            dealer = build(MyDealerModel, (price = P0, depth = 5.0, number_of_traders = N, limit = 3)),
            news = 0.0, patience = 4, activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0),
            cash = cash, holdings = holdings, refresh = 0.0, seed = 1))
        m.cash[1] = P0 / 2
        m.colors .= 1                                                           # one step below the Buy end 2: everyone intends to buy
        r = step!(m, 1)
        @test r.buys == N - 1 && r.rejected == 1 && m.lastorders[1] == 1
        @test all(o.side == 1 for o in m.buyqueue.items)                        # a Buy order has the side 1
        # a waiting Buy order whose trader has spent its cash is dropped when its turn comes
        m = newmarket(3)
        push!(m.buyqueue, MyOrderModel(1, 1, 1)); m.cash[1] = 0.0
        push!(m.buyqueue, MyOrderModel(2, 1, 1))
        r = step!(m, 1)
        @test r.dealer == 1 && r.rejected == 1 && m.holdings[2] == holdings + 1 && m.holdings[1] == holdings
        # a matched pair trades at the dealer's price
        m = newmarket(3)
        price = dealerprice(m.dealer)
        push!(m.buyqueue, MyOrderModel(3, 1, 1)); push!(m.sellqueue, MyOrderModel(4, -1, 1))
        r = step!(m, 1)
        @test r.matched == 1 && m.cash[3] ≈ cash - price && m.cash[4] ≈ cash + price
        @test m.holdings[3] == holdings + 1 && m.holdings[4] == holdings - 1
    end
end

@meeting "L16a" begin
    @testset "policies, open markets, and continued runs" begin
        N = 20; cash = 1000.0; holdings = 10
        g = build(MySocialGraphModel, (kind = RandomSocialGraph(), number_of_traders = N, mean_followed = 3,
            attention = (1.0, 1.0), number_of_price_sensitive = 2, rewire = 0.0, seed = 3))
        ladder = samepolicy(6426, 5)
        allsell = samepolicy(0, 5)                                              # Rule 0 signals Sell in every bin
        settings = (graph = g, policy = ladder, news = 0.0, patience = 4, activity = 0.0, windows = (20.0, 20.0),
            bands = (2.0, 2.0), cash = cash, holdings = holdings, seed = 1)
        newdealer() = build(MyDealerModel, (price = 100.0, depth = 5.0, number_of_traders = N, limit = 3))
        # every trader starts with the policy of the settings; assignpolicy! gives some traders another policy
        m = build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 0.0)))
        @test all(π === ladder for π in m.policies) && m.steps == 0
        assignpolicy!(m, [5, 6], allsell)
        @test m.policies[5] === allsell && m.policies[6] === allsell && m.policies[7] === ladder
        m.colors[[5, 6]] .= -1                                                  # one step above the Sell end -2
        step!(m, 1)
        @test m.lastorders[5] == -1 && m.lastorders[6] == -1 && count(m.lastorders .== -1) == 2
        @test m.steps == 1
        three = samepolicy(6426, 3)
        @test_throws ArgumentError assignpolicy!(m, [7], three)                 # every policy needs the same colors
        @test_throws ArgumentError assignpolicy!(m, [7, N + 1], allsell)        # a trader outside the market
        @test m.policies[7] === ladder                                          # and the market is unchanged
        # a run continues from the last step of the market
        m = build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 0.0)))
        first_run = simulate(m, 10)
        second_run = simulate(m, 10; panicgroup = [5], panicsteps = 12:13)
        @test first_run.record.step == collect(1:10) && second_run.record.step == collect(11:20) && m.steps == 20
        @test second_run.firstsell[5] == 12
        @test size(second_run.intentions) == (10, N) && second_run.intentions[end, :] == m.lastorders
        @test second_run.intentions[2, 5] == -1                                 # step 12 is row 2
        @test second_run.colors[end, :] == m.colors && second_run.cash[end, :] == m.cash && second_run.holdings[end, :] == m.holdings
        # a closed market conserves cash and shares; an open market replaces traders with new players
        m = build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 0.0)))
        totalcash = sum(m.cash) + m.dealer.cash
        simulate(m, 50; panicgroup = collect(3:N), panicsteps = 1:5)
        @test sum(m.cash) + m.dealer.cash ≈ totalcash
        m = build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 1.0, patience = 1)))
        step!(m, 1; panic = collect(1:N))                                       # three sellers fill; patience 1 cancels the rest at step 2
        @test count(m.holdings .== holdings - 1) == 3
        step!(m, 2)                                                             # every social seat gets a new player
        social = setdiff(1:N, g.pricesensitive)
        @test all(m.holdings[social] .== holdings) && all(m.cash[social] .== cash)
        @test all(m.lastorders[social] .== 0)                                   # the new players keep the seat's policy and color
        @test_throws ArgumentError build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 1.5)))
        # a new player does not inherit the waiting orders of the seat it takes
        m = build(MySocialMarketModel, merge(settings, (dealer = newdealer(), refresh = 1.0)))   # patience 4
        step!(m, 1; panic = collect(1:N))                                       # three sellers fill; the other orders wait
        step!(m, 2)                                                             # every social seat gets a new player
        @test all(m.holdings[social] .== holdings) && all(m.cash[social] .== cash)
        @test all(o.trader in g.pricesensitive for o in m.sellqueue.items)      # only the price-sensitive orders still wait
    end
end

@meeting "L16a" begin
    @testset "a trader does not trade with itself" begin
        N = 9; cash = 1000.0; holdings = 10
        g = build(MySocialGraphModel, (kind = GridSocialGraph(), number_of_traders = N, mean_followed = 4,
            attention = (1.0, 1.0), number_of_price_sensitive = 0, rewire = 0.0, seed = 1))
        ladder = samepolicy(6426, 5)
        m = build(MySocialMarketModel, (graph = g, policy = ladder,
            dealer = build(MyDealerModel, (price = 100.0, depth = 5.0, number_of_traders = N, limit = 3)),
            news = 0.0, patience = 4, activity = 0.0, windows = (20.0, 20.0), bands = (2.0, 2.0),
            cash = cash, holdings = holdings, refresh = 0.0, seed = 1))
        push!(m.buyqueue, MyOrderModel(3, 1, 1))                                # trader 3 intended to buy at step 1
        push!(m.sellqueue, MyOrderModel(3, -1, 2))                              # and intends to sell at step 2
        r = step!(m, 2)
        @test r.matched == 0                                                    # no trade of trader 3 with itself
        @test r.dealer == -1 && m.holdings[3] == holdings - 1                   # the newer order, the Sell, fills at the dealer
        @test isempty(m.buyqueue.items)                                         # the older order, the Buy, is canceled
    end
end

@meeting "L16a" begin
    @testset "lecture notebook shape" begin
        nb = JSON.parsefile(LECTURE)
        @test count(c -> c["cell_type"] == "code", nb["cells"]) == 0             # a lecture has no code
        headings = String[]
        for c in nb["cells"]
            if c["cell_type"] == "markdown"
                append!(headings, [m.match for m in eachmatch(r"(?m)^## .+$", join(c["source"]))])
            end
        end
        @test headings == ["## Examples", "## The End of the Beginning", "## A Market on a Social Graph",
                           "## Next Steps", "## Summary"]
        @test !isdir(joinpath(WEEK_ROOT, "src"))                                  # lecture code lives in the course package
        @test !isfile(joinpath(WEEK_ROOT, "L16a", "CHEME-5800-L16a-Lecture-CourseSynthesis-Fall-2026.ipynb"))
        for c in nb["cells"]                                                      # every figure the lecture shows exists
            for m in eachmatch(r"src=\"(figs/[^\"]+)\"", join(c["source"]))
                @test isfile(joinpath(WEEK_ROOT, "L16a", m.captures[1]))
            end
        end
    end
end

@meeting "L16a" begin
    @testset "Example 1 runs" begin
        for c in JSON.parsefile(EXAMPLE1)["cells"]                                # every figure the example shows exists
            for m in eachmatch(r"src=\"(figs/[^\"]+)\"", join(c["source"]))
                @test isfile(joinpath(dirname(EXAMPLE1), m.captures[1]))
            end
        end
        for id in ("budget-plot", "colors-plot")                                 # the time slices draw the graph, not tiles
            source = join(only(c for c in JSON.parsefile(EXAMPLE1)["cells"] if c["id"] == id)["source"])
            @test occursin("traderpositions", source) && occursin("traderlinks", source)
            @test !occursin("heatmap", source)
        end
        for kind in (RandomSocialGraph(), SmallWorldSocialGraph())               # the two kinds no other run renders
            run_example(EXAMPLE1; settings = (number_of_steps = 2000, graph_kind = kind), render = true)
        end
        ws = run_example(EXAMPLE1; render = true)
        policy = nbvar(ws, :policy)
        n = nbvar(ws, :number_of_colors)
        K = div(n - 1, 2)
        rules = nbvar(ws, :policy_rules)
        @test policy.rules == rules                                               # the policy holds the rules of the settings
        for s in (-K + 1):(K - 1), b in -4:4                                      # each middle row repeats the digits of its base rule
            @test policy.table[s + K + 1, b + 5] == s + digits(rules[s], base = 3, pad = 9)[b + 5] - 1
        end
        @test all(policy.table[[1, n], :] .== 0)                                  # both ends return to color 0
        @test nbvar(ws, :rule_number) == rules[0]                                 # the rule-number cell starts from the signals of the default rule
        cell = only(c for c in JSON.parsefile(EXAMPLE1)["cells"] if c["id"] == "rule-number")
        pattern = r"signals = \[[^\]]*\];"
        @test occursin(pattern, join(cell["source"]))
        for signals in (fill(1, 9), [fill(-1, 8); 1], [1; fill(-1, 8)], [0, 1, -1, 1, 0, -1, 1, 0, 1])   # every bin, the first and the last alone
            source = replace(join(cell["source"]), pattern => "signals = $(repr(signals));")
            R = Base.include_string(Module(), source)
            @test digits(R, base = 3, pad = 9) .- 1 == signals                    # the digits of R give back the signals, bin -4 first
        end
        panicsteps = nbvar(ws, :panic_start):(nbvar(ws, :panic_start) + nbvar(ws, :panic_length) - 1)
        runs = nbvar(ws, :panic_runs)
        @test Set(typeof.(collect(keys(runs)))) ==
            Set([GridSocialGraph, RandomSocialGraph, PreferentialSocialGraph, SmallWorldSocialGraph])
        for (kind, run) in runs                                                   # the panic and the quiet run share their history
            before = nbvar(ws, :panic_start) - 1
            @test run.panic.record.price[1:before] == run.quiet.record.price[1:before]
            @test run.panic.colors[1:before, :] == run.quiet.colors[1:before, :]   # every hidden color matches too
            @test nrow(run.panic.record) == nrow(run.quiet.record)
            @test length(run.group) == nbvar(ws, :panic_size)                     # the panic group is not empty
            @test all(run.panic.intentions[panicsteps, run.group] .== -1)        # the group intends to sell in every panic step
            @test nrow(run.panic.record) == size(run.panic.intentions, 1)
        end
        closed = nbvar(ws, :closed_run)                                           # a closed market conserves cash
        market = nbvar(ws, :closed_market)
        @test sum(market.cash) + market.dealer.cash ≈
            nbvar(ws, :cash) * length(market.cash) + nbvar(ws, :starting_price) * nbvar(ws, :depth) * length(market.cash)
        @test nrow(closed.record) == nbvar(ws, :number_of_steps)
        @test size(closed.cash) == (nbvar(ws, :number_of_steps), length(market.cash))   # the budgets the Task 2 pictures read
        @test size(closed.holdings) == size(closed.cash) && size(nbvar(ws, :open_run).cash) == size(closed.cash)
        T = nbvar(ws, :number_of_steps)                                           # the Task 2 reading of the last pictures
        opened = nbvar(ws, :open_run)
        traders = 1:length(market.cash)
        closed_sell_only = count(closed.cash[T, i] < closed.record.price[T] && closed.holdings[T, i] >= 1 for i in traders)
        closed_both = count(closed.cash[T, i] >= closed.record.price[T] && closed.holdings[T, i] >= 1 for i in traders)
        open_both = count(opened.cash[T, i] >= opened.record.price[T] && opened.holdings[T, i] >= 1 for i in traders)
        @test closed_sell_only > length(traders) / 2                              # by the last step, most closed traders can only sell
        @test open_both > closed_both                                             # and more open traders can buy or sell
        reading = join(only(c for c in JSON.parsefile(EXAMPLE1)["cells"] if c["id"] == "task-3")["source"])
        @test occursin("By the last step, most traders of the closed market can only sell.", reading)   # the text names the step the claim holds at
        for (kind, run) in runs                                                   # the hidden colors the Task 3 pictures read
            @test size(run.panic.colors) == size(run.panic.intentions)
        end
        before = nbvar(ws, :panic_start) - 1                                      # the last quiet step
        @test nbvar(ws, :contrarian_fraction) == 0                                # the default: no contrarians
        @test runs[nbvar(ws, :graph_kind)].quiet.record.price[1:before] == closed.record.price[1:before]   # the quiet steps repeat Task 2
        @test runs[nbvar(ws, :graph_kind)].quiet.colors[1:before, :] == closed.colors[1:before, :]
        quarter = div(before, 4)                                                  # the first quarter of the quiet steps
        half = div(before, 2)                                                     # the second half of the quiet steps
        flat = 0.05                                                               # a flat price stays within 5% of its last quiet value
        jump = 2                                                                  # an early jump at least doubles the starting price
        N = nbvar(ws, :number_of_traders)
        preferential = runs[PreferentialSocialGraph()].quiet
        for kind in (GridSocialGraph(), RandomSocialGraph(), SmallWorldSocialGraph())   # the reading of the Task 3 price figure
            q = runs[kind].quiet
            price = q.record.price
            @test maximum(price[1:quarter]) > jump * price[1]                     # the price jumps early
            @test (maximum(price[half:before]) - minimum(price[half:before])) / price[before] < flat   # flat well before the panic
            sellonly = count(i -> (q.cash[before, i] < price[before]) && (q.holdings[before, i] >= 1), 1:N)
            @test sellonly > N / 2                                                # most traders can back only a Sell order
            @test preferential.record.price[quarter] < price[quarter]             # the preferential price climbs later
        end
        price = preferential.record.price
        @test maximum(price[1:quarter]) < jump * price[1]                         # no early jump on the preferential graph
        @test price[before] > (1 + flat) * price[half]                            # it climbs in the second half
        both = count(i -> (preferential.cash[before, i] >= price[before]) && (preferential.holdings[before, i] >= 1), 1:N)
        @test both > N / 2                                                        # most traders can still back both orders
    end
end

@meeting "L16a" begin
    @testset "Example 1 Things to Try run" begin
        seven = (number_of_colors = 7, policy_rules = Dict(s => 6426 for s in -2:2), contrarian_rules = Dict(s => 377 for s in -2:2))
        tries = [(contrarian_fraction = 0.25,), (policy_rules = Dict(-1 => 19305, 0 => 19305, 1 => 19305),),
                 (policy_rules = Dict(-1 => 6426, 0 => 6426, 1 => 377),), (graph_kind = GridSocialGraph(),),
                 (panic_length = 10,), seven, merge(seven, (contrarian_fraction = 0.25,))]   # the edits the notebook suggests
        for try_settings in tries
            ws = run_example(EXAMPLE1; settings = merge((number_of_steps = 2000,), try_settings), render = true)
            @test length(nbvar(ws, :panic_runs)) == 4                             # every kind of graph ran
            for (name, value) in pairs(try_settings)                              # the edit took effect
                @test nbvar(ws, name) == value
            end
            @test nbvar(ws, :policy).rules == nbvar(ws, :policy_rules)           # the policy uses the edited rules
            @test nbvar(ws, :policy).colors == nbvar(ws, :number_of_colors)
            if nbvar(ws, :contrarian_fraction) == 0                               # without contrarians, the quiet steps repeat Task 2
                quiet_steps = min(nbvar(ws, :panic_start) - 1, nbvar(ws, :number_of_steps))
                @test nbvar(ws, :panic_runs)[nbvar(ws, :graph_kind)].quiet.record.price[1:quiet_steps] ==
                    nbvar(ws, :closed_run).record.price[1:quiet_steps]
                @test nbvar(ws, :panic_runs)[nbvar(ws, :graph_kind)].quiet.colors[1:quiet_steps, :] ==
                    nbvar(ws, :closed_run).colors[1:quiet_steps, :]
            end
        end
        ws = run_example(EXAMPLE1; settings = merge((number_of_steps = 2000,), seven))
        @test size(nbvar(ws, :policy).table) == (7, 9)                            # five middle colors, each with its base rule
        @test nbvar(ws, :policy).rules == seven.policy_rules
    end
end

@meeting "L16a" begin
    @testset "learning whom to follow" begin
        η = 0.5                                                   # the learning rate
        market = testmarket(5800)
        i = first(setdiff(1:length(market.graph.followed), market.graph.pricesensitive))   # a social trader
        buyer = market.graph.pricesensitive[1]
        seller = market.graph.pricesensitive[2]
        market.graph.followed[i] = [buyer, seller]
        market.graph.attention[i] = [0.5, 0.5]
        market.attentiontotal[i] = 1.0
        market.lastorders[buyer] = 1
        market.lastorders[seller] = -1
        learnattention!(market, -1; η = η)                        # the price fell, so the seller was right
        w = 0.5 * (1 - η)
        @test market.graph.attention[i] ≈ [w, 0.5] ./ (w + 0.5)
        market.graph.attention[i] = [0.9, 0.9]                    # rescaling would push the seller's weight above 1
        market.attentiontotal[i] = 1.8
        learnattention!(market, -1; η = η)
        @test market.graph.attention[i][2] == 1.0
        @test all(0.0 <= x <= 1.0 for ws in market.graph.attention for x in ws)
        before = deepcopy(market.graph.attention)
        learnattention!(market, 0; η = η)
        @test market.graph.attention == before
        market.graph.attention[i] = [0.5, 0.5]                    # a rise: the buyer was right, the seller loses weight
        market.attentiontotal[i] = 1.0
        learnattention!(market, 1; η = η)
        @test market.graph.attention[i] ≈ [0.5, w] ./ (w + 0.5)
        holder = market.graph.pricesensitive[3]
        market.graph.followed[i] = [holder, buyer]                # a Hold before a move is wrong too
        market.graph.attention[i] = [0.5, 0.5]
        market.attentiontotal[i] = 1.0
        market.lastorders[holder] = 0
        market.lastorders[buyer] = 1
        learnattention!(market, 1; η = η)                         # a rise: only the buyer signaled it
        @test market.graph.attention[i] ≈ [w, 0.5] ./ (w + 0.5)
        market.graph.attention[i] = [0.5, 0.5]
        market.lastorders[buyer] = 0                              # both held: both were wrong, and the shares stay
        learnattention!(market, -1; η = η)
        @test market.graph.attention[i] ≈ [0.5, 0.5]
        market.graph.followed[i] = [buyer, seller]
        market.lastorders[buyer] = 1
        for p in market.graph.pricesensitive                      # price-sensitive traders follow no one
            @test isempty(market.graph.attention[p])
        end
        market.graph.attention[i] = [0.0, 0.0]                    # a trader who never looks keeps its zero weights
        market.attentiontotal[i] = 0.0
        learnattention!(market, -1; η = η)
        @test market.graph.attention[i] == [0.0, 0.0]
        @test_throws ArgumentError learnattention!(market, 1; η = NaN)    # the learning rate must be a number in (0, 1)
    end
end
