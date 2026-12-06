# Instructor-only checks of the L16a social-graph market under the n-color policy (plan Task 5).
# Run from the repository root:
#   julia --startup-file=no --project=. instructor/validation/week-16/market_checks.jl
# Settings can be changed with environment variables, e.g. CHECK_DEPTH=3 CHECK_LIMIT=5.
include(joinpath(@__DIR__, "..", "..", "..", "weeks", "week-16", "L16a", "Include.jl"))
using Statistics
using Printf

envf(name, default) = parse(Float64, get(ENV, name, string(default)))
envi(name, default) = parse(Int64, get(ENV, name, string(default)))

const S = (
    depth = envf("CHECK_DEPTH", 5.0),
    limit = envi("CHECK_LIMIT", 10),
    patience = envi("CHECK_PATIENCE", 5),
    activity = envf("CHECK_ACTIVITY", 0.1),
    news = envf("CHECK_NEWS", 0.01),
    attention = (envf("CHECK_ATT_LO", 0.5), envf("CHECK_ATT_HI", 1.0)),
    mean_followed = envi("CHECK_FOLLOW", 4),
    windows = (10.0, 40.0),
    bands = (1.0, 2.0),
    colors = envi("CHECK_COLORS", 5),
    rewire = envf("CHECK_REWIRE", 0.1),
    group = envi("CHECK_GROUP", 10),
    T = envi("CHECK_T", 5000),
    panic_start = 1001,
    panic_length = envi("CHECK_PANIC", 50),
    window = 100,          # steps after the panic start in which sells are counted
)
const PRICE_SENSITIVE = 20
const BASE = envi("CHECK_BASE", 6426)
const LEAK = envi("CHECK_LEAK", 0)   # 1: Hold moves a middle color one step toward color 0

function policyfor(colors)
    K = div(colors - 1, 2)                      # colors -K (Sell end) to K (Buy end)
    rules = Dict{Int64, Int64}()
    for s in (-K + 1):(K - 1)
        rules[s] = BASE
    end
    policy = build(MyTraderPolicyModel, (colors = colors, rules = rules))
    table = policy.table                        # row s + K + 1, column b + 5
    if LEAK == 1
        signal = digits(BASE, base = 3, pad = 9) .- 1
        for s in (-K + 1):(K - 1), b in -4:4
            if signal[b + 5] == 0               # a Hold moves one step toward color 0
                table[s + K + 1, b + 5] = s - sign(s)
            end
        end
    end
    return policy
end

function makemarket(kind, seed)
    N = kind isa GridSocialGraph ? 225 : 220
    graph = build(MySocialGraphModel, (kind = kind, number_of_traders = N, mean_followed = S.mean_followed,
        attention = S.attention, number_of_price_sensitive = PRICE_SENSITIVE, rewire = S.rewire, seed = seed))
    policy = policyfor(S.colors)
    dealer = build(MyDealerModel, (price = 100.0, depth = S.depth, number_of_traders = N, limit = S.limit))
    return build(MySocialMarketModel, (graph = graph, policy = policy, dealer = dealer, news = S.news,
        patience = S.patience, activity = S.activity, windows = S.windows, bands = S.bands,
        cash = envf("CHECK_CASH", 1000.0), holdings = envi("CHECK_HOLD", 10), refresh = envf("CHECK_REFRESH", 0.0), seed = seed))
end

function run!(market, T; group = Int64[], panic = 1:0)
    N = length(market.graph.followed)
    price = zeros(T); sellq = zeros(Int, T); buyq = zeros(Int, T); rej = zeros(Int, T); placed = zeros(Int, T)
    orders = zeros(Int8, T, N)
    for t in 1:T
        r = step!(market, t; panic = (t in panic) ? group : Int64[])
        price[t] = r.price; sellq[t] = r.sellqueue; buyq[t] = r.buyqueue; rej[t] = r.rejected; placed[t] = r.buys + r.sells
        orders[t, :] = market.lastorders
    end
    return (price = price, sellq = sellq, buyq = buyq, orders = orders, rej = rej, placed = placed, market = market)
end

acf(x, k) = cor(x[1:end-k], x[1+k:end])

function checks(kind, seed)
    quietmarket = makemarket(kind, seed)
    social = setdiff(1:length(quietmarket.graph.followed), quietmarket.graph.pricesensitive)
    counts = followercounts(quietmarket.graph)
    group = social[sortperm(counts[social]; rev = true)[1:S.group]]
    panic = S.panic_start:(S.panic_start + S.panic_length - 1)
    quiet = run!(quietmarket, S.T)
    loud = run!(makemarket(kind, seed), S.T; group = group, panic = panic)

    r = diff(log.(quiet.price))
    m = mean(r); v = var(r)
    kurt = v > 0 ? mean((r .- m) .^ 4) / v^2 - 3 : NaN
    acf1 = v > 0 ? acf(r, 1) : NaN
    absacf = v > 0 ? mean(acf(abs.(r), k) for k in 1:10) : NaN
    flat = mean(r .== 0)
    q = quiet.sellq .+ quiet.buyq

    w = S.panic_start:(S.panic_start + S.window - 1)
    before = loud.price[S.panic_start - 1]
    drop_loud = minimum(loud.price[S.panic_start:end]) / before - 1
    drop_quiet = minimum(quiet.price[S.panic_start:end]) / quiet.price[S.panic_start - 1] - 1
    others = setdiff(social, group)
    soldshare(run) = mean(any(run.orders[w, i] .== -1) for i in others)
    sold_loud = soldshare(loud); sold_quiet = soldshare(quiet)
    maxsq = maximum(loud.sellq[w])
    recover = loud.price[end] / before - 1

    # search levels from the group
    s = searchgraph(quietmarket.graph)
    level = fill(Inf, length(counts))
    for g in group
        (d, _) = findshortestpath(s, s.nodes[g]; algorithm = DijkstraAlgorithm())
        for (k, dist) in d
            level[k] = min(level[k], dist)
        end
    end
    firstsell = zeros(Int, length(counts))
    for i in others
        idx = findfirst(==(-1), loud.orders[S.panic_start:end, i])
        firstsell[i] = idx === nothing ? 0 : idx
    end
    bylevel = Dict{Int, Tuple{Int, Float64, Float64}}()   # level => (count, median first sell, share sold in window)
    for L in 1:4
        members = [i for i in others if level[i] == L]
        isempty(members) && continue
        fs = [firstsell[i] for i in members if 0 < firstsell[i] <= S.window]
        bylevel[L] = (length(members), isempty(fs) ? NaN : median(fs), length(fs) / length(members))
    end
    return (kurt = kurt, acf1 = acf1, absacf = absacf, flat = flat, qmean = mean(q), qmax = maximum(q),
        drop_loud = drop_loud, drop_quiet = drop_quiet, sold_loud = sold_loud, sold_quiet = sold_quiet,
        maxsq = maxsq, recover = recover, bylevel = bylevel, quietprice = quiet.price,
        rejshare = sum(quiet.rej) / max(1, sum(quiet.rej) + sum(quiet.placed)),
        broke = mean(quiet.market.cash .< quiet.price[end]), noshares = mean(quiet.market.holdings .== 0),
        dealershares = quiet.market.dealer.shares, finalprice = quiet.price[end],
        intentbuy = mean(quiet.orders[end-999:end, :] .== 1), intentsell = mean(quiet.orders[end-999:end, :] .== -1),
        lastflat = mean(r[end-999:end] .== 0), p1000 = quiet.price[1000], p2500 = quiet.price[2500],
        lastvol = std(r[end-999:end]), firstvol = std(r[1:1000]))
end

println("settings: ", S, "  base ", BASE, " leak ", LEAK)
kinds = (GridSocialGraph(), RandomSocialGraph(), PreferentialSocialGraph(), SmallWorldSocialGraph())
for kind in kinds
    results = [checks(kind, seed) for seed in 1:5]
    avg(f) = mean(getfield(x, f) for x in results)
    @printf("\n%-24s kurt %5.2f  acf1 %5.2f  |r|acf %5.2f  flat %4.2f  queue mean %5.1f max %4d  price range %.1f–%.1f\n",
        string(typeof(kind)), avg(:kurt), avg(:acf1), avg(:absacf), avg(:flat), avg(:qmean),
        maximum(x.qmax for x in results), minimum(minimum(x.quietprice) for x in results), maximum(maximum(x.quietprice) for x in results))
    @printf("%-24s budgets: rejected share %4.2f  broke %4.2f  no shares %4.2f  dealer shares %6.0f  final price %7.1f  intents buy %4.2f sell %4.2f\n",
        "", avg(:rejshare), avg(:broke), avg(:noshares), avg(:dealershares), avg(:finalprice), avg(:intentbuy), avg(:intentsell))
    @printf("%-24s path: price at 1000 %6.1f  2500 %6.1f  5000 %6.1f   unchanged steps, last 1000: %4.2f   std of growth, first/last 1000: %.4f / %.4f\n",
        "", avg(:p1000), avg(:p2500), avg(:finalprice), avg(:lastflat), avg(:firstvol), avg(:lastvol))
    @printf("%-24s panic drop %6.1f%% (quiet %6.1f%%)  sold in window %5.2f (quiet %5.2f)  max sell queue %4.0f  end vs before %6.1f%%\n",
        "", 100avg(:drop_loud), 100avg(:drop_quiet), avg(:sold_loud), avg(:sold_quiet), avg(:maxsq), 100avg(:recover))
    for L in 1:4
        rows = [x.bylevel[L] for x in results if haskey(x.bylevel, L)]
        isempty(rows) && continue
        @printf("%-24s level %d: traders %5.1f  median first sell %6.1f  share sold %5.2f\n", "", L,
            mean(r[1] for r in rows), (isempty([r[2] for r in rows if !isnan(r[2])]) ? NaN : mean([r[2] for r in rows if !isnan(r[2])])), mean(r[3] for r in rows))
    end
end
