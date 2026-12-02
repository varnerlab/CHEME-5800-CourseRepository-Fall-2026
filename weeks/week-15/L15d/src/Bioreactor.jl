# L15d: a fed-batch bioreactor of Chinese hamster ovary (CHO) cells that make a monoclonal antibody.
#
# This file is supplied: you do not change it. It simulates the reactor, so that the notebook has
# runs to fit and test the LegS model on.
#
# The state of the reactor is the vector s = [V, X, Glc, Gln, P, Lac, Amm]:
#   V    the volume of the culture (L)
#   X    the concentration of living cells (gDW/L, grams of dry cell weight per liter)
#   Glc  the glucose concentration (mM), the main source of carbon and energy
#   Gln  the glutamine concentration (mM), the main source of nitrogen
#   P    the antibody concentration, the titer (mg/L)
#   Lac  the lactate concentration (mM), a byproduct made from glucose
#   Amm  the ammonia concentration (mM), a byproduct made from glutamine
#
# A pump adds a feed of concentrated glucose and glutamine. The feed policy has three numbers: the
# pump runs at the rate F_max when glucose falls below Glc_min, and stops when glucose rises above
# Glc_max. The kinetics follow Xing et al. (2010), Biotechnology Progress 26(1):208-219,
# with a larger glucose saturation constant K_glc, so that the growth rate depends on the feed policy.
module L15dBioreactor

import OrdinaryDiffEq # ODEProblem, Tsit5, ContinuousCallback, and CallbackSet; we call them by their full names

# the functions and the type that the notebook calls -
export MyFedBatchParameters, build_parameters, simulate;

"""
    mutable struct MyFedBatchParameters

The parameters of the fed-batch reactor: the kinetic constants, the yields, the feed concentrations,
and the feed policy. The simulation also stores the state of the pump and every time it switched.

### Fields
- `μ_max`: the largest specific growth rate (1/h).
- `K_glc`, `K_gln`: the glucose and glutamine saturation constants of growth (mM).
- `KI_lac`, `KI_amm`: the lactate and ammonia constants of growth inhibition (mM).
- `k_d`: the largest specific death rate (1/h).
- `KD_lac`, `KD_amm`: the lactate and ammonia saturation constants of death (mM).
- `α_P`: the antibody made per gram of new cells (mg/gDW).
- `β_P`: the antibody made per gram of cells per hour, whether or not they grow (mg/gDW/h).
- `Y_X_glc`, `Y_X_gln`: the cells made per mmol of glucose and of glutamine taken up (gDW/mmol).
- `Y_lac_glc`: the lactate made per mmol of glucose taken up (mmol/mmol).
- `Y_amm_gln`: the ammonia made per mmol of glutamine taken up (mmol/mmol).
- `Glc_feed`, `Gln_feed`: the glucose and glutamine concentrations of the feed (mM).
- `F_max`: the feed rate while the pump runs (L/h).
- `Glc_min`: the glucose concentration below which the pump starts (mM).
- `Glc_max`: the glucose concentration above which the pump stops (mM).
- `pump`: `1.0` while the pump runs and `0.0` while it is stopped.
- `switch_times`: the times at which the pump switched during the last simulation (h).
- `switch_states`: the pump state after each switch, `1.0` (started) or `0.0` (stopped).
"""
mutable struct MyFedBatchParameters

    # growth and death -
    μ_max::Float64 # the largest specific growth rate (1/h)
    K_glc::Float64 # the glucose saturation constant of growth (mM)
    K_gln::Float64 # the glutamine saturation constant of growth (mM)
    KI_lac::Float64 # the lactate constant of growth inhibition (mM)
    KI_amm::Float64 # the ammonia constant of growth inhibition (mM)
    k_d::Float64 # the largest specific death rate (1/h)
    KD_lac::Float64 # the lactate saturation constant of death (mM)
    KD_amm::Float64 # the ammonia saturation constant of death (mM)

    # antibody production -
    α_P::Float64 # the antibody made per gram of new cells (mg/gDW)
    β_P::Float64 # the antibody made per gram of cells per hour (mg/gDW/h)

    # yields -
    Y_X_glc::Float64 # the cells made per mmol of glucose (gDW/mmol)
    Y_X_gln::Float64 # the cells made per mmol of glutamine (gDW/mmol)
    Y_lac_glc::Float64 # the lactate made per mmol of glucose (mmol/mmol)
    Y_amm_gln::Float64 # the ammonia made per mmol of glutamine (mmol/mmol)

    # the feed -
    Glc_feed::Float64 # the glucose concentration of the feed (mM)
    Gln_feed::Float64 # the glutamine concentration of the feed (mM)

    # the feed policy -
    F_max::Float64 # the feed rate while the pump runs (L/h)
    Glc_min::Float64 # the pump starts when glucose falls below this concentration (mM)
    Glc_max::Float64 # the pump stops when glucose rises above this concentration (mM)

    # the pump during a simulation -
    pump::Float64 # 1.0 while the pump runs, 0.0 while it is stopped
    switch_times::Vector{Float64} # the times at which the pump switched (h)
    switch_states::Vector{Float64} # the pump state after each switch

    # empty constructor: new() makes parameters with no fields set; build_parameters(...) fills them in -
    function MyFedBatchParameters()
        return new();
    end
end

"""
    build_parameters(; F_max::Float64, Glc_min::Float64, Glc_max::Float64) -> MyFedBatchParameters

Build the parameters of the reactor for one feed policy. The kinetic constants and the yields are
the same for every policy. The pump starts stopped.

### Arguments
- `F_max::Float64`: the feed rate while the pump runs (L/h).
- `Glc_min::Float64`: the pump starts when glucose falls below this concentration (mM).
- `Glc_max::Float64`: the pump stops when glucose rises above this concentration (mM).

### Returns
A `MyFedBatchParameters` with every field set.

### Example
```julia
p = build_parameters(F_max = 0.2, Glc_min = 3.0, Glc_max = 20.0);
```
"""
function build_parameters(; F_max::Float64, Glc_min::Float64, Glc_max::Float64)::MyFedBatchParameters

    # make an empty set of parameters -
    p = MyFedBatchParameters();

    # growth and death (Xing et al. 2010, with a larger K_glc) -
    p.μ_max = 0.029; # the largest specific growth rate (1/h)
    p.K_glc = 5.0; # the glucose saturation constant of growth (mM)
    p.K_gln = 0.05; # the glutamine saturation constant of growth (mM)
    p.KI_lac = 43.0; # the lactate constant of growth inhibition (mM)
    p.KI_amm = 6.5; # the ammonia constant of growth inhibition (mM)
    p.k_d = 0.016; # the largest specific death rate (1/h)
    p.KD_lac = 45.8; # the lactate saturation constant of death (mM)
    p.KD_amm = 6.5; # the ammonia saturation constant of death (mM)

    # antibody production -
    p.α_P = 100.0; # the antibody made per gram of new cells (mg/gDW)
    p.β_P = 5.0; # the antibody made per gram of cells per hour (mg/gDW/h)

    # yields -
    p.Y_X_glc = 0.070; # the cells made per mmol of glucose (gDW/mmol)
    p.Y_X_gln = 0.210; # the cells made per mmol of glutamine (gDW/mmol)
    p.Y_lac_glc = 1.23; # the lactate made per mmol of glucose (mmol/mmol)
    p.Y_amm_gln = 0.67; # the ammonia made per mmol of glutamine (mmol/mmol)

    # the feed -
    p.Glc_feed = 500.0; # the glucose concentration of the feed (mM)
    p.Gln_feed = 167.0; # the glutamine concentration of the feed (mM)

    # the feed policy -
    p.F_max = F_max; # the feed rate while the pump runs (L/h)
    p.Glc_min = Glc_min; # the pump starts below this glucose concentration (mM)
    p.Glc_max = Glc_max; # the pump stops above this glucose concentration (mM)

    # the pump starts stopped, with no switches -
    p.pump = 0.0; # stopped
    p.switch_times = Float64[]; # no switches yet
    p.switch_states = Float64[]; # no switches yet

    # return -
    return p;
end

"""
    balances!(ds, s, p::MyFedBatchParameters, t)

The material balances of the reactor, in the form `f!(ds, s, p, t)` that `ODEProblem` expects. The
pump adds feed at the rate `F = pump ⋅ F_max`, which dilutes every concentration at the rate
`D = F/V`. The cells grow at the specific rate `μ` and die at the specific rate `μ_d`:

    dV/dt   = F
    dX/dt   = (μ − μ_d − D) X
    dGlc/dt = D (Glc_feed − Glc) − (μ / Y_X_glc) X
    dGln/dt = D (Gln_feed − Gln) − (μ / Y_X_gln) X
    dP/dt   = (α_P μ + β_P) X − D P
    dLac/dt = Y_lac_glc (μ / Y_X_glc) X − D Lac
    dAmm/dt = Y_amm_gln (μ / Y_X_gln) X − D Amm

with `μ = μ_max ⋅ Glc/(K_glc + Glc) ⋅ Gln/(K_gln + Gln) ⋅ KI_lac/(KI_lac + Lac) ⋅ KI_amm/(KI_amm + Amm)`
and `μ_d = k_d ⋅ Lac/(KD_lac + Lac) ⋅ Amm/(KD_amm + Amm)`.

### Arguments
- `ds`: the time derivatives of the state, one entry per entry of `s`. The function fills it in.
- `s`: the state `[V, X, Glc, Gln, P, Lac, Amm]` at the time `t`.
- `p::MyFedBatchParameters`: the parameters, with the current state of the pump in `p.pump`.
- `t`: the time (h). The balances do not use it, but the solver passes it.

### Returns
The function returns `nothing`, and writes the derivatives into `ds`.
"""
function balances!(ds, s, p::MyFedBatchParameters, t)

    # the state; negative values of X, Glc, Gln, Lac, and Amm from round-off count as zero -
    V = s[1]; # the volume (L)
    X = max(s[2], 0.0); # the cell concentration (gDW/L)
    Glc = max(s[3], 0.0); # glucose (mM)
    Gln = max(s[4], 0.0); # glutamine (mM)
    P = s[5]; # the antibody titer (mg/L)
    Lac = max(s[6], 0.0); # lactate (mM)
    Amm = max(s[7], 0.0); # ammonia (mM)

    # the feed and the dilution it causes -
    F = p.pump * p.F_max; # the feed rate (L/h)
    D = F / V; # the dilution rate (1/h)

    # the specific rates -
    μ = p.μ_max * (Glc / (p.K_glc + Glc)) * (Gln / (p.K_gln + Gln)) *
        (p.KI_lac / (p.KI_lac + Lac)) * (p.KI_amm / (p.KI_amm + Amm)); # growth (1/h)
    μ_d = p.k_d * (Lac / (p.KD_lac + Lac)) * (Amm / (p.KD_amm + Amm)); # death (1/h)
    q_glc = μ / p.Y_X_glc; # glucose uptake (mmol/gDW/h)
    q_gln = μ / p.Y_X_gln; # glutamine uptake (mmol/gDW/h)
    q_P = p.α_P * μ + p.β_P; # antibody production (mg/gDW/h)

    # the balances -
    ds[1] = F; # volume (L/h)
    ds[2] = (μ - μ_d - D) * X; # cells (gDW/L/h)
    ds[3] = D * (p.Glc_feed - Glc) - q_glc * X; # glucose (mM/h)
    ds[4] = D * (p.Gln_feed - Gln) - q_gln * X; # glutamine (mM/h)
    ds[5] = q_P * X - D * P; # antibody (mg/L/h)
    ds[6] = p.Y_lac_glc * q_glc * X - D * Lac; # lactate (mM/h)
    ds[7] = p.Y_amm_gln * q_gln * X - D * Amm; # ammonia (mM/h)

    # return -
    return nothing;
end

# The pump switches. Each condition function is zero when glucose crosses a threshold. The solver finds
# that time, and then calls the matching switch function, which switches the pump and records the switch.

"""
    pump_start_condition(s, t, integrator) -> Float64

Glucose minus `Glc_min`. This value crosses zero from above when glucose falls below `Glc_min`,
which starts the pump. The solver checks the sign of this value at each step. When the sign changes,
the solver finds the time of the crossing and calls `start_pump!(...)`. The solver passes the state `s`,
the time `t` (h), and the integrator, whose field `integrator.p` holds the parameters.
"""
function pump_start_condition(s, t, integrator)
    return s[3] - integrator.p.Glc_min; # entry 3 of the state is glucose (mM)
end

"""
    pump_stop_condition(s, t, integrator) -> Float64

Glucose minus `Glc_max`. This value crosses zero from below when glucose rises above `Glc_max`,
which stops the pump. The solver checks the sign of this value at each step. When the sign changes,
the solver finds the time of the crossing and calls `stop_pump!(...)`. The solver passes the state `s`,
the time `t` (h), and the integrator, whose field `integrator.p` holds the parameters.
"""
function pump_stop_condition(s, t, integrator)
    return s[3] - integrator.p.Glc_max; # entry 3 of the state is glucose (mM)
end

"""
    start_pump!(integrator) -> Nothing

Start the pump, and record the time of the switch in the parameters `integrator.p`. The solver
calls this function when glucose falls below `Glc_min`. The time of the switch is `integrator.t`.
"""
function start_pump!(integrator)
    integrator.p.pump = 1.0; # the pump runs
    push!(integrator.p.switch_times, integrator.t); # the time of the switch (h)
    push!(integrator.p.switch_states, 1.0); # the pump started
    return nothing;
end

"""
    stop_pump!(integrator) -> Nothing

Stop the pump, and record the time of the switch in the parameters `integrator.p`. The solver
calls this function when glucose rises above `Glc_max`. The time of the switch is `integrator.t`.
"""
function stop_pump!(integrator)
    integrator.p.pump = 0.0; # the pump stops
    push!(integrator.p.switch_times, integrator.t); # the time of the switch (h)
    push!(integrator.p.switch_states, 0.0); # the pump stopped
    return nothing;
end

"""
    has_negative_concentration(s, p, t) -> Bool

Return `true` when a concentration in the state `s` is below `-1e-6`, more negative than round-off.
The solver then rejects the step and tries a smaller one. The arguments `p` (the parameters) and `t` (the time)
are not used, but the solver passes them.
"""
function has_negative_concentration(s, p, t)
    for i ∈ 2:length(s) # each concentration (entry 1 is the volume)
        if s[i] < -1e-6 # negative beyond round-off
            return true; # reject the step
        end
    end
    return false; # every concentration is zero or larger
end

"""
    pump_fractions(p::MyFedBatchParameters, t::Vector{Float64}) -> Vector{Float64}

The fraction of each interval `[t[k], t[k+1]]` during which the pump ran, from the switches that the
last simulation recorded in `p`. The pump is stopped at `t[1]`, unless a switch at `t[1]` starts it.

### Arguments
- `p::MyFedBatchParameters`: the parameters, with the times `p.switch_times` and the pump states
  `p.switch_states` of the switches of the last simulation, in time order.
- `t::Vector{Float64}`: the saved times of the run (h).

### Returns
A vector with `length(t) - 1` entries between `0` and `1`.
"""
function pump_fractions(p::MyFedBatchParameters, t::Vector{Float64})::Vector{Float64}

    # initialize -
    number_of_intervals = length(t) - 1; # the number of intervals of the grid
    fractions = zeros(number_of_intervals); # the fraction of each interval with the pump on

    # each interval: add up the time the pump ran -
    for k ∈ 1:number_of_intervals # each interval
        a = t[k]; # the start of the interval (h)
        b = t[k + 1]; # the end of the interval (h)
        state = 0.0; # the pump state at the start of the run
        segment_start = t[1]; # the start of the current constant stretch of the pump state
        on_time = 0.0; # the time the pump ran inside [a, b] (h)
        for j ∈ 1:length(p.switch_times) # each switch, in time order
            segment_end = p.switch_times[j]; # the current stretch ends at this switch
            if state == 1.0 # the pump ran during this stretch
                on_time = on_time + max(0.0, min(segment_end, b) - max(segment_start, a)); # its overlap with [a, b]
            end
            state = p.switch_states[j]; # the pump state after the switch
            segment_start = segment_end; # the next stretch starts at the switch
        end
        if state == 1.0 # the pump still runs after the last switch
            on_time = on_time + max(0.0, b - max(segment_start, a)); # its overlap with [a, b]
        end
        fractions[k] = on_time / (b - a); # the fraction of the interval
    end

    # return -
    return fractions;
end

"""
    simulate(p::MyFedBatchParameters; s₀::Vector{Float64}, t_final::Float64, Δt_save::Float64) -> NamedTuple

Simulate one run of the reactor from `s₀` at time zero to `t_final`, with the pump switched by the
feed policy in `p`. The state is saved every `Δt_save` hours.

### Arguments
- `p::MyFedBatchParameters`: the parameters and the feed policy, from the `build_parameters(...)` function.
  The simulation resets the pump to stopped and records the switches in `p`.
- `s₀::Vector{Float64}`: the state at time zero, `[V, X, Glc, Gln, P, Lac, Amm]`.
- `t_final::Float64`: the end of the run (h).
- `Δt_save::Float64`: the time between saved states (h); `t_final/Δt_save` must be a whole number.

### Returns
The named tuple `(t = t, s = s, pump = pump)`:
- `t::Vector{Float64}`: the saved times `0, Δt_save, …, t_final` (h).
- `s::Matrix{Float64}`: the saved states, one row per saved time and one column per entry of the state.
- `pump::Vector{Float64}`: the fraction of each interval `[t[k], t[k+1]]` during which the pump ran,
  with `length(t) - 1` entries.

### Errors
Throws an `ArgumentError` if `t_final/Δt_save` is not a whole number of at least `1`. Throws an
error if the solver stops before `t_final`.

### Example
```julia
run = simulate(p; s₀ = [10.0, 0.3, 25.0, 8.0, 0.0, 0.0, 0.0], t_final = 336.0, Δt_save = 1.0);
```
"""
function simulate(p::MyFedBatchParameters; s₀::Vector{Float64}, t_final::Float64, Δt_save::Float64)::NamedTuple

    # initialize -
    number_of_saves = round(Int, t_final / Δt_save); # the number of save steps
    if number_of_saves < 1 || abs(number_of_saves * Δt_save - t_final) > 1e-9 * t_final # the save step must divide the run
        throw(ArgumentError("t_final/Δt_save must be a whole number of at least 1"));
    end
    t = zeros(number_of_saves + 1); # the save times, filled below
    for k ∈ 0:number_of_saves # each save time
        t[k + 1] = k * Δt_save; # built from the index, so rounding errors do not add up
    end
    t[end] = t_final; # the last save time is the end of the run

    # reset the pump: stopped, with no switches -
    p.pump = 0.0; # stopped
    p.switch_times = Float64[]; # no switches yet
    p.switch_states = Float64[]; # no switches yet

    # glucose that starts below Glc_min never falls through it, so the pump starts at time zero -
    if s₀[3] < p.Glc_min
        p.pump = 1.0; # the pump runs
        push!(p.switch_times, 0.0); # the time of the switch (h)
        push!(p.switch_states, 1.0); # the pump started
    end

    # the problem and the two pump switches -
    problem = OrdinaryDiffEq.ODEProblem(balances!, copy(s₀), (0.0, t_final), p); # the balances, the starting state, the span, and the parameters
    # ContinuousCallback(condition, rising, falling) calls rising when the condition rises through zero,
    # and falling when it falls through zero; nothing means "do nothing" in that direction -
    start = OrdinaryDiffEq.ContinuousCallback(pump_start_condition, nothing, start_pump!); # glucose falls below Glc_min: start the pump
    stop = OrdinaryDiffEq.ContinuousCallback(pump_stop_condition, stop_pump!, nothing); # glucose rises above Glc_max: stop the pump
    switches = OrdinaryDiffEq.CallbackSet(start, stop); # both switches

    # solve with the Tsit5 method -
    solution = OrdinaryDiffEq.solve(problem, OrdinaryDiffEq.Tsit5(); # the library solver
        callback = switches, # switch the pump when glucose crosses a threshold
        saveat = t, # save the state at the save times
        reltol = 1e-6, # the error allowed in each step, relative to each entry of the state
        abstol = 1e-8, # the error allowed near zero
        isoutofdomain = has_negative_concentration); # retry a step that makes a concentration negative
    if solution.retcode != OrdinaryDiffEq.ReturnCode.Success # the solver stopped early
        error("the reactor simulation stopped before t_final");
    end

    # the saved states, one row per saved time -
    s = zeros(length(t), length(s₀)); # filled below
    for k ∈ 1:length(t) # each saved time
        state = solution(t[k]); # the state at t[k]: calling the solution at a time returns the state at that time
        for i ∈ 1:length(s₀) # each entry of the state
            s[k, i] = state[i]; # entry i of the state at t[k]
        end
    end

    # the fraction of each interval during which the pump ran -
    pump = pump_fractions(p, t); # one entry per interval [t[k], t[k+1]]

    # return -
    return (t = t, s = s, pump = pump);
end

end # module
