# L15d: the bilinear discretization and the ridge regression fit of the readout.
#
# Students complete the TODOs in src/Compute.jl. The reference implementation, with every TODO
# answered, is src/Compute-solution.jl. Each TODO says what to write, and the Hint under it gives
# the syntax to use.
#
# After you change this file, save it and rerun the setup cell of the notebook. The notebook calls
# each function by its full name, for example L15dEmulator.mydiscretize(...), so the rerun picks
# up your changes.
module L15dEmulator

using LinearAlgebra # I, the identity matrix of any size, and the backslash solve

# the two functions that the notebook calls -
export mydiscretize, myfit;

"""
    mydiscretize(A::Matrix{Float64}, B::Matrix{Float64}, Δt::Float64) -> Tuple{Matrix{Float64}, Matrix{Float64}}

The bilinear discretization of the model `dx/dt = A x + B u` at the step `Δt`. The discrete model
steps `x_k = Ā x_{k-1} + B̄ u_k`, with

    Ā = (I − (Δt/2) A)⁻¹ (I + (Δt/2) A),    B̄ = (I − (Δt/2) A)⁻¹ Δt B

where `I` is the identity matrix of the size of `A`. The function solves linear systems with the
matrix `I − (Δt/2) A`; it does not form its inverse.

### Arguments
- `A::Matrix{Float64}`: the continuous state matrix, `n × n`.
- `B::Matrix{Float64}`: the continuous input matrix, `n × d`.
- `Δt::Float64`: the step, a positive number.

### Returns
The tuple `(Ā, B̄)`: `Ā` is `n × n`, and `B̄` is `n × d`.

### Errors
Throws an `ArgumentError` if `A` is not square, if `B` does not have one row per row of `A`, or if
`Δt` is not positive.

### Steps
1. Check the arguments (supplied).
2. Make the identity matrix of the size of `A` (TODO).
3. Make the matrices `I − (Δt/2) A` and `I + (Δt/2) A` (TODO).
4. Solve for `Ā` and `B̄` (TODO).
5. Return `Ā` and `B̄` (TODO).

### Example
```julia
(Ā, B̄) = L15dEmulator.mydiscretize(A, B, 1.0);
```
"""
function mydiscretize(A::Matrix{Float64}, B::Matrix{Float64}, Δt::Float64)::Tuple{Matrix{Float64}, Matrix{Float64}}

    # Step 1: check the arguments (supplied) -
    # A must be square -
    if size(A, 1) != size(A, 2)
        throw(ArgumentError("A must be a square matrix"));
    end

    # B must have one row per row of A -
    if size(B, 1) != size(A, 1)
        throw(ArgumentError("B must have as many rows as A"));
    end

    # the step must be a positive number -
    if isfinite(Δt) == false || Δt <= 0.0
        throw(ArgumentError("the step Δt must be finite and positive"));
    end

    # Step 2: the identity matrix of the size of A -
    n = size(A, 1); # the number of states
    # TODO: store the n × n identity matrix in identity.
    # Hint: Matrix{Float64}(I, n, n) makes an n × n identity matrix of Float64 numbers.

    # Step 3: the matrices on the left and the right of the bilinear discretization -
    # TODO: store I − (Δt/2) A in left, and I + (Δt/2) A in right.
    # Hint: a number times a matrix is written (Δt / 2) * A, and matrices of the same size add and subtract with + and -.

    # Step 4: solve left ⋅ Ā = right and left ⋅ B̄ = Δt ⋅ B -
    # TODO: store the solution of left ⋅ Ā = right in Ā, and the solution of left ⋅ B̄ = Δt ⋅ B in B̄.
    # Hint: M \ N solves the linear system M ⋅ Z = N for Z, without forming the inverse of M.

    # Step 5: return -
    # TODO: replace the error(...) line at the end of the function with a return of the tuple (Ā, B̄).
    # Hint: a tuple is written with parentheses and a comma, (first, second).
    error("Complete mydiscretize in src/Compute.jl");
end

"""
    myfit(X::Matrix{Float64}, Y::Matrix{Float64}, δ::Float64) -> Matrix{Float64}

The ridge regression fit of the readout `C`. The readout minimizes the sum of the squared errors
`‖y_k − C x_k‖²` over the rows `k`, plus `δ` times the sum of the squared entries of `C`. Its
minimizer solves the linear system

    (XᵀX + δ I) Cᵀ = XᵀY

where `I` is the identity matrix with one row per column of `X`. The function solves that system;
it does not form an inverse.

### Arguments
- `X::Matrix{Float64}`: the hidden states, one row per step: `T × H`.
- `Y::Matrix{Float64}`: the targets, one row per step: `T × d_out`. Row `k` is the output wanted from row `k` of `X`.
- `δ::Float64`: the regularization parameter, zero or larger.

### Returns
The readout `C`, a `d_out × H` matrix.

### Errors
Throws an `ArgumentError` if `X` and `Y` have different numbers of rows, or if `δ` is negative.

### Steps
1. Check the arguments (supplied).
2. Make the matrix `XᵀX + δ I` (TODO).
3. Make the right-hand side `XᵀY` (TODO).
4. Solve for `Cᵀ` (TODO).
5. Return `C`, the transpose of the solution (TODO).

### Example
```julia
C = L15dEmulator.myfit(X, Y, 1e-4);
```
"""
function myfit(X::Matrix{Float64}, Y::Matrix{Float64}, δ::Float64)::Matrix{Float64}

    # Step 1: check the arguments (supplied) -
    # one target row per row of hidden states -
    if size(X, 1) != size(Y, 1)
        throw(ArgumentError("X and Y must have the same number of rows"));
    end

    # the regularization parameter cannot be negative -
    if isfinite(δ) == false || δ < 0.0
        throw(ArgumentError("the regularization parameter δ must be finite and zero or larger"));
    end

    # Step 2: the regularized Gram matrix XᵀX + δ I -
    H = size(X, 2); # the number of hidden states
    # TODO: store XᵀX + δ I in G, where I is the H × H identity matrix.
    # Hint: transpose(X) is the transpose of X, and Matrix{Float64}(I, H, H) is the H × H identity matrix.

    # Step 3: the right-hand side XᵀY -
    # TODO: store XᵀY in R.
    # Hint: R has one row per hidden state and one column per output channel. Check its size with size(R).

    # Step 4: solve G ⋅ Cᵀ = R -
    # TODO: store the solution of G ⋅ Cᵀ = R in Cᵀ.
    # Hint: use the backslash solve, as in mydiscretize.

    # Step 5: return the readout, d_out × H -
    # TODO: replace the error(...) line at the end of the function with a return of C, the transpose of Cᵀ.
    # Hint: Matrix(transpose(M)) makes the transpose of M as a plain matrix.
    error("Complete myfit in src/Compute.jl");
end

end # module
