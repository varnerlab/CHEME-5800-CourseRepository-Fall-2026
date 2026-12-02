# L15d: the bilinear discretization, the zero-order hold, and the ridge regression fit of the output matrix.
#
# Students complete the TODOs in src/Compute.jl. The reference implementation, with every TODO
# answered, is src/Compute-solution.jl. Each TODO says what to write, and the Hint under it gives
# the syntax to use.
#
# After you change this file, save it and rerun the setup cell of the notebook. The notebook calls
# each function by its full name, for example L15dLegS.mydiscretize(...), so the rerun picks
# up your changes.
module L15dLegS

using LinearAlgebra # I, the identity matrix of any size, the backslash solve, and exp, the matrix exponential

# the two functions that the notebook calls -
export mydiscretize, myfit;

"""
    mydiscretize(A::Matrix{Float64}, B::Matrix{Float64}, Δt::Float64, method::Symbol) -> Tuple{Matrix{Float64}, Matrix{Float64}}

Discretize the continuous model `dx/dt = A x + B u` at the step `Δt`, with the bilinear
discretization (`method = :bilinear`) or the zero-order hold (`method = :zoh`). Here `x` is the
hidden state, and `u` is the input. The discrete model steps `x_k = Ā x_{k-1} + B̄ u_k`. The
bilinear discretization gives

    Ā = (I − (Δt/2) A)⁻¹ (I + (Δt/2) A),    B̄ = (I − (Δt/2) A)⁻¹ Δt B

and the zero-order hold gives

    Ā = e^(A Δt),    B̄ = A⁻¹ (e^(A Δt) − I) B

where `I` is the identity matrix of the size of `A`, and `e^(A Δt)` is the matrix exponential. The
function solves linear systems with the matrices `I − (Δt/2) A` and `A`; it does not form their
inverses.

### Arguments
- `A::Matrix{Float64}`: the continuous state matrix, `n × n`. The zero-order hold needs an invertible `A`.
- `B::Matrix{Float64}`: the continuous input matrix, `n × d`.
- `Δt::Float64`: the step, a finite positive number.
- `method::Symbol`: `:bilinear` for the bilinear discretization, or `:zoh` for the zero-order hold.

### Returns
The tuple `(Ā, B̄)`: `Ā` is `n × n`, and `B̄` is `n × d`.

### Errors
Throws an `ArgumentError` if `A` is not square, if `B` does not have one row per row of `A`, if
`Δt` is not a finite positive number, or if `method` is not `:bilinear` or `:zoh`.

### Steps
1. Check the arguments (supplied).
2. Make the identity matrix of the size of `A` (TODO).
3. For the bilinear discretization, make the matrices `I − (Δt/2) A` and `I + (Δt/2) A`, and solve for `Ā` and `B̄` (TODO).
4. For the zero-order hold, compute `Ā` with the matrix exponential, and solve for `B̄` (TODO).
5. Return `Ā` and `B̄` (TODO).

### Example
```julia
(Ā, B̄) = L15dLegS.mydiscretize(A, B, 1.0, :bilinear); # the bilinear discretization
(Ā, B̄) = L15dLegS.mydiscretize(A, B, 1.0, :zoh); # the zero-order hold
```
"""
function mydiscretize(A::Matrix{Float64}, B::Matrix{Float64}, Δt::Float64, method::Symbol)::Tuple{Matrix{Float64}, Matrix{Float64}}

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

    # the method must be one of the two discretizations -
    if (method != :bilinear) && (method != :zoh) # any other symbol
        throw(ArgumentError("the method must be :bilinear or :zoh"));
    end

    # Step 2: the identity matrix of the size of A -
    n = size(A, 1); # the number of states
    # TODO: store the n × n identity matrix in a variable named identity.
    # Hint: Matrix{Float64}(I, n, n) makes an n × n identity matrix of Float64 numbers.

    # Step 3: the bilinear discretization: solve left ⋅ Ā = right and left ⋅ B̄ = Δt ⋅ B -
    if method == :bilinear # the bilinear discretization
        # TODO: store I − (Δt/2) A in a variable named left, where I is your identity matrix from Step 2.
        # Hint: a number times a matrix is written (Δt / 2) * A, and two matrices of the same size subtract with -.

        # TODO: store I + (Δt/2) A in a variable named right.
        # Hint: write it as you wrote left, with + in place of -.

        # TODO: store the solution Ā of left ⋅ Ā = right. To type Ā, type A\bar and then press Tab.
        # Hint: M \ N solves the linear system M ⋅ Z = N for Z, without forming the inverse of M. Multiplying Ā = left⁻¹ ⋅ right on the left by left gives left ⋅ Ā = right.

        # TODO: store the solution B̄ of left ⋅ B̄ = Δt ⋅ B. To type B̄, type B\bar and then press Tab.
        # Hint: put the right-hand side in parentheses, as in M \ (c * N). Julia reads M \ c * N as (M \ c) * N, because \ and * have the same precedence, and that fails with a MethodError.
    end

    # Step 4: the zero-order hold: Ā = e^(A Δt), and solve A ⋅ B̄ = (Ā − I) B -
    if method == :zoh # the zero-order hold
        # TODO: store the matrix exponential e^(A Δt) in Ā.
        # Hint: exp(M) is the matrix exponential of a square matrix M. The dotted exp.(M) takes the exponential of each entry, which is a different matrix.

        # TODO: store the solution B̄ of A ⋅ B̄ = (Ā − I) B, where I is your identity matrix from Step 2.
        # Hint: use the backslash solve, as in Step 3. The right-hand side is the product of the matrix Ā − I and B; put it in parentheses.
    end

    # Step 5: return -
    # TODO: replace the error(...) line at the end of the function with a return of the tuple (Ā, B̄).
    # Hint: a tuple is written with parentheses and a comma, (first, second).
    error("Complete mydiscretize in src/Compute.jl");
end

"""
    myfit(X::Matrix{Float64}, Y::Matrix{Float64}, δ::Float64) -> Matrix{Float64}

Fit the output matrix `C` by ridge regression. The fit chooses the `C` that minimizes the sum of
the squared errors `‖y_k − C x_k‖²` over the rows `k`, plus `δ` times the sum of the squared entries
of `C`. Row `k` of `X` holds the hidden state `x_k`, and row `k` of `Y` holds the output `y_k`. That `C`
solves the linear system

    (XᵀX + δ I) Cᵀ = XᵀY

where `I` is the identity matrix with one row per column of `X`. The function solves that system;
it does not form an inverse.

### Arguments
- `X::Matrix{Float64}`: the hidden states, `T × H`: one row per step, and one column per hidden state.
- `Y::Matrix{Float64}`: the outputs we want, `T × d_out`: one row per step, and one column per output channel. Row `k` is the output we want from row `k` of `X`.
- `δ::Float64`: the regularization parameter, a finite number, zero or larger.

### Returns
The output matrix `C`, a `d_out × H` matrix.

### Errors
Throws an `ArgumentError` if `X` and `Y` have different numbers of rows, or if `δ` is negative or not finite.

### Steps
1. Check the arguments (supplied).
2. Make the matrix `XᵀX + δ I` (TODO).
3. Make the right-hand side `XᵀY` (TODO).
4. Solve for `Cᵀ` (TODO).
5. Return `C`, the transpose of the solution (TODO).

### Example
```julia
C = L15dLegS.myfit(X, Y, 1e-4);
```
"""
function myfit(X::Matrix{Float64}, Y::Matrix{Float64}, δ::Float64)::Matrix{Float64}

    # Step 1: check the arguments (supplied) -
    # one output row per row of hidden states -
    if size(X, 1) != size(Y, 1)
        throw(ArgumentError("X and Y must have the same number of rows"));
    end

    # the regularization parameter cannot be negative -
    if isfinite(δ) == false || δ < 0.0
        throw(ArgumentError("the regularization parameter δ must be finite and zero or larger"));
    end

    # Step 2: the matrix XᵀX + δ I, H × H -
    H = size(X, 2); # the number of hidden states
    # TODO: store XᵀX + δ I in a variable named G, where I is the H × H identity matrix.
    # Hint: transpose(X) is the transpose of X, * multiplies two matrices, and Matrix{Float64}(I, H, H) is the H × H identity matrix.

    # Step 3: the right-hand side XᵀY -
    # TODO: store XᵀY in a variable named R.
    # Hint: use transpose(X) and *, as in Step 2. R has one row per hidden state and one column per output channel; check its size with size(R).

    # Step 4: solve G ⋅ Cᵀ = R -
    # TODO: store the solution Cᵀ of G ⋅ Cᵀ = R. To type Cᵀ, type C\^T and then press Tab.
    # Hint: use the backslash solve, as in mydiscretize.

    # Step 5: return the output matrix, d_out × H -
    # TODO: replace the error(...) line at the end of the function with a line that returns the transpose of Cᵀ, which is C. No variable named C exists yet.
    # Hint: Matrix(transpose(M)) makes the transpose of M as a plain matrix.
    error("Complete myfit in src/Compute.jl");
end

end # module
