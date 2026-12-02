# L15d: the supplied helpers of the emulator.
#
# This file is supplied: you do not change it. It scales the data to the range [0, 1], lays out the
# input rows of the emulator, and runs the emulator on its own predictions.
module L15dUtility

import VLDataScienceMachineLearningPackage # the course package; we call MyMimoLegSHippoModel by its full name

# the functions that the notebook calls -
export scale_columns, unscale_columns, inputrows, emulate;

"""
    scale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64}) -> Matrix{Float64}

Scale each column of `M` so that `lower[j]` maps to `0` and `upper[j]` maps to `1`. Entry `(k, j)`
becomes `(M[k, j] − lower[j]) / (upper[j] − lower[j])`. A column whose two bounds are equal becomes
zero.

### Example
```julia
x_scaled = scale_columns(run.x, lower, upper);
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
                scaled[k, j] = (M[k, j] - lower[j]) / width;
            end
        end
    end

    # return -
    return scaled;
end

"""
    unscale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64}) -> Matrix{Float64}

Undo [`scale_columns`](@ref): entry `(k, j)` becomes `lower[j] + M[k, j] ⋅ (upper[j] − lower[j])`.
"""
function unscale_columns(M::AbstractMatrix{<:Real}, lower::Vector{Float64}, upper::Vector{Float64})::Matrix{Float64}

    # initialize -
    (number_of_rows, number_of_columns) = size(M); # the size of M
    unscaled = zeros(number_of_rows, number_of_columns); # the matrix in its own units, filled below

    # each column: multiply by its range, and add its lower bound -
    for j ∈ 1:number_of_columns # each column
        for k ∈ 1:number_of_rows # each row
            unscaled[k, j] = lower[j] + M[k, j] * (upper[j] - lower[j]);
        end
    end

    # return -
    return unscaled;
end

"""
    inputrows(x::Matrix{Float64}, policy::Vector{Float64}, pump::Vector{Float64}) -> Matrix{Float64}

Lay out the input rows of the emulator for one run. Row `k` is the input at step `k`:

    [x[k, :]; policy; pump[k]; pump[k] ⋅ policy[1]]

the scaled state at step `k`, the scaled feed policy, the fraction of the next step during which
the pump runs, and that fraction times the scaled feed rate.

### Arguments
- `x::Matrix{Float64}`: the scaled states of the run, one row per saved time.
- `policy::Vector{Float64}`: the scaled feed policy `[F_max, Glc_min, Glc_max]` of the run.
- `pump::Vector{Float64}`: the pump fraction of each step, with one entry fewer than `x` has rows.

### Returns
A matrix with one row for each step, `size(x, 1) − 1` rows, and
`size(x, 2) + length(policy) + 2` columns.
"""
function inputrows(x::Matrix{Float64}, policy::Vector{Float64}, pump::Vector{Float64})::Matrix{Float64}

    # initialize -
    number_of_steps = size(x, 1) - 1; # one input row per step
    number_of_states = size(x, 2); # the entries of the state
    number_of_policy = length(policy); # the entries of the feed policy
    U = zeros(number_of_steps, number_of_states + number_of_policy + 2); # the input rows, filled below

    # row k: the state, the policy, the pump fraction, and the pump fraction times the feed rate -
    for k ∈ 1:number_of_steps # each step
        for i ∈ 1:number_of_states # the state at step k
            U[k, i] = x[k, i];
        end
        for i ∈ 1:number_of_policy # the feed policy
            U[k, number_of_states + i] = policy[i];
        end
        U[k, number_of_states + number_of_policy + 1] = pump[k]; # the pump fraction of the step
        U[k, number_of_states + number_of_policy + 2] = pump[k] * policy[1]; # times the scaled feed rate
    end

    # return -
    return U;
end

"""
    emulate(model::VLDataScienceMachineLearningPackage.MyMimoLegSHippoModel, x_start::Vector{Float64},
        policy::Vector{Float64}, pump::Vector{Float64}) -> Matrix{Float64}

Run the emulator on its own predictions. Starting from the scaled state `x_start`, each step builds
the input row from the predicted state, steps the hidden state with `Ā` and `B̄`, and predicts the
next state with the output matrix `C`. Only the starting state comes from the run. The feed policy and
the pump fractions are known inputs.

### Arguments
- `model`: the emulator, with its output matrix `C` fit.
- `x_start::Vector{Float64}`: the scaled state at the start of the run.
- `policy::Vector{Float64}`: the scaled feed policy of the run.
- `pump::Vector{Float64}`: the pump fraction of each step.

### Returns
The predicted scaled states, one row per time: `length(pump) + 1` rows. Row 1 is `x_start`.
"""
function emulate(model::VLDataScienceMachineLearningPackage.MyMimoLegSHippoModel, x_start::Vector{Float64},
    policy::Vector{Float64}, pump::Vector{Float64})::Matrix{Float64}

    # initialize -
    number_of_steps = length(pump); # the number of steps of the run
    number_of_states = length(x_start); # the entries of the state
    number_of_policy = length(policy); # the entries of the feed policy
    predicted = zeros(number_of_steps + 1, number_of_states); # the predicted states, filled below
    predicted[1, :] = x_start; # the run starts from its own state
    hidden = copy(model.x₀); # the hidden state before the first step
    u = zeros(number_of_states + number_of_policy + 2); # the input at one step, laid out as in inputrows

    # each step: the input from the prediction, the hidden state, and the next prediction -
    for k ∈ 1:number_of_steps # each step
        for i ∈ 1:number_of_states # the predicted state at step k, in place of the simulated one
            u[i] = predicted[k, i];
        end
        for i ∈ 1:number_of_policy # the feed policy
            u[number_of_states + i] = policy[i];
        end
        u[number_of_states + number_of_policy + 1] = pump[k]; # the pump fraction of the step
        u[number_of_states + number_of_policy + 2] = pump[k] * policy[1]; # times the scaled feed rate
        hidden = model.Ā * hidden + model.B̄ * u; # the next hidden state
        predicted[k + 1, :] = model.C * hidden; # the predicted state at step k + 1
    end

    # return -
    return predicted;
end

end # module
