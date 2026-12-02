# L15d: the supplied helpers of the LegS model.
#
# This file is supplied: you do not change it. It scales the data to the range [0, 1], lays out the
# input rows of the LegS model, and forecasts a run after a warm-up on its first measurements.
module L15dUtility

import VLDataScienceMachineLearningPackage # the course package; we call MyMimoLegSHippoModel by its full name

# the functions that the notebook calls -
export scale_columns, unscale_columns, inputrows, forecastrun;

"""
    scale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64}) -> Matrix{Float64}

Scale each column of `M` so that `lower[j]` maps to `0` and `upper[j]` maps to `1`. Entry `(k, j)`
becomes `(M[k, j] − lower[j]) / (upper[j] − lower[j])`. A column whose two bounds are equal becomes
zero. In a column with `upper[j] > lower[j]`, a value below `lower[j]` scales below `0`, and a value
above `upper[j]` scales above `1`.

### Arguments
- `M::AbstractMatrix{<:Real}`: the values to scale, one column per entry: the measurements of a run, one row per saved time, or a feed policy as a matrix with one row.
- `lower::Vector{Float64}`: the lower bound of each column, one entry per column of `M`.
- `upper::Vector{Float64}`: the upper bound of each column, one entry per column of `M`.

### Returns
The scaled matrix, the same size as `M`.

### Example
```julia
s_scaled = scale_columns(corrupted[i], lower, upper); # the scaled noise-corrupted measurements of run i
```
"""
function scale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64})::Matrix{Float64}

    # initialize -
    (number_of_rows, number_of_columns) = size(M); # the size of M
    scaled = zeros(number_of_rows, number_of_columns); # the scaled matrix, filled below

    # each column: subtract its lower bound, and divide by its range -
    for j ∈ 1:number_of_columns # each column
        width = upper[j] - lower[j]; # the range of column j
        if width > 0.0 # a column with a range; a column without one stays zero
            for k ∈ 1:number_of_rows # each row
                scaled[k, j] = (M[k, j] - lower[j]) / width; # entry (k, j) as a fraction of the range of column j
            end
        end
    end

    # return -
    return scaled;
end

"""
    unscale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64}) -> Matrix{Float64}

Undo the scaling of the `scale_columns(...)` function, and convert each column of `M` back to its
units. Entry `(k, j)` becomes `lower[j] + M[k, j] ⋅ (upper[j] − lower[j])`.

### Arguments
- `M::AbstractMatrix{<:Real}`: the scaled values, one row per saved time and one column per entry.
- `lower::Vector{Float64}`: the lower bound of each column, the same bounds that scaled the values.
- `upper::Vector{Float64}`: the upper bound of each column, the same bounds that scaled the values.

### Returns
The matrix in its units, the same size as `M`.

### Example
```julia
forecast = unscale_columns(ŝ, lower, upper); # the forecasts of a run in their units
```
"""
function unscale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64})::Matrix{Float64}

    # initialize -
    (number_of_rows, number_of_columns) = size(M); # the size of M
    unscaled = zeros(number_of_rows, number_of_columns); # the matrix in its own units, filled below

    # each column: multiply by its range, and add its lower bound -
    for j ∈ 1:number_of_columns # each column
        for k ∈ 1:number_of_rows # each row
            unscaled[k, j] = lower[j] + M[k, j] * (upper[j] - lower[j]); # entry (k, j) in its units
        end
    end

    # return -
    return unscaled;
end

"""
    inputrows(s::Matrix{Float64}, policy::Vector{Float64}, pump::Vector{Float64}) -> Matrix{Float64}

Lay out the input rows of the LegS model for one run. Row `k` is the input at step `k`:

    [s[k, :]; policy; pump[k]; pump[k] ⋅ policy[1]]

the scaled state at step `k`, the scaled feed policy, the fraction of the next step during which
the pump runs, and that fraction times the scaled feed rate.

### Arguments
- `s::Matrix{Float64}`: the scaled states of the run, one row per saved time.
- `policy::Vector{Float64}`: the scaled feed policy `[F_max, Glc_min, Glc_max]` of the run.
- `pump::Vector{Float64}`: the pump fraction of each step, with one entry fewer than `s` has rows.

### Returns
The matrix `U` of the inputs, with one row per step, `size(s, 1) − 1` rows, and one column per input
channel, `size(s, 2) + length(policy) + 2` columns. The last saved time has no row, because no step
follows it.

### Example
```julia
U = inputrows(s_scaled[i], policy_scaled[i], runs[i].pump); # the inputs of run i, one row per step
```
"""
function inputrows(s::Matrix{Float64}, policy::Vector{Float64}, pump::Vector{Float64})::Matrix{Float64}

    # initialize -
    number_of_steps = size(s, 1) - 1; # one input row per step
    number_of_states = size(s, 2); # the entries of the state
    number_of_policy = length(policy); # the entries of the feed policy
    number_of_pump_channels = 2; # the pump fraction, and the pump fraction times the scaled feed rate
    number_of_inputs = number_of_states + number_of_policy + number_of_pump_channels; # the input channels
    pump_column = number_of_states + number_of_policy + 1; # the column of the pump fraction
    feed_column = pump_column + 1; # the column of the pump fraction times the scaled feed rate
    U = zeros(number_of_steps, number_of_inputs); # the input rows, filled below

    # row k: the state, the policy, the pump fraction, and the pump fraction times the feed rate -
    for k ∈ 1:number_of_steps # each step
        for i ∈ 1:number_of_states # each entry of the state
            U[k, i] = s[k, i]; # the first columns hold the state at step k
        end
        for i ∈ 1:number_of_policy # each number of the feed policy
            U[k, number_of_states + i] = policy[i]; # the next columns hold the feed policy, the same at every step
        end
        U[k, pump_column] = pump[k]; # the pump fraction of the step
        U[k, feed_column] = pump[k] * policy[1]; # the pump fraction times the scaled feed rate
    end

    # return -
    return U;
end

"""
    forecastrun(model::VLDataScienceMachineLearningPackage.MyMimoLegSHippoModel, s::Matrix{Float64},
        policy::Vector{Float64}, pump::Vector{Float64}, m::Int64) -> Matrix{Float64}

Forecast one run with the LegS model after a warm-up. For the steps `k = 1, …, m`, the input holds the
scaled noise-corrupted measurement `s[k, :]`, so that the hidden state warms up on measured data. From
step `m` on, the output matrix `C` forecasts the next state, and each later input holds that forecast in
place of the measurement. The feed policy and the pump fractions are known inputs at every step.

### Arguments
- `model`: the LegS model, with its discrete matrices `Ā` and `B̄`, its output matrix `C` fit, and
  its hidden state `x₀` before the first step.
- `s::Matrix{Float64}`: the scaled noise-corrupted measurements of the run, one row per saved time. Only rows `1` to `m` are used.
- `policy::Vector{Float64}`: the scaled feed policy of the run.
- `pump::Vector{Float64}`: the pump fraction of each step, with one entry fewer than `s` has rows.
- `m::Int64`: the step of the last measurement that the model sees, from `1` to `size(s, 1) − 1`.

### Returns
The scaled forecasts of the steps `m + 1` to `T`, where `T = size(s, 1)`: a matrix with `T − m` rows.
Row `r` holds the forecast of step `m + r`.

### Errors
Throws an `ArgumentError` if `m` is not between `1` and `size(s, 1) − 1`.

### Example
```julia
ŝ = forecastrun(model, s_scaled[i], policy_scaled[i], runs[i].pump, m); # the scaled forecasts of run i after the warm-up
```
"""
function forecastrun(model::VLDataScienceMachineLearningPackage.MyMimoLegSHippoModel, s::Matrix{Float64},
    policy::Vector{Float64}, pump::Vector{Float64}, m::Int64)::Matrix{Float64}

    # the warm-up must start from a measurement and leave at least one step to forecast -
    T = size(s, 1); # the number of saved times of the run
    if (m < 1) || (m > T - 1) # no measurement to start from, or no step left to forecast
        throw(ArgumentError("m must be between 1 and size(s, 1) - 1: the warm-up must end before the last saved time of the run"));
    end

    # initialize -
    number_of_states = size(s, 2); # the entries of the state
    number_of_policy = length(policy); # the entries of the feed policy
    number_of_pump_channels = 2; # the pump fraction, and the pump fraction times the scaled feed rate
    number_of_inputs = number_of_states + number_of_policy + number_of_pump_channels; # the input channels
    pump_column = number_of_states + number_of_policy + 1; # the entry of the pump fraction
    feed_column = pump_column + 1; # the entry of the pump fraction times the scaled feed rate
    forecast = zeros(T - m, number_of_states); # row r holds the forecast of step m + r, filled below
    hidden = copy(model.x₀); # the hidden state before the first step
    u = zeros(number_of_inputs); # the input at one step, laid out as in inputrows

    # each step: the input, the hidden state, and, from step m on, the forecast of the next step -
    for k ∈ 1:(T - 1) # each step
        for i ∈ 1:number_of_states # each entry of the state
            if k <= m # the warm-up: the input holds the measurement of step k
                u[i] = s[k, i]; # entry i of the measurement
            else # after the warm-up: the input holds the forecast of step k, fed back
                u[i] = forecast[k - m, i]; # entry i of the forecast of step k, which row k - m holds
            end
        end
        for i ∈ 1:number_of_policy # each number of the feed policy
            u[number_of_states + i] = policy[i]; # the feed policy, the same at every step
        end
        u[pump_column] = pump[k]; # the pump fraction of the step
        u[feed_column] = pump[k] * policy[1]; # the pump fraction times the scaled feed rate
        hidden = model.Ā * hidden + model.B̄ * u; # the hidden state at step k: x_k = Ā x_(k-1) + B̄ u_k
        if k >= m # from step m on: forecast step k + 1
            forecast[k + 1 - m, :] = model.C * hidden; # row k + 1 - m holds the forecast of step k + 1: C x_k
        end
    end

    # return -
    return forecast;
end

end # module
