using LinearAlgebra
using Test
using TOML
import JSON # read the notebook with its cell ids
import REPL # apply the notebook's soft-scope rules
import Random # seeded random states for the L15b step checks

const WEEK_ROOT = normpath(joinpath(@__DIR__, "..", "..", "..", "weeks", "week-15"))
include(joinpath(@__DIR__, "..", "release_scope.jl"))

# Plot rendering runs in CI without a window server.
get!(ENV, "GKSwstype", "100")

released("L15a") && include(joinpath(WEEK_ROOT, "L15a", "Include.jl"))
# a release of L15b alone loads the course environment through the L15b setup -
released("L15b") && !released("L15a") && include(joinpath(WEEK_ROOT, "L15b", "Include.jl"))
# a release without L15a or L15b loads it through the first later meeting -
released("L15c") && !released("L15a") && !released("L15b") && include(joinpath(WEEK_ROOT, "L15c", "Include.jl"))
released("L15d") && !released("L15a") && !released("L15b") && !released("L15c") && include(joinpath(WEEK_ROOT, "L15d", "Include.jl"))

# the test equation dx/dt = p ⋅ x, in the form f!(dx, x, p, t) -
function decay!(dx, x, p, t)
    dx[1] = p * x[1]
    return nothing
end

# a right-hand side that counts its own calls: dx/dt = λ ⋅ x -
mutable struct CountingDecay
    λ::Float64
    calls::Int64
end

function counting_decay!(dx, x, p, t)
    p.calls += 1
    dx[1] = p.λ * x[1]
    return nothing
end

@meeting "L15a" begin
    @testset "fixed-step reference methods" begin
        # the inputs of the run, named once -
        λ = -0.3
        t_start = 0.0
        t_final = 10.0
        Δt = 0.5
        Δt_fine = Δt / 2                                   # the halved step for the order test
        z = λ * Δt
        number_of_steps = round(Int, (t_final - t_start) / Δt)
        expected_orders = Dict(ExplicitEulerMethod() => 1, RungeKutta4Method() => 4) # theory, not data
        order_tolerance = 0.15

        # one step matches the Taylor polynomial of exp(z) of the method's order -
        @test advance(decay!, [1.0], λ, t_start, Δt; algorithm = ExplicitEulerMethod())[1] ≈ 1 + z
        @test advance(decay!, [1.0], λ, t_start, Δt; algorithm = RungeKutta4Method())[1] ≈ 1 + z + z^2/2 + z^3/6 + z^4/24

        # advance does not change its input -
        x = [1.0]
        advance(decay!, x, λ, t_start, Δt)
        @test x == [1.0]

        # the shape of a run -
        result = integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = Δt, algorithm = RungeKutta4Method())
        @test length(result.t) == number_of_steps + 1
        @test result.t[1] == t_start && result.t[end] == t_final
        @test size(result.x) == (number_of_steps + 1, 1)
        @test result.t[3] == t_start + 2 * Δt

        # evaluations equals the number of calls of f! that the right-hand side counted -
        for algorithm in (ExplicitEulerMethod(), RungeKutta4Method())
            counter = CountingDecay(λ, 0)
            counted = integrate(counting_decay!, [1.0], counter; t_start = t_start, t_final = t_final, Δt = Δt, algorithm = algorithm)
            @test counted.evaluations == counter.calls
            @test counter.calls > 0
        end

        # measured order from step halving: log2(e(Δt)/e(Δt/2)) is near the method's order -
        for (algorithm, order) in expected_orders
            e1 = abs(integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = Δt, algorithm = algorithm).x[end, 1] - exp(λ * (t_final - t_start)))
            e2 = abs(integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = Δt_fine, algorithm = algorithm).x[end, 1] - exp(λ * (t_final - t_start)))
            @test abs(log2(e1 / e2) - order) < order_tolerance
        end

        # Euler above its limit 2/|λ| grows; below it decays -
        t_long = 10 * t_final
        @test abs(integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_long, Δt = 2.5 / abs(λ)).x[end, 1]) > 1
        @test abs(integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_long, Δt = 1.5 / abs(λ)).x[end, 1]) < 1

        # bad arguments: a step that does not divide the interval, a zero step, and an empty interval -
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = 0.3)
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = 0.0)
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = Inf)
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_start, t_final = Inf, Δt = Δt)
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_start, t_final = t_final, Δt = t_final / eps())
        @test_throws ArgumentError integrate(decay!, [1.0], λ; t_start = t_final, t_final = t_final, Δt = Δt)

        # the names resolve to the course package in a notebook session (OrdinaryDiffEq and Plots are loaded) -
        for name in (:advance, :integrate, :ExplicitEulerMethod, :RungeKutta4Method)
            @test parentmodule(getfield(Main, name)) === VLDataScienceMachineLearningPackage
        end

        # RK4 on a gene circuit matches Tsit5 at tight tolerances, from the zero state -
        network = build(MyGeneNetworkModel, motif_path("negative-feedback-loop"))
        x₀ = zeros(2 * length(network.genes))
        t_gene = 6 * t_final
        Δt_gene = Δt / 50
        reference_reltol = 1e-10                           # the Tsit5 reference tolerances
        reference_abstol = 1e-12
        accuracy_tolerance = 1e-6                          # the relative error RK4 must reach
        mine = integrate(balances!, x₀, network; t_start = t_start, t_final = t_gene, Δt = Δt_gene, algorithm = RungeKutta4Method())
        problem = ODEProblem(balances!, x₀, (t_start, t_gene), network)
        reference = OrdinaryDiffEq.solve(problem, Tsit5(); reltol = reference_reltol, abstol = reference_abstol, saveat = [t_gene])
        @test norm(mine.x[end, :] - reference.u[end]) / norm(reference.u[end]) < accuracy_tolerance
        @test norm(reference.u[end]) > 0
    end
end

@meeting "L15a" begin
    @testset "memory config and generic balances!" begin

        # the memory circuit: three genes X, Y, Z and the inducer I, read back from the TOML -
        memory_path = motif_path("memory")
        memory_config = TOML.parsefile(memory_path)
        memory = build(MyGeneNetworkModel, memory_path)
        expected_names = [gene["name"] for gene in memory_config["genes"]]
        @test [gene.name for gene in memory.genes] == expected_names
        @test expected_names == ["X", "Y", "Z"]
        @test collect(keys(memory.inputs)) == collect(keys(memory_config["inputs"]))
        @test memory.inputs["I"].initial == memory_config["inputs"]["I"]["initial"]

        # the circuit, the interval, and the inducer pulse (two schedule times) -
        network = build(MyGeneNetworkModel, motif_path("negative-feedback-loop"))
        x₀ = zeros(2 * length(network.genes))
        t_span = (0.0, 3000.0)
        t_on = 600.0                                       # the inducer turns on
        t_off = 1800.0                                     # the inducer turns off
        I_baseline = network.inputs["I"].initial
        I_pulse = 5 * I_baseline
        solver_reltol = 1e-8                               # the solver tolerances for every solve
        solver_abstol = 1e-10
        solver_tolerance = 1e-5                            # agreement with finite differences

        # each method with ForwardDiff, against the same method with finite differences -
        methods = Dict("Rodas5P" => Rodas5P(), "FBDF" => FBDF())
        methods_fd = Dict("Rodas5P" => Rodas5P(autodiff = OrdinaryDiffEq.AutoFiniteDiff()), "FBDF" => FBDF(autodiff = OrdinaryDiffEq.AutoFiniteDiff()))
        for pulsed in (false, true)
            if pulsed == true
                set_input!(network, "I", [t_on, t_off], [I_pulse, I_baseline])
            end
            problem = ODEProblem(balances!, x₀, t_span, network)

            # the default solver picks its own method and differentiates with ForwardDiff; it has no autodiff option,
            # so the reference is Rodas5P with finite differences -
            default_dual = OrdinaryDiffEq.solve(problem; reltol = solver_reltol, abstol = solver_abstol)
            default_fd = OrdinaryDiffEq.solve(problem, Rodas5P(autodiff = OrdinaryDiffEq.AutoFiniteDiff()); reltol = solver_reltol, abstol = solver_abstol)
            @test string(default_dual.retcode) == "Success"
            @test norm(default_dual.u[end] - default_fd.u[end]) / norm(default_fd.u[end]) < solver_tolerance

            for (label, method) in methods
                method_fd = methods_fd[label]
                with_dual = OrdinaryDiffEq.solve(problem, method; reltol = solver_reltol, abstol = solver_abstol)
                with_fd = OrdinaryDiffEq.solve(problem, method_fd; reltol = solver_reltol, abstol = solver_abstol)
                @test string(with_dual.retcode) == "Success"
                @test norm(with_dual.u[end] - with_fd.u[end]) / norm(with_fd.u[end]) < solver_tolerance
            end
        end
    end
end

# -- Run the L15a example through the same cells a student runs ------------------------------- #

const L15A_EXAMPLE = joinpath(WEEK_ROOT, "L15a", "CHEME-5800-L15a-Example-ExplicitMethods-Fall-2026.ipynb")
const L15A_CONFIG = joinpath(dirname(L15A_EXAMPLE), "config")

"""Return the cells of the L15a example, read from the notebook file."""
example_cells() = JSON.parsefile(L15A_EXAMPLE)["cells"]

"""Return the source of the example cell with this id."""
cell_source(id::String) = join(only(filter(cell -> cell["id"] == id, example_cells()))["source"])

"""
Run L15a in a fresh module. Replace named settings before evaluation. Render plots on request
to catch failures hidden by lazy drawing.
"""
function run_example(; settings = (;), render = false)
    workspace = Module(:L15aExampleValidation)
    Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path)))
    for (i, cell) in enumerate(example_cells())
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
        result = Base.include_string(REPL.softscope, workspace, source, joinpath(dirname(L15A_EXAMPLE), "validation-cell-$(i).jl"))
        if render && endswith(id, "-plot")
            svg = Base.invokelatest(repr, MIME("image/svg+xml"), result)
            @test occursin("<svg", svg)
        end
    end
    return workspace
end

"""Read a global set by the notebook's code cells."""
nbvar(ws::Module, name::Symbol) = Core.eval(ws, name)

"""Read the value of `name = value;`, a constant local to the example cell `id`."""
function cell_constant(id::String, name::String)
    found = match(Regex("\\b$(name) = ([^;]*);"), cell_source(id))
    @assert found !== nothing "no constant $(name) in cell $(id)"
    return eval(Meta.parse(found.captures[1]))
end

"""Return the Euler step limit at the baseline steady state of a model: the smallest limit of any mode."""
function euler_limit(model, x_steady, t)
    modes = eigvals(jacobian(model, x_steady, t))
    @test all(real.(modes) .< 0)
    return minimum(-2 .* real.(modes) ./ abs2.(modes))
end

"""Check that both methods reach their orders after the pulse at the same costs, and that RK4 errors clear the reference tolerance."""
function check_order(ws::Module)
    model = nbvar(ws, :model)
    window_start = nbvar(ws, :window_start)
    window_length = nbvar(ws, :window_end) - window_start
    @test window_start == nbvar(ws, :pulse_end)
    @test all(model.inputs["I"].times .<= window_start)
    steps = nbvar(ws, :step_sizes)
    runs = nbvar(ws, :window_runs)
    errors = nbvar(ws, :largest_errors)
    reference = nbvar(ws, :window_reference)
    @test size(steps) == size(runs) == size(errors)
    @test size(steps, 2) == 2
    @test size(steps, 1) >= 2 # at least two costs, so that each method has a measured order
    # within each method, each step is half the one before -
    for j in axes(steps, 2)
        @test all(steps[1:end-1, j] ./ steps[2:end, j] .≈ 2)
    end
    for run in runs
        @test first(run.t) == window_start && last(run.t) ≈ window_start + window_length
        @test run.x[1, :] == nbvar(ws, :x_window)
    end
    # each entry is the largest Euclidean length of the global error over the run's grid -
    for k in eachindex(runs)
        @test errors[k] ≈ maximum(norm(reference(t) - runs[k].x[i, :]) for (i, t) in enumerate(runs[k].t))
    end
    algorithms = (ExplicitEulerMethod(), RungeKutta4Method())
    theory_orders = (1, 4)
    order_tolerances = (0.15, 0.3)
    for j in eachindex(algorithms)
        measured = log2.(errors[1:end-1, j] ./ errors[2:end, j])
        @test all(abs.(measured .- theory_orders[j]) .< order_tolerances[j])
        per_step = VLDataScienceMachineLearningPackage.evaluations_per_step(algorithms[j])
        @test [run.evaluations for run in runs[:, j]] == round.(Int, window_length ./ steps[:, j]) .* per_step
    end
    # the two methods run at the same costs -
    @test [run.evaluations for run in runs[:, 1]] == [run.evaluations for run in runs[:, 2]]
    largest_reference = maximum(norm.(reference.u))
    relative_reference_margin = 100
    @test minimum(errors[:, 2]) / largest_reference > relative_reference_margin * cell_constant("order-reference", "relative_tolerance")
end

"""Return the range of a protein after the first three quarters, relative to its mean concentration."""
function relative_tail_range(t, protein, stop)
    tail_start = first(t) + 0.75 * (stop - first(t))
    tail = protein[searchsortedfirst(t, tail_start):searchsortedlast(t, stop)]
    return (maximum(tail) - minimum(tail)) / (sum(tail) / length(tail))
end

"""Check the stability prediction and the tail of each Euler trajectory."""
function check_stability(ws::Module)
    network = nbvar(ws, :feedback)
    stop = nbvar(ws, :stability_final_time)
    equilibrium = steady_state(network; guess = zeros(2 * length(network.genes)), t = 0.0)
    @test equilibrium.converged
    @test nbvar(ws, :x_steady) ≈ equilibrium.x
    limit = nbvar(ws, :Δt_limit)
    @test limit ≈ euler_limit(network, equilibrium.x, 0.0)
    y = length(network.genes) + network.index["Y"]
    factors = nbvar(ws, :stability_factors)
    runs = nbvar(ws, :stability_runs)
    @test length(runs) == length(factors)
    tolerances = (settles = 0.01, oscillates = 0.1)
    for (factor, run) in zip(factors, runs)
        @test run.t[2] - run.t[1] ≈ factor * limit
        @test abs(run.t[end] - stop) <= factor * limit / 2
        variation = relative_tail_range(run.t, run.x[:, y], stop)
        if factor < 1
            @test variation < tolerances.settles
            @test abs(run.x[end, y] - equilibrium.x[y]) / equilibrium.x[y] < tolerances.settles
        else
            @test variation > tolerances.oscillates
        end
    end
    reference = nbvar(ws, :stability_reference)
    @test string(reference.retcode) == "Success"
    @test reference.t[end] == stop
    @test relative_tail_range(reference.t, reference[y, :], stop) < tolerances.settles
end

"""Check the Task 1 runs: the grid, the pulse edges, the starting state, and the work of each method."""
function check_pulse(ws::Module)
    Δt = nbvar(ws, :Δt)
    stop = nbvar(ws, :t_final)
    @test abs(stop - nbvar(ws, :final_time)) <= Δt / 2
    pulse_on = nbvar(ws, :pulse_on)
    pulse_end = nbvar(ws, :pulse_end)
    @test abs(pulse_on - nbvar(ws, :pulse_start)) <= Δt / 2
    @test abs(pulse_end - (nbvar(ws, :pulse_start) + nbvar(ws, :pulse_length))) <= Δt / 2
    model = nbvar(ws, :model)
    x₀ = nbvar(ws, :x₀)
    rates = zeros(length(x₀))
    balances!(rates, x₀, model, 0.0)
    steady_tolerance = 1e-9
    @test maximum(abs.(rates)) < steady_tolerance
    @test input_value(model, "I", pulse_on) == nbvar(ws, :pulse_concentration)
    @test input_value(model, "I", pulse_end) == model.inputs["I"].initial
    reference = nbvar(ws, :reference)
    @test string(reference.retcode) == "Success"
    @test reference.t[end] == stop
    @test pulse_on in reference.t && pulse_end in reference.t
    for (name, algorithm) in ((:euler, ExplicitEulerMethod()), (:rk4, RungeKutta4Method()))
        run = nbvar(ws, name)
        @test first(run.t) == 0.0 && last(run.t) == stop
        @test pulse_on in run.t && pulse_end in run.t
        @test run.evaluations == (length(run.t) - 1) * VLDataScienceMachineLearningPackage.evaluations_per_step(algorithm)
    end
end

@meeting "L15a" begin
    @testset "L15a example" begin
        for name in ("memory", "negative-feedback-loop")
            @test read(joinpath(L15A_CONFIG, name * ".toml")) == read(motif_path(name))
        end
        cells = example_cells()
        for k in 2:length(cells)
            if cells[k]["cell_type"] == "code"
                @test cells[k-1]["cell_type"] == "markdown"
            end
        end

        ws = run_example()
        check_pulse(ws)
        y = nbvar(ws, :protein_y)
        reference = nbvar(ws, :reference)
        @test reference.u[end][y] > reference(nbvar(ws, :pulse_end); idxs = y) > reference.u[1][y]
        check_order(ws)
        check_stability(ws)

        Δt = nbvar(ws, :Δt)
        pulse_start = nbvar(ws, :pulse_start)
        pulse_length = nbvar(ws, :pulse_length)
        factors = nbvar(ws, :stability_factors)
        stability_stop = nbvar(ws, :stability_final_time)

        @testset "Off-grid pulse edges snap to the grid" begin
            down = run_example(; settings = (pulse_start = pulse_start + Δt / 3, final_time = nbvar(ws, :final_time) + Δt / 3))
            check_pulse(down)
            @test nbvar(down, :pulse_on) == nbvar(ws, :pulse_on)
            up = run_example(; settings = (pulse_start = pulse_start + 2 * Δt / 3, final_time = nbvar(ws, :final_time) + 2 * Δt / 3))
            check_pulse(up)
            @test nbvar(up, :pulse_on) == nbvar(ws, :pulse_on) + Δt
            @test nbvar(up, :t_final) == nbvar(ws, :t_final) + Δt
        end

        @testset "Decimal and integer steps" begin
            decimal_fraction = 0.3
            check_pulse(run_example(; settings = (Δt = decimal_fraction * Δt,)))
            whole_step = 2 * round(Int, Δt)
            check_pulse(run_example(; settings = (Δt = whole_step,)))
        end

        @testset "A pulse that does not fit stops with a message" begin
            final_time = nbvar(ws, :final_time)
            @test_throws r"The pulse does not fit inside the runs" run_example(; settings = (pulse_length = final_time,))
            @test_throws r"The pulse does not fit inside the runs" run_example(; settings = (pulse_length = Δt / 3,))
        end

        @testset "Changed settings" begin
            other = run_example(; settings = (
                Δt = Δt / 2,
                final_time = nbvar(ws, :final_time) + pulse_length,
                pulse_concentration = 0.75 * nbvar(ws, :pulse_concentration),
                pulse_start = pulse_start * 1.25,
                pulse_length = pulse_length - pulse_start / 5,
                stability_factors = 1.1 .* factors,
                stability_final_time = stability_stop + 10 * pulse_length,
            ))
            check_pulse(other)
            check_order(other)
            check_stability(other)
        end

        @testset "Coarse pulse grid renders" begin
            limit = euler_limit(nbvar(ws, :model), nbvar(ws, :x₀), 0.0)
            coarse_step = pulse_start
            @test coarse_step > limit
            coarse = run_example(; settings = (Δt = coarse_step, pulse_length = 2 * coarse_step), render = true)
            euler = nbvar(coarse, :euler).x
            @test any(x -> x < 0 || !isfinite(x), euler)
        end

        @testset "Things to Try names real settings" begin
            settings = cell_source("settings")
            names = [found.captures[1] for found in eachmatch(r"`([^`]+)`", cell_source("things-to-try"))]
            @test !isempty(names)
            for name in names
                @test occursin(Regex("^$(name) = ", "m"), settings)
            end
        end
    end
end

# -- L15b: the student functions, loaded from the starter and the solution ------------------- #

const L15B_ROOT = joinpath(WEEK_ROOT, "L15b")
const L15B_SOLUTION = joinpath(L15B_ROOT, "src", "Compute-solution.jl")
const L15B_STARTER = joinpath(L15B_ROOT, "src", "Compute.jl")
const L15B_CONFIG = joinpath(L15B_ROOT, "config", "memory.toml")

# code that only the solution may hold: each marker sits on an answer line of the Euler step or the loop.
# mysolve and the RK4 step are written out in the starter, so their lines are in both files -
const L15B_ANSWER_MARKERS = ["return x + Δt * k₁", "x[:, 1] = x₀", "mystep(algorithm, "]

"""Include a lab source file into a fresh module, and return that module's `L15bMethods`."""
function load_lab(path::String)::Module
    workspace = Module(:L15bLabValidation)
    Base.include(workspace, path)
    return Base.invokelatest(getproperty, workspace, :L15bMethods)
end

"""A right-hand side that blows up at t = 1 from x = 1: dx/dt = x²."""
function blowup!(dx, x, p, t)
    dx[1] = x[1]^2
    return nothing
end

"""Return the non-blank lines of a source file, stripped."""
nonblank_lines(text::String) = [String(strip(line)) for line in split(text, '\n') if !isempty(strip(line))]

"""Return the code lines of a source file: non-blank lines outside docstrings that do not start with `#`."""
function code_lines_outside_docstrings(text::String)
    lines = String[]
    inside = false
    for line in split(text, '\n')
        stripped = strip(line)
        if occursin("\"\"\"", stripped)
            isodd(count("\"\"\"", stripped)) && (inside = !inside) # a delimiter that opens or closes a docstring
            continue
        end
        (inside || isempty(stripped) || startswith(stripped, "#")) && continue
        push!(lines, String(stripped))
    end
    return lines
end

"""True when every entry of `short` appears in `long`, in order."""
function is_subsequence(short::Vector{String}, long::Vector{String})
    j = 1
    for line in long
        j <= length(short) && line == short[j] && (j += 1)
    end
    return j > length(short)
end

"""The memory circuit at its low steady state, with one pulse set from test constants."""
function l15b_memory_setup(; on = 40.0, off = 52.0, concentration = 4.0)
    model = build(MyGeneNetworkModel, L15B_CONFIG)
    N = length(model.genes)
    x₀ = steady_state(model; guess = zeros(2 * N), t = 0.0).x
    set_input!(model, "I", [on, off], [concentration, model.inputs["I"].initial])
    return (model = model, x₀ = x₀, on = on, off = off)
end

"""The L15b mysolve checks, run in the latest world so the loaded modules' methods are visible."""
function check_l15b_mysolve(sol::Module, starter::Module)
    @test sort(names(sol)) == sort([:L15bMethods, :myintegrate, :mysolve, :mystep])
    @test sort(names(starter)) == sort(names(sol))
    @test read(L15B_CONFIG) == read(joinpath(WEEK_ROOT, "L15a", "config", "memory.toml"))

    (model, x₀, on, off) = l15b_memory_setup()
    T = 240.0
    Δs = 1.0
    rt = 1e-8
    at = 1e-12
    x₀_copy = copy(x₀)
    kw = (t_start = 0.0, t_final = T, stops = [on, off], Δt_save = Δs, reltol = rt, abstol = at)

    run = sol.mysolve(balances!, x₀, model; kw...)
    @test starter.mysolve(balances!, x₀, model; kw...).x == run.x # the starter's mysolve is written out
    save_times = [0.0 + k * Δs for k in 0:round(Int, T / Δs)] # each save time from its index
    save_times[end] = T
    direct = OrdinaryDiffEq.solve(ODEProblem(balances!, copy(x₀), (0.0, T), model), Tsit5();
        tstops = [on, off], saveat = save_times, reltol = rt, abstol = at)
    @test run.t == direct.t
    @test run.x == reduce(hcat, direct.u)
    @test size(run.x) == (length(x₀), length(run.t))
    @test run.evaluations == direct.stats.nf
    @test x₀ == x₀_copy

    # a save step with no exact binary form: one save per step, and the last save at t_final (codex finding 1) -
    T_odd = 32.4
    Δs_odd = T_odd / 15 # computed as the lab computes each window step
    t_odd = 112.0 # a start after zero, like the window of the lab
    odd = sol.mysolve(balances!, x₀, model; kw..., t_start = t_odd, t_final = t_odd + T_odd, Δt_save = Δs_odd)
    @test length(odd.t) == round(Int, T_odd / Δs_odd) + 1
    @test odd.t[end] == t_odd + T_odd
    # a solve that stops early (Review Focus 3) -
    @test_throws ErrorException sol.mysolve(blowup!, [1.0], nothing; t_start = 0.0, t_final = 2.0,
        stops = Float64[], Δt_save = 0.5, reltol = rt, abstol = at)

    # edit, save, re-run: including the file twice replaces the module (Review Focus 5) -
    ws = Module(:L15bReload)
    Base.include(ws, L15B_SOLUTION)
    Base.include(ws, L15B_SOLUTION)
    again = Base.invokelatest(getproperty, ws, :L15bMethods)
    @test Base.invokelatest(again.mysolve, balances!, x₀, model; kw...).x == run.x

    # the starter is the solution without its answer lines -
    starter_text = read(L15B_STARTER, String)
    solution_text = read(L15B_SOLUTION, String)
    starter_lines = filter(line -> !startswith(line, "error("), nonblank_lines(starter_text))
    solution_lines = nonblank_lines(solution_text)
    @test is_subsequence(starter_lines, solution_lines)
    @test length(starter_lines) < length(solution_lines)
    starter_code = code_lines_outside_docstrings(starter_text)
    solution_code = code_lines_outside_docstrings(solution_text)
    for marker in L15B_ANSWER_MARKERS
        @test any(line -> occursin(marker, line), solution_code)
        @test !any(line -> occursin(marker, line), starter_code)
    end
end

@meeting "L15b" begin
    @testset "L15b mysolve" begin
        sol = load_lab(L15B_SOLUTION)
        starter = load_lab(L15B_STARTER)
        Base.invokelatest(check_l15b_mysolve, sol, starter)
    end
end

"""The L15b mystep and myintegrate checks, run in the latest world."""
function check_l15b_steps(sol::Module, starter::Module)
    (model, x₀, on, off) = l15b_memory_setup()
    T = 120.0
    Δt = 1.0
    λ = -0.3
    z = Δt * λ
    rng = Random.Xoshiro(5800)

    # the states of the step checks: the start, a state inside the pulse, and a random positive state -
    pkg_run = integrate(balances!, x₀, model; t_start = 0.0, t_final = T, Δt = Δt, algorithm = ExplicitEulerMethod())
    k_inside = round(Int, ((on + off) / 2) / Δt) + 1
    states = [(x₀, 0.0), (pkg_run.x[k_inside, :], pkg_run.t[k_inside]), (x₀ .* (0.5 .+ rand(rng, length(x₀))), 0.0)]

    for alg in (ExplicitEulerMethod(), RungeKutta4Method())
        if alg isa ExplicitEulerMethod
            @test_throws ErrorException starter.mystep(alg, balances!, x₀, model, 0.0, Δt) # the Euler step is a TODO
        else
            @test starter.mystep(alg, balances!, x₀, model, 0.0, Δt) == sol.mystep(alg, balances!, x₀, model, 0.0, Δt) # the RK4 step is written out
        end
        @test_throws ErrorException starter.myintegrate(balances!, x₀, model; t_start = 0.0, t_final = T, Δt = Δt, algorithm = alg)
        for (x, t) in states
            x_copy = copy(x)
            @test isapprox(sol.mystep(alg, balances!, x, model, t, Δt), advance(balances!, x, model, t, Δt; algorithm = alg); rtol = 1e-12)
            @test x == x_copy
        end
        for step in (Δt, Δt / 2)
            mine = sol.myintegrate(balances!, x₀, model; t_start = 0.0, t_final = T, Δt = step, algorithm = alg)
            pkg = integrate(balances!, x₀, model; t_start = 0.0, t_final = T, Δt = step, algorithm = alg)
            @test mine.t == pkg.t
            @test size(mine.x) == (length(x₀), length(mine.t))
            @test isapprox(mine.x, permutedims(pkg.x); rtol = 1e-12)
            @test mine.evaluations == pkg.evaluations
        end
        # a step that does not divide the span (Review Focus 4) -
        @test_throws ArgumentError sol.myintegrate(balances!, x₀, model; t_start = 0.0, t_final = T,
            Δt = T / (round(T / Δt) + 0.5), algorithm = alg)
        @test_throws ArgumentError sol.myintegrate(balances!, x₀, model; t_start = 0.0, t_final = T, Δt = 0.0, algorithm = alg)
    end

    # one step on the test equation dx/dt = λx matches the Taylor polynomial of exp(z) of each order -
    @test sol.mystep(ExplicitEulerMethod(), decay!, [1.0], λ, 0.0, Δt)[1] ≈ 1 + z
    @test sol.mystep(RungeKutta4Method(), decay!, [1.0], λ, 0.0, Δt)[1] ≈ 1 + z + z^2/2 + z^3/6 + z^4/24
end

@meeting "L15b" begin
    @testset "L15b mystep and myintegrate" begin
        sol = load_lab(L15B_SOLUTION)
        starter = load_lab(L15B_STARTER)
        Base.invokelatest(check_l15b_steps, sol, starter)
    end
end

# -- Run the L15b lab through the same cells a student runs ---------------------------------- #

const L15B_LAB = joinpath(L15B_ROOT, "CHEME-5800-L15b-Lab-ExplicitMethods-Fall-2026.ipynb")

"""Return the cells of the L15b lab, read from the notebook file."""
lab_cells() = JSON.parsefile(L15B_LAB)["cells"]

"""
Run the L15b lab in a fresh module. Replace named settings before evaluation. With `solution`,
include the reference functions right after the setup cell, as a student's finished file would be.
Render plots on request.
"""
function run_lab(; settings = (;), solution = true, render = false)
    workspace = Module(:L15bLabValidation)
    Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path)))
    for (i, cell) in enumerate(lab_cells())
        cell["cell_type"] == "code" || continue
        source = join(cell["source"])
        id = cell["id"]
        if id == "settings"
            for (name, value) in pairs(settings)
                pattern = Regex("^$(name) = [^;]*;", "m")
                @assert occursin(pattern, source) "unknown lab setting: $(name)"
                source = replace(source, pattern => "$(name) = $(repr(value));"; count = 1)
            end
        end
        result = Base.include_string(REPL.softscope, workspace, source, joinpath(L15B_ROOT, "validation-cell-$(i).jl"))
        if id == "include" && solution
            Base.include(workspace, L15B_SOLUTION)
        end
        if render && endswith(id, "-plot")
            svg = Base.invokelatest(repr, MIME("image/svg+xml"), result)
            @test occursin("<svg", svg)
        end
    end
    return workspace
end

"""Read the value of `name = value;` from the lab's settings cell."""
function lab_setting(name::String)
    cell = only(filter(c -> get(c, "id", "") == "settings", lab_cells()))
    found = match(Regex("^$(name) = ([^;]*);", "m"), join(cell["source"]))
    @assert found !== nothing "no setting $(name)"
    return eval(Meta.parse(found.captures[1]))
end

"""The L15b lab checks, run in the latest world."""
function check_l15b_lab()
    # the lab ships without outputs, and a markdown cell leads every code cell -
    cells = lab_cells()
    for k in 1:length(cells)
        if cells[k]["cell_type"] == "code"
            @test isempty(cells[k]["outputs"])
            @test cells[k]["execution_count"] === nothing
            @test k > 1 && cells[k-1]["cell_type"] == "markdown"
        end
    end

    # the starter stops at the first student function -
    failure = nothing
    try
        run_lab(solution = false)
    catch e
        failure = e
    end
    @test failure !== nothing
    @test occursin("myintegrate", sprint(showerror, failure)) # Task 1 runs, and Task 2 stops at the loop

    # the default settings, with every figure rendered -
    ws = run_lab(render = true)
    y = nbvar(ws, :protein_y)
    model = nbvar(ws, :model)
    @test y == length(model.genes) + model.index["Y"]

    # Task 1: the circuit switches on during the pulse and stays on after it ends -
    response = nbvar(ws, :response)
    pulse = nbvar(ws, :pulse)
    @test response.t[end] > pulse.stop
    @test response.x[y, end] > 10 * response.x[y, 1]

    # Task 1: with the Y–Z loop cut, protein Y rises during the pulse and falls back after it ends -
    loop_cut = nbvar(ws, :loop_cut)
    @test loop_cut.t == response.t
    @test maximum(loop_cut.x[y, :]) > 2 * loop_cut.x[y, 1]
    @test loop_cut.x[y, end] < 2 * loop_cut.x[y, 1]

    # the measured orders, from successive largest errors on the window -
    euler_errors = nbvar(ws, :euler_errors)
    rk4_errors = nbvar(ws, :rk4_errors)
    step_sizes = nbvar(ws, :step_sizes)
    @test all(step_sizes[1:end-1] ./ step_sizes[2:end] .≈ 2)
    @test all(0.8 .<= log2.(euler_errors[1:end-1] ./ euler_errors[2:end]) .<= 1.2)
    @test all(3.5 .<= log2.(rk4_errors[1:end-1] ./ rk4_errors[2:end]) .<= 4.5)

    # the library reference is accurate enough: tightening both tolerances by 100 moves it far less than the RK4 error -
    reference = nbvar(ws, :reference)
    Δt = lab_setting("Δt")
    window_start = pulse.stop
    window_end = window_start + lab_setting("window_length")
    x_window = reference.x[:, round(Int, window_start / Δt) + 1]
    @test reference.t[round(Int, window_start / Δt) + 1] ≈ window_start
    set_input!(model, "I", [pulse.start, pulse.stop], [pulse.concentration, pulse.baseline])
    rt = lab_setting("relative_tolerance")
    at = lab_setting("absolute_tolerance")
    solver = Base.invokelatest(getproperty, ws, :L15bMethods)
    base = Base.invokelatest(solver.mysolve, balances!, x_window, model; t_start = window_start, t_final = window_end,
        stops = Float64[], Δt_save = step_sizes[end], reltol = rt, abstol = at)
    tight = Base.invokelatest(solver.mysolve, balances!, x_window, model; t_start = window_start, t_final = window_end,
        stops = Float64[], Δt_save = step_sizes[end], reltol = rt / 100, abstol = at / 100)
    @test maximum(abs.(base.x[y, :] .- tight.x[y, :])) < 0.01 * minimum(rk4_errors)
    @test all(model.inputs["I"].times .<= window_start)

    # every setting changed, from the defaults -
    changed = (
        Δt = Δt / 2,
        final_time = lab_setting("final_time") + 4 * Δt,
        Δt_save = 2 * lab_setting("Δt_save"),
        pulse_concentration = 1.25 * lab_setting("pulse_concentration"),
        pulse_start = lab_setting("pulse_start") + Δt,
        pulse_length = lab_setting("pulse_length") + Δt,
        relative_tolerance = rt / 10,
        absolute_tolerance = at / 10,
        window_length = lab_setting("window_length") / 2,
        step_counts = 2 .* lab_setting("step_counts"),
    )
    ws_changed = run_lab(settings = changed)

    # a window grid whose step has no exact binary form (codex finding 1) -
    ws_odd = run_lab(settings = (window_length = 32.4, step_counts = [15, 30, 60]))
    @test length(nbvar(ws_odd, :rk4_errors)) == 3

    # Euler and RK4 runs that turn NaN before the middle of a very long pulse: the one-step checks still pass (codex finding 2) -
    ws_nan = run_lab(settings = (Δt = 40.0, pulse_length = 40000.0, final_time = 41000.0))
    @test any(isnan, nbvar(ws_nan, :euler).x)
    @test nbvar(ws_changed, :euler).t[end] == round(changed.final_time / changed.Δt) * changed.Δt

    # a step that divides neither the pulse start nor the save step: the pulse edges move onto its grid -
    Δt_off = 0.7 * Δt
    @test abs(lab_setting("pulse_start") / Δt_off - round(lab_setting("pulse_start") / Δt_off)) > 1e-6
    ws_off = run_lab(settings = (Δt = Δt_off,))
    off_pulse = nbvar(ws_off, :pulse)
    off_grid = nbvar(ws_off, :euler).t
    @test any(abs.(off_grid .- off_pulse.start) .< 1e-9)
    @test any(abs.(off_grid .- off_pulse.stop) .< 1e-9)

    # a step above the Euler limit of the memory circuit at its low steady state (Review Focus 1) -
    x₀ = nbvar(ws, :x₀)
    λ = eigvals(jacobian(model, x₀, 0.0))
    limits = Float64[]
    for k in 1:length(λ)
        if real(λ[k]) < 0
            push!(limits, -2 * real(λ[k]) / abs2(λ[k]))
        end
    end
    ws_big = run_lab(settings = (Δt = 1.2 * minimum(limits),), render = true)
    euler_big = nbvar(ws_big, :euler)
    @test !isapprox(euler_big.x[y, :], nbvar(ws_big, :reference).x[y, :]; rtol = 0.1) # false for a NaN run too
end

@meeting "L15b" begin
    @testset "L15b lab" begin
        Base.invokelatest(check_l15b_lab)
    end
end

# -- L15c: the structured state space code of the course package ---------------------------- #

"""The Legendre polynomials P_0, ..., P_(n-1) at z, from the three-term recurrence."""
function legendre_values(n::Int, z::Float64)
    P = zeros(n)
    P[1] = 1.0
    n > 1 && (P[2] = z)
    for m in 2:(n - 1)
        P[m + 1] = ((2m - 1) * z * P[m] - (m - 1) * P[m - 1]) / m
    end
    return P
end

"""The L15c package checks, run in the latest world."""
function check_l15c_package()
    # the LegS block: the 1-based entries of the lecture, lower triangular -
    h = 6
    (A, B) = legs(h)
    for i in 1:h, k in 1:h
        expected = i > k ? -sqrt((2i - 1) * (2k - 1)) : (i == k ? -Float64(i) : 0.0)
        @test A[i, k] ≈ expected
    end
    @test size(B) == (h, 1)
    @test vec(B) ≈ [sqrt(2i - 1) for i in 1:h]
    @test diag(A) == -collect(1.0:h) # the eigenvalues -1, ..., -h of a lower triangular matrix

    # several channels: one copy of the block per channel, and nothing between the blocks -
    d_in = 3
    (A_multi, B_multi) = legs(h, d_in)
    @test size(A_multi) == (h * d_in, h * d_in)
    @test size(B_multi) == (h * d_in, d_in)
    for j in 1:d_in
        rows = ((j - 1) * h + 1):(j * h)
        @test A_multi[rows, rows] == A
        @test B_multi[rows, j] == vec(B)
    end
    @test count(!iszero, A_multi) == d_in * count(!iszero, A)
    @test count(!iszero, B_multi) == d_in * count(!iszero, B)
    @test_throws ArgumentError legs(0)
    @test_throws ArgumentError legs(h, 0)

    # build: the bilinear discretization of the package, a zero readout, and a zero starting state -
    Δt = 0.5
    model = build(MyMimoLegSHippoModel, (h = h, d_in = 2, d_out = 3, Δt = Δt))
    (A2, B2) = legs(h, 2)
    (Ā, B̄) = discretize(A2, B2; Δt = Δt, method = :bilinear)
    @test model.Ā ≈ Ā
    @test model.B̄ ≈ B̄
    @test model.C == zeros(3, 2h)
    @test model.x₀ == zeros(2h)
    # the lecture: the slowest eigenvalue -1 maps to (1 - Δt/2)/(1 + Δt/2) -
    @test maximum(abs.(eigvals(model.Ā))) ≈ (1 - Δt / 2) / (1 + Δt / 2)
    @test model.discretization == :bilinear # the default, as in S4

    # build with the zero-order hold: the package discretization, and the slowest eigenvalue -1 maps to exp(-Δt) -
    zoh = build(MyMimoLegSHippoModel, (h = h, d_in = 2, d_out = 3, Δt = Δt, discretization = :zoh))
    (Ā_zoh, B̄_zoh) = discretize(A2, B2; Δt = Δt, method = :zoh)
    @test zoh.discretization == :zoh
    @test zoh.Ā ≈ Ā_zoh
    @test zoh.B̄ ≈ B̄_zoh
    @test maximum(abs.(eigvals(zoh.Ā))) ≈ exp(-Δt)
    # the lecture: when h Δt > 2, the bilinear factor of the fastest mode is negative; the zero-order hold factor stays positive -
    Δt_fast = 3 / h # a step with h Δt = 3
    fast_bilinear = build(MyMimoLegSHippoModel, (h = h, d_in = 1, d_out = 1, Δt = Δt_fast))
    fast_zoh = build(MyMimoLegSHippoModel, (h = h, d_in = 1, d_out = 1, Δt = Δt_fast, discretization = :zoh))
    @test istril(fast_bilinear.Ā) && istril(fast_zoh.Ā) # lower triangular: the eigenvalues are the diagonal entries
    @test diag(fast_bilinear.Ā) ≈ [(1 - i * Δt_fast / 2) / (1 + i * Δt_fast / 2) for i in 1:h]
    @test diag(fast_zoh.Ā) ≈ [exp(-i * Δt_fast) for i in 1:h]
    @test fast_bilinear.Ā[h, h] < 0
    @test fast_zoh.Ā[h, h] > 0
    @test_throws ArgumentError build(MyMimoLegSHippoModel, (h = 2, d_in = 1, d_out = 1, Δt = 1.0, discretization = :euler))
    @test_throws ArgumentError build(MyMimoLegSHippoModel, (h = 0, d_in = 1, d_out = 1, Δt = 1.0))
    @test_throws ArgumentError build(MyMimoLegSHippoModel, (h = 2, d_in = 1, d_out = 0, Δt = 1.0))
    @test_throws ArgumentError build(MyMimoLegSHippoModel, (h = 2, d_in = 1, d_out = 1, Δt = 0.0))

    # rollout: the recursion from the zero state, one row per input row -
    rng = Random.Xoshiro(15)
    T = 20
    U = randn(rng, T, 2)
    X = rollout(model, U)
    x = zeros(2h)
    for k in 1:T
        x = Ā * x + B̄ * U[k, :]
        @test X[k, :] ≈ x
    end
    @test_throws DimensionMismatch rollout(model, randn(rng, 5, 3))

    # fit_readout!: the ridge solution, stored in the model; δ = 0 is least squares -
    Y = randn(rng, T, 3)
    C = fit_readout!(model, X, Y; δ = 0.5)
    @test C ≈ transpose((transpose(X) * X + 0.5 * I) \ (transpose(X) * Y))
    @test model.C == C
    @test fit_readout!(model, X, Y; δ = 0.0) ≈ transpose(X \ Y)
    @test_throws ArgumentError fit_readout!(model, X, Y; δ = -1.0)
    @test_throws DimensionMismatch fit_readout!(model, X, Y[:, 1:2])

    # the lecture: the hidden state projects the past input onto Legendre polynomials in warped time -
    h_fine = 48
    Δt_fine = 1e-3
    span = 20.0
    n = round(Int, span / Δt_fine)
    signal(s) = sin(3s) + 0.5 * cos(7s) + 0.3 * s
    fine = build(MyMimoLegSHippoModel, (h = h_fine, d_in = 1, d_out = 1, Δt = Δt_fine))
    x_now = rollout(fine, reshape([signal(-span + k * Δt_fine) for k in 1:n], n, 1))[end, :]
    for s in [-0.1, -0.5, -1.0, -2.0]
        P = legendre_values(h_fine, 2 * exp(s) - 1)
        reconstruction = sum(x_now[i] * sqrt(2i - 1) * P[i] for i in 1:h_fine)
        @test abs(reconstruction - signal(s)) < 0.02
    end
end

@meeting "L15c" begin
    @testset "L15c package" begin
        Base.invokelatest(check_l15c_package)
    end
end

# -- Run the L15c example through the same cells a student runs ------------------------------- #

const L15C_ROOT = joinpath(WEEK_ROOT, "L15c")
const L15C_EXAMPLE = joinpath(L15C_ROOT, "CHEME-5800-L15c-Example-TwoChannelForecast-Fall-2026.ipynb")
const L15C_LECTURE = joinpath(L15C_ROOT, "CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb")

"""
Run a notebook in a fresh module, cell by cell, as a student runs it. Replace named settings
before evaluation. Include `extra` right after the cell `extra_after`, as a finished student
file would be. Render plots on request.
"""
function run_notebook(path::String; settings = (;), extra = nothing, extra_after = "include", render = false)
    workspace = Module(:L15NotebookValidation)
    Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path)))
    for (i, cell) in enumerate(JSON.parsefile(path)["cells"])
        cell["cell_type"] == "code" || continue
        source = join(cell["source"])
        id = cell["id"]
        if id == "settings"
            for (name, value) in pairs(settings)
                pattern = Regex("^$(name) = [^;]*;", "m")
                @assert occursin(pattern, source) "unknown setting: $(name)"
                source = replace(source, pattern => "$(name) = $(repr(value));"; count = 1)
            end
        end
        result = Base.include_string(REPL.softscope, workspace, source, joinpath(dirname(path), "validation-cell-$(i).jl"))
        if extra !== nothing && id == extra_after
            Base.include(workspace, extra)
        end
        if render && endswith(id, "-plot")
            svg = Base.invokelatest(repr, MIME("image/svg+xml"), result)
            @test occursin("<svg", svg)
        end
    end
    return workspace
end

"""Read the value of `name = value;` from the settings cell of a notebook."""
function notebook_setting(path::String, name::String)
    cell = only(filter(c -> get(c, "id", "") == "settings", JSON.parsefile(path)["cells"]))
    found = match(Regex("^$(name) = ([^;]*);", "m"), join(cell["source"]))
    @assert found !== nothing "no setting $(name)"
    return eval(Meta.parse(found.captures[1]))
end

"""The test errors and noise floors of the L15c one-step forecast, one entry per channel."""
function l15c_errors(ws::Module)
    Y = nbvar(ws, :Y)
    Ŷ = nbvar(ws, :Ŷ)
    S_output = nbvar(ws, :S_output)
    number_train = nbvar(ws, :number_train)
    test = (number_train + 1):size(Y, 1)
    train = 1:number_train
    return (
        test = [sum(abs2, Y[test, j] - Ŷ[test, j]) / length(test) for j in 1:size(Y, 2)],
        floor = [sum(abs2, Y[test, j] - S_output[test, j]) / length(test) for j in 1:size(Y, 2)],
        train = [sum(abs2, Y[train, j] - Ŷ[train, j]) / length(train) for j in 1:size(Y, 2)],
        train_floor = [sum(abs2, Y[train, j] - S_output[train, j]) / length(train) for j in 1:size(Y, 2)],
    )
end

"""
The errors of the L15c fed-back forecast, one entry per channel: against the noisy outputs, and
against the noise-free signal over the whole test part, its first third, and its last third. Also
the root mean square of the forecast itself over the first and the last third.
"""
function l15c_feedback(ws::Module)
    Y = nbvar(ws, :Y)
    S_output = nbvar(ws, :S_output)
    Ŷ_feedback = nbvar(ws, :Ŷ_feedback)
    test = (nbvar(ws, :number_train) + 1):size(Y, 1)
    @test size(Ŷ_feedback) == (length(test), size(Y, 2))
    third = length(test) ÷ 3
    early = 1:third
    late = (length(test) - third + 1):length(test)
    E = S_output[test, :] - Ŷ_feedback
    return (
        test = [sum(abs2, Y[test, j] - Ŷ_feedback[:, j]) / length(test) for j in 1:size(Y, 2)],
        signal = [sum(abs2, E[:, j]) / length(test) for j in 1:size(Y, 2)],
        early = [sum(abs2, E[early, j]) / length(early) for j in 1:size(Y, 2)],
        late = [sum(abs2, E[late, j]) / length(late) for j in 1:size(Y, 2)],
        early_rms = [sqrt(sum(abs2, Ŷ_feedback[early, j]) / length(early)) for j in 1:size(Y, 2)],
        late_rms = [sqrt(sum(abs2, Ŷ_feedback[late, j]) / length(late)) for j in 1:size(Y, 2)],
    )
end

"""
Recompute the L15c fed-back forecast from the training rows alone: refit the output matrix on them,
then run the closed loop x_(k+1) = (Ā + B̄C) x_k from the state after the last training output.
"""
function check_l15c_feedback_recursion(ws::Module, δ::Float64)
    model = nbvar(ws, :model)
    X = nbvar(ws, :X)
    Y = nbvar(ws, :Y)
    Ŷ_feedback = nbvar(ws, :Ŷ_feedback)
    number_train = nbvar(ws, :number_train)
    # the output matrix depends only on the training rows -
    reference = deepcopy(model)
    fit_readout!(reference, X[1:number_train, :], Y[1:number_train, :]; δ = δ)
    @test reference.C ≈ model.C
    # every row of the forecast follows the closed loop, with no measured input after the training part -
    closed_loop = model.Ā + model.B̄ * model.C
    x = X[number_train + 1, :]
    expected = zeros(size(Ŷ_feedback))
    for n in 1:size(expected, 1)
        expected[n, :] = model.C * x
        x = closed_loop * x
    end
    @test Ŷ_feedback ≈ expected
end

"""The L15c lecture and example checks, run in the latest world."""
function check_l15c_example()
    # the lecture is theory only, and the example ships without outputs -
    @test all(c -> c["cell_type"] == "markdown", JSON.parsefile(L15C_LECTURE)["cells"])
    cells = JSON.parsefile(L15C_EXAMPLE)["cells"]
    for k in 1:length(cells)
        if cells[k]["cell_type"] == "code"
            @test isempty(cells[k]["outputs"])
            @test cells[k]["execution_count"] === nothing
            @test k > 1 && cells[k-1]["cell_type"] == "markdown"
        end
    end

    # the default settings, with every figure rendered: the one-step test error is close to the noise floor -
    ws = run_notebook(L15C_EXAMPLE; render = true)
    errors = l15c_errors(ws)
    @test all(errors.test .<= 1.15 .* errors.floor)
    @test nbvar(ws, :model).discretization == notebook_setting(L15C_EXAMPLE, "discretization")
    # the fed-back forecast starts from the first test forecast of Task 2, with the output matrix of Task 2 -
    noise_variance = notebook_setting(L15C_EXAMPLE, "noise_σ")^2
    @test nbvar(ws, :Ŷ_feedback)[1, :] ≈ nbvar(ws, :Ŷ)[nbvar(ws, :number_train) + 1, :]
    check_l15c_feedback_recursion(ws, notebook_setting(L15C_EXAMPLE, "δ"))
    # it follows the noise-free signal across the test part, and its test error is close to that of the one-step forecast -
    feedback = l15c_feedback(ws)
    @test all(feedback.signal .< 0.1 * noise_variance)
    @test all(feedback.test .<= 1.15 .* errors.floor)
    @test all(abs.(feedback.test .- errors.test) .<= 0.1 .* errors.test)

    # Things to Try: at a lower order, the one-step forecast still reaches the noise floor, but the
    # fed-back forecast of the faster channel 2 fades -
    ws_low = run_notebook(L15C_EXAMPLE; settings = (legs_order = 16,))
    low = l15c_errors(ws_low)
    low_feedback = l15c_feedback(ws_low)
    @test all(low.test .<= 1.15 .* low.floor)
    @test low_feedback.signal[1] < 0.1 * noise_variance
    @test low_feedback.signal[2] > 0.25 * noise_variance
    @test low_feedback.late_rms[2] < 0.6 * low_feedback.early_rms[2] # the forecast of channel 2 shrinks

    # Things to Try: a small δ fits the training noise, and both forecasts miss on the test rows -
    ws_small = run_notebook(L15C_EXAMPLE; settings = (δ = 1e-4,))
    small = l15c_errors(ws_small)
    @test all(small.train .< small.train_floor)
    @test all(small.test .> 2 .* small.floor)
    @test all(l15c_feedback(ws_small).test .> 1.5 .* feedback.test)

    # Things to Try: a longer signal with the same number of training rows, and the drift of channel 1 grows along the forecast -
    ws_long = run_notebook(L15C_EXAMPLE; settings = (number_of_samples = 2400, train_fraction = 0.35))
    @test nbvar(ws_long, :number_train) == nbvar(ws, :number_train)
    long_feedback = l15c_feedback(ws_long)
    @test long_feedback.late[1] > 2 * long_feedback.early[1]
    @test long_feedback.late_rms[1] > 1.1 * long_feedback.early_rms[1] # the forecast of channel 1 grows

    # Things to Try: at the default step, the zero-order hold gives nearly the same test errors -
    ws_zoh = run_notebook(L15C_EXAMPLE; settings = (discretization = :zoh,))
    @test nbvar(ws_zoh, :model).discretization == :zoh
    zoh = l15c_errors(ws_zoh)
    @test all(zoh.test .<= 1.15 .* zoh.floor)
    @test all(abs.(zoh.test .- errors.test) .<= 0.05 .* errors.test)
    zoh_feedback = l15c_feedback(ws_zoh)
    @test nbvar(ws_zoh, :Ŷ_feedback) != nbvar(ws, :Ŷ_feedback) # Task 3 also uses the setting
    @test all(abs.(zoh_feedback.test .- feedback.test) .<= 0.05 .* feedback.test)

    # every setting changed, from the defaults -
    changed = (
        number_of_samples = 600,
        Δt = 1 / 100,
        frequencies = [2.0, 5.0], # the example draws two channels
        phases = [0.3, π / 2],
        noise_σ = 0.2,
        legs_order = 16,
        δ = 0.1,
        train_fraction = 0.6,
        discretization = :zoh,
    )
    ws_changed = run_notebook(L15C_EXAMPLE; settings = changed, render = true)
    @test nbvar(ws_changed, :model).discretization == changed.discretization
    @test size(nbvar(ws_changed, :Ŷ)) == (changed.number_of_samples - 1, length(changed.frequencies))
    @test nbvar(ws_changed, :number_train) == floor(Int, changed.train_fraction * (changed.number_of_samples - 1))
    l15c_feedback(ws_changed) # checks the size of the fed-back forecast
    check_l15c_feedback_recursion(ws_changed, changed.δ)

    # a training fraction that leaves no test rows stops with a message -
    @test_throws r"Choose a train_fraction" run_notebook(L15C_EXAMPLE; settings = (train_fraction = 1.0,))
end

@meeting "L15c" begin
    @testset "L15c example" begin
        Base.invokelatest(check_l15c_example)
    end
end

# -- L15d: the student functions and the lab --------------------------------------------------- #

const L15D_ROOT = joinpath(WEEK_ROOT, "L15d")
const L15D_SOLUTION = joinpath(L15D_ROOT, "src", "Compute-solution.jl")
const L15D_STARTER = joinpath(L15D_ROOT, "src", "Compute.jl")
const L15D_LAB = joinpath(L15D_ROOT, "CHEME-5800-L15d-Lab-BioreactorEmulator-Fall-2026.ipynb")

# code that only the solution may hold: each marker sits on an answer line -
const L15D_ANSWER_MARKERS = ["Matrix{Float64}(I, n, n)", "left \\ right", "exp(Δt * A)", "A \\ ((Ā - identity) * B)", "G \\ R",
    "transpose(X) * X", "transpose(X) * Y", "return (Ā, B̄)", "Matrix(transpose(Cᵀ))"]

"""Include a lab source file into a fresh module, and return that module's `L15dLegS`."""
function load_l15d(path::String)::Module
    workspace = Module(:L15dLabValidation)
    Base.include(workspace, path)
    return Base.invokelatest(getproperty, workspace, :L15dLegS)
end

"""The L15d student-function checks, run in the latest world."""
function check_l15d_functions(sol::Module, starter::Module)
    @test sort(names(sol)) == sort([:L15dLegS, :mydiscretize, :myfit])
    @test sort(names(starter)) == sort(names(sol))

    # the solution matches the package at several steps and sizes -
    rng = Random.Xoshiro(1515)
    (A, B) = legs(5, 2)
    for method in [:bilinear, :zoh]
        for Δt in [0.01, 1.0, 7.0]
            (Ā, B̄) = sol.mydiscretize(A, B, Δt, method)
            (package_Ā, package_B̄) = discretize(A, B; Δt = Δt, method = method)
            @test Ā ≈ package_Ā
            @test B̄ ≈ package_B̄
        end
        @test_throws ArgumentError sol.mydiscretize(randn(rng, 3, 4), randn(rng, 3, 1), 1.0, method)
        @test_throws ArgumentError sol.mydiscretize(A, randn(rng, 3, 1), 1.0, method)
        @test_throws ArgumentError sol.mydiscretize(A, B, 0.0, method)
        @test_throws ArgumentError sol.mydiscretize(A, B, NaN, method)
        @test_throws ErrorException starter.mydiscretize(A, B, 1.0, method)
    end
    @test_throws ArgumentError sol.mydiscretize(A, B, 1.0, :euler)
    @test_throws ArgumentError starter.mydiscretize(A, B, 1.0, :euler) # the starter keeps the supplied method check

    X = randn(rng, 30, 10)
    Y = randn(rng, 30, 4)
    for δ in [0.0, 1e-4, 2.0]
        @test sol.myfit(X, Y, δ) ≈ transpose((transpose(X) * X + δ * I) \ (transpose(X) * Y))
    end
    @test size(sol.myfit(X, Y, 1.0)) == (4, 10)
    @test_throws ArgumentError sol.myfit(X, Y[1:5, :], 1.0)
    @test_throws ArgumentError sol.myfit(X, Y, -1.0)
    @test_throws ErrorException starter.myfit(X, Y, 1.0)

    # the starter is the solution without its answer lines -
    starter_text = read(L15D_STARTER, String)
    solution_text = read(L15D_SOLUTION, String)
    starter_lines = filter(line -> !startswith(line, "error("), nonblank_lines(starter_text))
    solution_lines = nonblank_lines(solution_text)
    @test is_subsequence(filter(line -> !startswith(line, "# TODO") && !startswith(line, "# Hint"), starter_lines), solution_lines)
    starter_code = code_lines_outside_docstrings(starter_text)
    solution_code = code_lines_outside_docstrings(solution_text)
    for marker in L15D_ANSWER_MARKERS
        @test any(line -> occursin(marker, line), solution_code)
        @test !any(line -> occursin(marker, line), starter_code)
    end
    # one TODO and one Hint for each line a student writes: each answer line of the solution -
    shared_lines = filter(line -> !startswith(line, "# TODO") && !startswith(line, "# Hint"), starter_lines)
    number_of_answer_lines = length(solution_lines) - length(shared_lines)
    @test number_of_answer_lines > 0
    @test count(line -> startswith(line, "# TODO"), starter_lines) == number_of_answer_lines
    @test count(line -> startswith(line, "# Hint"), starter_lines) == number_of_answer_lines
end

@meeting "L15d" begin
    @testset "L15d mydiscretize and myfit" begin
        Base.invokelatest(check_l15d_functions, load_l15d(L15D_SOLUTION), load_l15d(L15D_STARTER))
    end
end

"""The mean squared error of each test run's forecasts against its noiseless measurements after the warm-up, after scaling, and the relative titer error."""
function l15d_scores(ws::Module)
    runs = nbvar(ws, :runs)
    test = nbvar(ws, :test)
    forecasts = nbvar(ws, :forecasts)
    m = nbvar(ws, :m)
    lower = nbvar(ws, :lower)
    upper = nbvar(ws, :upper)
    titer = 5
    scale = nbvar(ws, :scale_columns) # the supplied scaling of the lab
    noiseless = [Base.invokelatest(scale, runs[i].s[(m + 1):end, :], lower, upper) for i in 1:length(runs)] # after the warm-up
    scaled = [sum(abs2, Base.invokelatest(scale, forecasts[i], lower, upper) - noiseless[i]) / length(noiseless[i]) for i in test]
    titers = [abs(forecasts[i][end, titer] - runs[i].s[end, titer]) / runs[i].s[end, titer] for i in test]
    return (scaled = scaled, titers = titers)
end

"""The L15d lab checks, run in the latest world."""
function check_l15d_lab()
    # the lab ships without outputs, and a markdown cell leads every code cell -
    cells = JSON.parsefile(L15D_LAB)["cells"]
    for k in 1:length(cells)
        if cells[k]["cell_type"] == "code"
            @test isempty(cells[k]["outputs"])
            @test cells[k]["execution_count"] === nothing
            @test k > 1 && cells[k-1]["cell_type"] == "markdown"
        end
    end

    # the starter stops at the first student function -
    failure = nothing
    try
        run_notebook(L15D_LAB)
    catch e
        failure = e
    end
    @test failure !== nothing
    @test occursin("mydiscretize", sprint(showerror, failure))

    # the default settings, with every figure rendered -
    ws = run_notebook(L15D_LAB; extra = L15D_SOLUTION, render = true)
    number_of_runs = notebook_setting(L15D_LAB, "number_of_runs")
    number_train = notebook_setting(L15D_LAB, "number_train")
    runs = nbvar(ws, :runs)
    train = nbvar(ws, :train)
    test = nbvar(ws, :test)
    @test length(runs) == number_of_runs
    @test sort(vcat(train, test)) == collect(1:number_of_runs)
    @test length(train) == number_train
    # every policy lies in its range, and the pump switches at the policy thresholds -
    policies = nbvar(ws, :policies)
    ranges = [notebook_setting(L15D_LAB, "F_max_range"), notebook_setting(L15D_LAB, "Glc_min_range"), notebook_setting(L15D_LAB, "Glc_max_range")]
    for j in 1:3
        @test all(ranges[j][1] .<= policies[:, j] .<= ranges[j][2])
    end
    @test all(0.0 .<= vcat([r.pump for r in runs]...) .<= 1.0)
    @test any(r -> sum(r.pump) > 0, runs)
    for i in 1:number_of_runs
        first_on = findfirst(f -> f > 0, runs[i].pump) # the first step during which the pump ran
        if first_on !== nothing
            @test maximum(runs[i].s[first_on:end, 3]) <= policies[i, 3] + 1e-4 # the pump stops at Glc_max
        end
    end
    # the assay noise: relative, with the standard deviation noise_cv, and none on an entry that is zero -
    noise_cv = notebook_setting(L15D_LAB, "noise_cv")
    measured = nbvar(ws, :corrupted)
    relative = Float64[]
    for i in 1:number_of_runs
        @test size(measured[i]) == size(runs[i].s)
        @test all(measured[i][runs[i].s .== 0.0] .== 0.0)
        nonzero = runs[i].s .!= 0.0
        append!(relative, measured[i][nonzero] ./ runs[i].s[nonzero] .- 1.0)
    end
    spread = sqrt(sum(abs2, relative .- sum(relative) / length(relative)) / (length(relative) - 1)) # the sample standard deviation
    @test abs(spread - noise_cv) < 5 * noise_cv / sqrt(2 * length(relative)) # within five standard errors of noise_cv
    @test abs(sum(relative) / length(relative)) < 5 * noise_cv / sqrt(length(relative)) # within five standard errors of zero

    # the forecasts start after the warm-up, and forecastrun matches the one-step forecast at the last step -
    T = size(runs[1].s, 1)
    m = nbvar(ws, :m)
    @test m == round(Int, notebook_setting(L15D_LAB, "warmup") / notebook_setting(L15D_LAB, "Δt")) + 1
    @test all(size(f) == (T - m, size(runs[1].s, 2)) for f in nbvar(ws, :forecasts))
    model = nbvar(ws, :model)
    s_scaled = nbvar(ws, :s_scaled)
    policy_scaled = nbvar(ws, :policy_scaled)
    forecastrun = nbvar(ws, :forecastrun)
    i = first(nbvar(ws, :test))
    U = Base.invokelatest(nbvar(ws, :inputrows), s_scaled[i], policy_scaled[i], runs[i].pump)
    X = Base.invokelatest(rollout, model, U)
    @test vec(Base.invokelatest(forecastrun, model, s_scaled[i], policy_scaled[i], runs[i].pump, T - 1)) ≈ model.C * X[T - 1, :]
    @test_throws ArgumentError Base.invokelatest(forecastrun, model, s_scaled[i], policy_scaled[i], runs[i].pump, 0)
    @test_throws ArgumentError Base.invokelatest(forecastrun, model, s_scaled[i], policy_scaled[i], runs[i].pump, T)

    # the forecasts follow the held-out runs, loosely with the assay noise -
    @test nbvar(ws, :model).discretization == notebook_setting(L15D_LAB, "discretization")
    scores = l15d_scores(ws)
    @test maximum(scores.titers) < 0.5

    # Things to Try: with the noise, a run forecast from its first measurement drifts further than after the warm-up -
    ws_cold = run_notebook(L15D_LAB; settings = (warmup = 0.0,), extra = L15D_SOLUTION)
    @test nbvar(ws_cold, :m) == 1
    @test maximum(l15d_scores(ws_cold).titers) > maximum(scores.titers)

    # Things to Try: without the noise, the forecasts follow the held-out runs closely -
    ws_clean = run_notebook(L15D_LAB; settings = (noise_cv = 0.0,), extra = L15D_SOLUTION)
    @test nbvar(ws_clean, :corrupted) == [r.s for r in nbvar(ws_clean, :runs)]
    clean_scores = l15d_scores(ws_clean)
    @test maximum(clean_scores.titers) < 0.05
    @test maximum(clean_scores.scaled) < 1e-3
    @test sum(clean_scores.scaled) < sum(scores.scaled)

    # Things to Try: the zero-order hold also follows the held-out runs closely without the noise -
    ws_zoh = run_notebook(L15D_LAB; settings = (discretization = :zoh, noise_cv = 0.0), extra = L15D_SOLUTION)
    @test nbvar(ws_zoh, :model).discretization == :zoh
    @test nbvar(ws_zoh, :model).Ā ≈ discretize(legs(notebook_setting(L15D_LAB, "legs_order"), size(nbvar(ws_zoh, :B̄), 2))...;
        Δt = notebook_setting(L15D_LAB, "Δt"), method = :zoh)[1]
    zoh_scores = l15d_scores(ws_zoh)
    @test maximum(zoh_scores.titers) < 0.05
    @test maximum(zoh_scores.scaled) < 1e-3

    # Things to Try: a large δ, and fewer training runs, down to one -
    ws_big = run_notebook(L15D_LAB; settings = (δ = 1.0,), extra = L15D_SOLUTION)
    @test sum(l15d_scores(ws_big).scaled) > sum(scores.scaled)
    for n in [10, 1]
        ws_few = run_notebook(L15D_LAB; settings = (number_train = n,), extra = L15D_SOLUTION, render = true)
        @test length(nbvar(ws_few, :train)) == n
    end

    # every setting changed, from the defaults -
    changed = (
        number_of_runs = 12,
        number_train = 8,
        t_final = 120.0,
        Δt = 0.5,
        s₀ = [8.0, 0.4, 20.0, 6.0, 0.0, 1.0, 0.5],
        F_max_range = (0.05, 0.3),
        Glc_min_range = (2.0, 6.0),
        Glc_max_range = (12.0, 18.0),
        legs_order = 4,
        δ = 1e-3,
        discretization = :zoh,
        noise_cv = 0.02,
        warmup = 24.0,
    )
    ws_changed = run_notebook(L15D_LAB; settings = changed, extra = L15D_SOLUTION, render = true)
    @test nbvar(ws_changed, :model).discretization == changed.discretization
    runs_changed = nbvar(ws_changed, :runs)
    @test length(runs_changed) == changed.number_of_runs
    @test size(runs_changed[1].s) == (round(Int, changed.t_final / changed.Δt) + 1, length(changed.s₀))
    @test runs_changed[1].s[1, :] == changed.s₀
    @test size(nbvar(ws_changed, :model).Ā, 1) == changed.legs_order * size(nbvar(ws_changed, :model).B̄, 2)
    @test length(nbvar(ws_changed, :test)) == changed.number_of_runs - changed.number_train

    # glucose that starts below Glc_min starts the pump at time zero (codex finding 6) -
    low = run_notebook(L15D_LAB; settings = (s₀ = [10.0, 0.3, 0.5, 8.0, 0.0, 0.0, 0.0], number_of_runs = 4, number_train = 2, t_final = 24.0, warmup = 0.0),
        extra = L15D_SOLUTION)
    @test all(r -> r.pump[1] > 0, nbvar(low, :runs))

    # a save step that does not divide the run stops with a message -
    failure = nothing
    try
        run_notebook(L15D_LAB; settings = (Δt = 5.0,), extra = L15D_SOLUTION)
    catch e
        failure = e
    end
    @test failure !== nothing
    @test occursin("whole number", sprint(showerror, failure))
end

@meeting "L15d" begin
    @testset "L15d lab" begin
        Base.invokelatest(check_l15d_lab)
    end
end

# -- L15d: the advanced notebook on the bioreactor model --------------------------------------- #

const L15D_ADVANCED = joinpath(L15D_ROOT, "CHEME-5800-L15d-Advanced-FedBatchBioreactorModel-Fall-2026.ipynb")

"""Read the value of `name = value;`, a constant local to the cell `id` of the advanced notebook."""
function advanced_constant(id::String, name::String)
    cell = only(filter(c -> get(c, "id", "") == id, JSON.parsefile(L15D_ADVANCED)["cells"]))
    found = match(Regex("\\b$(name) = ([^;]*);"), join(cell["source"]))
    @assert found !== nothing "no constant $(name) in cell $(id)"
    return eval(Meta.parse(found.captures[1]))
end

"""The checks of the advanced notebook: it runs and renders, with the default and with changed settings."""
function check_l15d_advanced()
    ws = run_notebook(L15D_ADVANCED; render = true)
    Base.invokelatest(check_l15d_advanced_model, ws)

    # the notebook runs and renders with every setting changed -
    changed = (t_final = 240.0, Δt = 2.0, s₀ = [12.0, 0.4, 20.0, 6.0, 0.0, 0.0, 0.0], F_max = 0.2, Glc_min = 4.0, Glc_max = 15.0)
    ws_changed = run_notebook(L15D_ADVANCED; settings = changed, render = true)
    baseline_changed = nbvar(ws_changed, :baseline)
    @test size(baseline_changed.s) == (round(Int, changed.t_final / changed.Δt) + 1, length(changed.s₀))
    @test baseline_changed.s[1, :] == changed.s₀
end

"""The model facts that the questions and takeaways of the advanced notebook rest on, run in the latest world."""
function check_l15d_advanced_model(ws::Module)
    build = nbvar(ws, :build_parameters)
    sim = nbvar(ws, :simulate)
    s₀ = nbvar(ws, :s₀)
    t_final = nbvar(ws, :t_final)
    Δt = nbvar(ws, :Δt)
    policy = (F_max = nbvar(ws, :F_max), Glc_min = nbvar(ws, :Glc_min), Glc_max = nbvar(ws, :Glc_max))
    baseline = nbvar(ws, :baseline)
    (cells, glucose, glutamine, titer) = (2, 3, 4, 5) # the entries of the state
    run_with(p) = sim(p; s₀ = s₀, t_final = t_final, Δt_save = Δt)
    function changed_run(field::Symbol, value)
        p = build(; policy...)
        setproperty!(p, field, value)
        return (p, run_with(p))
    end

    # the baseline run follows the settings, and the pump starts during it -
    @test size(baseline.s) == (round(Int, t_final / Δt) + 1, length(s₀))
    @test baseline.s[1, :] == s₀
    @test any(baseline.pump .> 0)

    # the cells peak before the end while glucose and glutamine are left: both limitation terms exceed one half -
    p = build(; policy...)
    k = argmax(baseline.s[:, cells])
    @test k < size(baseline.s, 1)
    @test baseline.s[k, glucose] > p.K_glc
    @test baseline.s[k, glutamine] > p.K_gln

    # the pump stops when glucose rises above Glc_max -
    p = build(; policy...)
    r = run_with(p)
    after = r.t .> p.switch_times[1]
    @test maximum(r.s[after, glucose]) <= policy.Glc_max + 1e-3

    # runs with the same Glc_min are the same until the pump first starts, whatever F_max and Glc_max are -
    p_other = build(F_max = 3 * policy.F_max, Glc_min = policy.Glc_min, Glc_max = 1.5 * policy.Glc_max)
    r_other = run_with(p_other)
    before = r.t .< p.switch_times[1]
    @test r_other.s[before, :] ≈ r.s[before, :]
    @test p_other.switch_times[1] ≈ p.switch_times[1]

    # a larger Glc_min starts the pump earlier -
    first_starts = Float64[]
    for Glc_min in [policy.Glc_min - 1.0, policy.Glc_min, policy.Glc_min + 1.0]
        q = build(F_max = policy.F_max, Glc_min = Glc_min, Glc_max = policy.Glc_max)
        run_with(q)
        push!(first_starts, q.switch_times[1])
    end
    @test issorted(first_starts, rev = true)

    # a faster or slower pump barely changes the final titer -
    barely = 0.02 # a relative change in the final titer below two percent
    for factor in [1 / 3, 3.0]
        (q, r_pump) = changed_run(:F_max, factor * policy.F_max)
        @test abs(r_pump.s[end, titer] / baseline.s[end, titer] - 1) < barely
    end

    # a larger μ_max or inhibition constant gives a higher peak of the cells and more antibody;
    # a smaller inhibition constant gives a later peak -
    for (field, cell, name) in [(:μ_max, "growth-plot", "values"), (:KI_lac, "inhibition-plot", "lac_values"), (:KI_amm, "inhibition-plot", "amm_values")]
        values = advanced_constant(cell, name)
        @test issorted(values)
        @test getproperty(build(; policy...), field) in values
        runs = [last(changed_run(field, v)) for v in values]
        @test issorted([maximum(r.s[:, cells]) for r in runs])
        @test issorted([r.s[end, titer] for r in runs])
        if field != :μ_max
            @test issorted([argmax(r.s[:, cells]) for r in runs], rev = true)
        end
    end

    # a larger lactate yield lowers the final titer -
    lac_values = advanced_constant("yields-plot", "lac_values")
    @test issorted(lac_values)
    @test issorted([last(changed_run(:Y_lac_glc, v)).s[end, titer] for v in lac_values], rev = true)

    # the largest biomass yield on glucose lowers the final titer: the pump never starts, and glutamine runs out -
    cell_values = advanced_constant("yields-plot", "cell_values")
    @test build(; policy...).Y_X_glc in cell_values
    (q, r_yield) = changed_run(:Y_X_glc, maximum(cell_values))
    @test isempty(q.switch_times)
    @test minimum(r_yield.s[:, glutamine]) < q.K_gln
    @test r_yield.s[end, titer] < baseline.s[end, titer]
end

@meeting "L15d" begin
    @testset "L15d bioreactor model" begin
        Base.invokelatest(check_l15d_advanced)
    end
end
