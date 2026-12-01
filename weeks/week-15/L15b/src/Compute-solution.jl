# L15b: the library solve, explicit Euler, RK4, and a fixed-step loop.
#
# Two functions are written out for you, with a comment on each step: mysolve(...), which calls the
# library solver (Task 1), and the RK4 version of mystep(...) (Task 3). Read them.
#
# You complete the TODOs in the Euler version of mystep(...) and in myintegrate(...) (Task 2). Each
# TODO says what to write, and the Hint under it gives the syntax to use. The reference
# implementation, with every TODO answered, is src/Compute-solution.jl.
#
# After you change this file, save it and rerun the setup cell of the notebook. The notebook calls
# each function by its full name, for example L15bMethods.mysolve(...), so the rerun picks up your
# changes.
module L15bMethods

# the method tags of the course package. Julia picks a method of mystep by the type of the tag -
using VLDataScienceMachineLearningPackage: ExplicitEulerMethod # the tag of explicit Euler
using VLDataScienceMachineLearningPackage: RungeKutta4Method # the tag of classical fourth-order Runge-Kutta
using VLDataScienceMachineLearningPackage: AbstractFixedStepAlgorithm # the type that both tags belong to
using VLDataScienceMachineLearningPackage: evaluations_per_step # the number of calls of f! in one step of a method
import OrdinaryDiffEq # the library solver; we call ODEProblem, Tsit5, and solve by their full names

# the three functions that the notebook calls -
export mysolve, mystep, myintegrate;

"""
    mysolve(f!::Function, x₀::Vector{Float64}, p; t_start::Float64, t_final::Float64,
        stops::Vector{Float64}, Δt_save::Float64, reltol::Float64, abstol::Float64) -> NamedTuple

Solve `dx/dt = f(x, p, t)` from `t_start` to `t_final` with the `Tsit5` method of the
OrdinaryDiffEq package, and save the state every `Δt_save`.

This function is written out for you. Read it one step at a time: the comment above each step says
what the step does and why.

### What the library solver does
The solver starts from `x₀` at `t_start` and takes steps forward in time. It picks the size of each
step itself, so that the estimated error of each step stays below the tolerances. Where the
solution changes slowly, the steps grow long. Each time in `stops` makes the solver end a step
exactly at that time.

### Arguments
- `f!::Function`: the right-hand side, called as `f!(dx, x, p, t)`. It stores the rate of change of
  each entry of the state in `dx`.
- `x₀::Vector{Float64}`: the state at `t_start`.
- `p`: the parameters, which the solver passes to `f!` as its third argument.
- `t_start::Float64`, `t_final::Float64`: the first and the last time. `t_final` must be larger.
- `stops::Vector{Float64}`: the times at which a step must end, such as the edges of a pulse. Each
  stop lies between `t_start` and `t_final`.
- `Δt_save::Float64`: the time between saved states. `(t_final − t_start)/Δt_save` must be a whole
  number.
- `reltol::Float64`, `abstol::Float64`: the largest error allowed in each step, relative to each
  entry of the state (`reltol`), and in the units of the state (`abstol`).

### Returns
The named tuple `(t = t, x = x, evaluations = evaluations)`:
- `t::Vector{Float64}`: the saved times `t_start`, `t_start + Δt_save`, …, `t_final`.
- `x::Matrix{Float64}`: the saved states, one column per saved time, of size
  `length(x₀) × length(t)`. Column `k` is the state at `t[k]`, so `x[i, :]` is entry `i` of the
  state at every saved time.
- `evaluations::Int64`: the number of calls of `f!` that the solver made.

### Errors
Throws an `ErrorException` if the solver stops before `t_final`. The vector `x₀` is not changed.

### Steps
1. List the times at which to save the state.
2. Describe the problem for the solver.
3. Solve the problem with `Tsit5`.
4. Stop with an error if the solver did not reach `t_final`.
5. Copy the saved times and states into `t` and `x`.
6. Return the times, the states, and the number of calls of `f!`.

### Example
```julia
run = L15bMethods.mysolve(balances!, x₀, model; t_start = 0.0, t_final = 240.0,
    stops = [40.0, 52.0], Δt_save = 1.0, reltol = 1e-8, abstol = 1e-12);
run.x[:, end] # the state at 240 min
```
"""
function mysolve(f!::Function, x₀::Vector{Float64}, p; t_start::Float64, t_final::Float64,
    stops::Vector{Float64}, Δt_save::Float64, reltol::Float64, abstol::Float64)::NamedTuple

    # Step 1: list the times at which to save the state.
    # The solver picks its own step sizes, so its steps do not land on even times such as 1, 2, and
    # 3 min. We give it the times at which we want the state instead: t_start, t_start + Δt_save,
    # and so on up to t_final. The solver fills in the state at each of these times from the steps
    # around it.
    number_of_saves = round(Int, (t_final - t_start) / Δt_save); # the number of save steps from t_start to t_final
    save_times = zeros(number_of_saves + 1); # one time per save step, plus t_start, filled below
    for k ∈ 1:(number_of_saves + 1) # each save time
        save_times[k] = t_start + (k - 1) * Δt_save; # the first save time is t_start
    end
    save_times[end] = t_final; # the last save time is exactly t_final, even after round-off in the sum above

    # Step 2: describe the problem.
    # An ODEProblem holds what the solver needs to know about dx/dt = f(x, p, t). Its four arguments are:
    #   f!                  the function that computes the rates of change
    #   copy(x₀)            the starting state. We pass a copy, so the solver cannot change our x₀
    #   (t_start, t_final)  the time span, as a pair of numbers
    #   p                   the parameters. The solver passes p to f! each time it calls f!
    problem = OrdinaryDiffEq.ODEProblem(f!, copy(x₀), (t_start, t_final), p); # the problem, ready for the solver

    # Step 3: solve the problem with the Tsit5 method.
    # Tsit5 is a Runge-Kutta method, like RK4, with an error estimate for each step. When the error
    # of a step is too large, the solver throws that step away and tries a shorter one. When the error
    # is small, it keeps the step and tries a longer one next. The settings after the semicolon are:
    #   tstops = stops       the times at which a step must end. We pass the pulse edges, where the
    #                        inducer jumps, so that no step runs across a jump
    #   saveat = save_times  the times at which to save the state, from Step 1
    #   reltol, abstol       how much error each step may make: relative to the size of each
    #                        concentration (reltol), and in nmol/gDW for a concentration near zero (abstol)
    solution = OrdinaryDiffEq.solve(problem, OrdinaryDiffEq.Tsit5(); tstops = stops, saveat = save_times,
        reltol = reltol, abstol = abstol); # the solution at the save times

    # Step 4: check that the solver reached t_final.
    # solution.retcode says how the solve ended. Success means that the solver reached t_final. Any
    # other code means that it stopped early, for example because its steps became too small.
    if solution.retcode != OrdinaryDiffEq.ReturnCode.Success # the solver stopped before t_final
        error("the ODE solver stopped early");
    end

    # Step 5: copy the saved times and states into t and x.
    # solution.t is the list of saved times. solution.u is the list of saved states: solution.u[k]
    # is the state vector at the time solution.t[k]. We copy each state into one column of the
    # matrix x. The fixed-step loop of Task 2 stores its states the same way.
    number_of_times = length(solution.t); # the number of saved times
    number_of_states = length(x₀); # the number of entries of the state: the mRNAs, then the proteins
    t = zeros(number_of_times); # the saved times, filled below
    x = zeros(number_of_states, number_of_times); # the saved states, one column per saved time, filled below
    for k ∈ 1:number_of_times # each saved time
        t[k] = solution.t[k]; # the k-th saved time
        x[:, k] = solution.u[k]; # the state at that time, copied into column k
    end

    # Step 6: return the times, the states, and the number of rate evaluations.
    # solution.stats.nf counts the calls of f! that the solver made, including the calls for the
    # steps that it threw away. Task 3 compares this count with the fixed-step methods.
    return (t = t, x = x, evaluations = solution.stats.nf);
end

"""
    mystep(algorithm::ExplicitEulerMethod, f!::Function, x::Vector{Float64}, p, t::Float64, Δt::Float64) -> Vector{Float64}

Take one explicit Euler step of `dx/dt = f(x, p, t)` from the state `x` at the time `t`.

### The method
Explicit Euler moves along the slope at the start of the step for the whole step. The slope is
the rate vector `k₁` that `f!` computes at the state `x` and the time `t`. The next state is the
current state plus the step size times that slope.

### Arguments
- `algorithm::ExplicitEulerMethod`: the method tag. Julia runs this method of `mystep` when the
  tag is `ExplicitEulerMethod()`.
- `f!::Function`: the right-hand side, called as `f!(dx, x, p, t)`. It stores the rate of change of
  each entry of the state in `dx`.
- `x::Vector{Float64}`: the state at the start of the step.
- `p`: the parameters, passed to `f!` unchanged.
- `t::Float64`: the time at the start of the step.
- `Δt::Float64`: the step size.

### Returns
The state at `t + Δt`, a new vector with the same length as `x`. The vector `x` is not changed.

### Steps
1. Compute the slope `k₁` at the start of the step (TODO).
2. Return the state after one step along `k₁` (TODO).

### Example
On the test equation `dx/dt = λx` with `λ = -0.5`, the state `x = [1.0]`, and the step
`Δt = 0.1`, the slope is `k₁ = [-0.5]`, and the step returns `[0.95]`.
"""
function mystep(algorithm::ExplicitEulerMethod, f!::Function, x::Vector{Float64}, p, t::Float64, Δt::Float64)::Vector{Float64}

    # Step 1: the slope k₁ at the start of the step. f! stores the rates in its first argument -
    k₁ = zeros(length(x)); # the slope at the start of the step, filled by f!
    # TODO: call f! so that it stores the rates at the state x and the time t in k₁.
    # Hint: f! takes its arguments in the order (dx, x, p, t), and it returns nothing.
    f!(k₁, x, p, t); # the rates at the start of the step

    # Step 2: move along that slope for the whole step -
    # TODO: replace the error(...) line at the end of the function with a return of the next state.
    # Hint: the next state is x plus Δt times k₁. Julia adds two vectors with +, and multiplies a vector by a number with *.
    return x + Δt * k₁;
end

"""
    mystep(algorithm::RungeKutta4Method, f!::Function, x::Vector{Float64}, p, t::Float64, Δt::Float64) -> Vector{Float64}

Take one step of the classical fourth-order Runge–Kutta method (RK4) of `dx/dt = f(x, p, t)` from
the state `x` at the time `t`.

This method is written out for you. Your loop in `myintegrate` runs it without changes.

### The method
RK4 evaluates the slope four times in each step:
- `k₁` at the start of the step: the state `x` and the time `t`.
- `k₂` at the midpoint time `t + Δt/2`, at the trial state half a step from `x` along `k₁`.
- `k₃` at the midpoint time again, at the trial state half a step from `x` along `k₂`.
- `k₄` at the end time `t + Δt`, at the trial state a whole step from `x` along `k₃`.

The next state is a whole step from `x` along the weighted average of the four slopes. The weights
of `k₁`, `k₂`, `k₃`, and `k₄` are 1, 2, 2, and 1, and the average divides their weighted sum by 6.

### Arguments
- `algorithm::RungeKutta4Method`: the method tag. Julia runs this method of `mystep` when the tag
  is `RungeKutta4Method()`.
- `f!::Function`: the right-hand side, called as `f!(dx, x, p, t)`. It stores the rate of change of
  each entry of the state in `dx`.
- `x::Vector{Float64}`: the state at the start of the step.
- `p`: the parameters, passed to `f!` unchanged.
- `t::Float64`: the time at the start of the step.
- `Δt::Float64`: the step size.

### Returns
The state at `t + Δt`, a new vector with the same length as `x`. The vector `x` is not changed.

### Steps
1. Compute `k₁` at the start of the step.
2. Compute `k₂` at the midpoint, from half a step along `k₁`.
3. Compute `k₃` at the midpoint, from half a step along `k₂`.
4. Compute `k₄` at the end of the step, from a whole step along `k₃`.
5. Return the state after one step along the weighted average of the slopes.

### Example
On the test equation `dx/dt = λx` with `λ = -0.5`, the state `x = [1.0]`, and the step
`Δt = 0.1`, the slopes are `k₁ = [-0.5]`, `k₂ = [-0.4875]`, `k₃ = [-0.4878125]`, and
`k₄ = [-0.475609375]`. The step returns `[0.951229427…]`, which matches the exact value
`exp(-0.05) = 0.951229424…` to eight digits.
"""
function mystep(algorithm::RungeKutta4Method, f!::Function, x::Vector{Float64}, p, t::Float64, Δt::Float64)::Vector{Float64}

    # the four slopes, one vector each, filled by f! -
    k₁ = zeros(length(x)); # the slope at the start of the step
    k₂ = zeros(length(x)); # the first slope at the midpoint
    k₃ = zeros(length(x)); # the second slope at the midpoint
    k₄ = zeros(length(x)); # the slope at the end of the step

    # Step 1: k₁ at the start of the step. f! stores the rates in its first argument -
    f!(k₁, x, p, t); # the rates at the state x and the time t

    # Step 2: k₂ at the midpoint time, at the trial state half a step from x along k₁ -
    f!(k₂, x + (Δt / 2) * k₁, p, t + Δt / 2); # the rates at the first midpoint estimate

    # Step 3: k₃ at the midpoint time again, at the trial state half a step from x along k₂ -
    f!(k₃, x + (Δt / 2) * k₂, p, t + Δt / 2); # the rates at the second midpoint estimate

    # Step 4: k₄ at the end time, at the trial state a whole step from x along k₃ -
    f!(k₄, x + Δt * k₃, p, t + Δt); # the rates at the end estimate

    # Step 5: move a whole step along the weighted average of the four slopes. The weights are
    # 1, 2, 2, and 1, and the weighted sum is divided by 6 -
    return x + (Δt / 6) * (k₁ + 2 * k₂ + 2 * k₃ + k₄);
end

"""
    myintegrate(f!::Function, x₀::Vector{Float64}, p; t_start::Float64, t_final::Float64, Δt::Float64,
        algorithm::AbstractFixedStepAlgorithm) -> NamedTuple

Solve `dx/dt = f(x, p, t)` from `t_start` to `t_final` in equal steps of size `Δt`, with one call of
`mystep` per step.

### How the loop works
The grid times are `t_start`, `t_start + Δt`, …, `t_final`. The loop stores `x₀` in column 1 of
`x`. Pass `k` takes one step from the state in column `k`, at the time `t[k]`, and stores the
result in column `k + 1`. Julia picks the method of `mystep` by the type of `algorithm`, so the same
loop runs explicit Euler and RK4.

### Arguments
- `f!::Function`: the right-hand side, called as `f!(dx, x, p, t)`.
- `x₀::Vector{Float64}`: the state at `t_start`.
- `p`: the parameters, passed to `f!` unchanged.
- `t_start::Float64`, `t_final::Float64`: the first and the last time. `t_final` must be larger.
- `Δt::Float64`: the step size. `(t_final − t_start)/Δt` must be a whole number.
- `algorithm::AbstractFixedStepAlgorithm`: the method tag, `ExplicitEulerMethod()` or
  `RungeKutta4Method()`.

### Returns
The named tuple `(t = t, x = x, evaluations = evaluations)`:
- `t::Vector{Float64}`: the grid times. `t[k]` is `t_start + (k − 1)Δt`.
- `x::Matrix{Float64}`: the states, one column per grid time, of size `length(x₀) × length(t)`.
  Column `k` is the state at `t[k]`, so `x[i, :]` is entry `i` of the state at every grid time.
- `evaluations::Int64`: the number of calls of `f!`, which is the number of steps times the calls
  in one step of the method (one for explicit Euler, four for RK4).

### Errors
Throws an `ArgumentError` if `Δt` is not positive, if a time bound is not finite, if `t_final` is
not larger than `t_start`, or if the span is not a whole number of steps. The vector `x₀` is not
changed.

### Steps
1. Check the arguments (supplied).
2. Make `t` and `x`, and store the starting time and state (TODO).
3. Take the steps (TODO).
4. Return the times, the states, and the number of calls of `f!` (TODO).

### Example
```julia
run = L15bMethods.myintegrate(balances!, x₀, model; t_start = 0.0, t_final = 120.0, Δt = 1.0,
    algorithm = ExplicitEulerMethod());
run.x[:, end] # the Euler state at 120 min
```
"""
function myintegrate(f!::Function, x₀::Vector{Float64}, p; t_start::Float64, t_final::Float64, Δt::Float64,
    algorithm::AbstractFixedStepAlgorithm)::NamedTuple

    # Step 1: check the arguments (supplied) -
    # the step size must be a positive number -
    if isfinite(Δt) == false || Δt <= 0.0
        throw(ArgumentError("the step size Δt must be finite and positive"));
    end

    # the time bounds must be finite numbers -
    if isfinite(t_start) == false || isfinite(t_final) == false
        throw(ArgumentError("the time bounds t_start and t_final must be finite"));
    end

    # the run must move forward in time -
    if t_final <= t_start
        throw(ArgumentError("t_final must be larger than t_start"));
    end

    # the step must divide the span into a whole number of steps, at least one -
    steps_real = (t_final - t_start) / Δt; # the number of steps, as a real number
    nearest_step_count = round(steps_real); # the nearest whole number of steps
    if nearest_step_count < 1 || abs(steps_real - nearest_step_count) > 1e-9
        throw(ArgumentError("(t_final − t_start)/Δt must be a positive whole number of steps"));
    end

    # the number of steps must fit in an integer -
    if nearest_step_count >= typemax(Int)
        throw(ArgumentError("the step size Δt is too small for this span"));
    end
    number_of_steps = Int(nearest_step_count); # the number of steps
    number_of_states = length(x₀); # the number of entries of the state

    # Step 2: make the times and the states, and store the starting time and state -
    # TODO: make t, a vector of zeros with one entry per grid time, and x, a matrix of zeros with one row per entry of the state and one column per grid time. Then store t_start in t[1], and x₀ in column 1 of x.
    # Hint: the grid has number_of_steps + 1 times. The assignment x[:, 1] = x₀ copies x₀ into column 1.
    t = zeros(number_of_steps + 1); # the grid times, filled below
    x = zeros(number_of_states, number_of_steps + 1); # the states, one column per grid time, filled below
    t[1] = t_start; # the first grid time
    x[:, 1] = x₀; # the starting state

    # Step 3: take the steps. Each time comes from its index, so rounding errors do not add up -
    # TODO: for k ∈ 1:number_of_steps, store t_start + k * Δt in t[k + 1], and store in column k + 1 of x the state one step after column k.
    # Hint: mystep takes its arguments in the order (algorithm, f!, x, p, t, Δt). Pass column k of x, which is x[:, k], and the time t[k].
    for k ∈ 1:number_of_steps # each step
        t[k + 1] = t_start + k * Δt; # the time at the end of step k
        x[:, k + 1] = mystep(algorithm, f!, x[:, k], p, t[k], Δt); # the state at the end of step k
    end

    # Step 4: return the times, the states, and the number of calls of f! -
    evaluations = number_of_steps * evaluations_per_step(algorithm); # one call per Euler step, four per RK4 step
    # TODO: replace the error(...) line at the end of the function with a return of the named tuple (t = t, x = x, evaluations = evaluations).
    # Hint: a named tuple is written (name = value, ...), with a comma between the entries.
    return (t = t, x = x, evaluations = evaluations);
end

end # module L15bMethods
