# L15a lecture slides

[PDF deck](CHEME-5800-L15a-Slides-Fall-2026.pdf) · [Editable LaTeX source](CHEME-5800-L15a-Slides-Fall-2026.tex)

The 23-slide deck follows the [Initial Value Problems and Explicit Methods lecture](../CHEME-5800-L15a-Lecture-InitialValueProblems-Fall-2026.ipynb) in its order. It opens with the initial value problem, the Lipschitz condition, the gene expression model, and the grid of an explicit one-step method. It then derives the explicit Euler step, with the Euler steps figure, and states its error bounds. It defines the magnitude of a complex number and finds the stability limit of Euler from the amplification factor of each mode. It closes with the general explicit Runge–Kutta method, Heun's method and RK4, with the Runge–Kutta stages figure, the example, the lab, and the Summary. Like the lecture, the deck states the error bounds and the stability limit without proof, and links the [derivation notebook](../CHEME-5800-L15a-Advanced-Derivation-EulerErrorAndStability-Fall-2026.ipynb) that proves them.

**Review status:** Rebuilt on November 28, 2026, at about 16:00, to match the lecture after its afternoon rewrite. That rewrite moved the error and stability derivations to the derivation notebook, replaced "slope" with "evaluation of the right-hand side" or "stage", rewrote the explicit Runge–Kutta box, and cut the RK4 amplification factor paragraph. The figures in `assets/` were recopied from the rebuilt figure folders. The deck has no overfull or underfull boxes. It has not yet been reviewed by the instructor. On November 30, 2026, a slide defining the magnitude of a complex number was added after the amplification factor slide, following the lecture.

The style files and Cornell seal are copied unchanged from L14a (identical to L13a, which matches the approved L6a deck). The deck keeps their 16:9 format, typography, palette, title page, and footer. Text and equations are editable in the LaTeX source.

## Build

From this directory:

```sh
make
```

Requirements: XeLaTeX and `latexmk`. The style uses Helvetica Neue when available and includes font fallbacks. The PDF is written here; intermediate files go to the repository's ignored `build/slides/L15a/` directory.

`make figures` copies the two lecture figures into `assets/`, which the deck includes. Each figure is the light TikZ PDF in its [figure folder](../figs/), copied unchanged.

`make clean` removes intermediate LaTeX files. `make distclean` also removes the generated deck PDF. Both preserve the source, figure, and seal assets.

## Lecture coverage

| Slides | Lecture material |
|---|---|
| 1–3 | Title, three learning objectives, and the lecture, example, and derivation |
| 4 | The initial value problem: the differential equation, the initial condition, the state, the input, and the right-hand side |
| 5 | The Lipschitz condition and the one solution, and the gene expression model |
| 6 | Explicit one-step methods: the grid, and the computed and exact states |
| 7 | Explicit Euler steps (figure) |
| 8 | The exact update over one step |
| 9 | The explicit Euler step |
| 10 | The local and global errors, and the order of a method |
| 11 | The error bounds of Euler, first order, error estimates in practice, and why the bounds do not select a step |
| 12 | Stability: the steady state, the linear model, and the modes |
| 13 | The amplitude of a mode and the amplification factor of Euler |
| 14 | The magnitude of a complex number, and why a decaying mode needs a factor of magnitude below one |
| 15 | The stability limit of Euler, and complex and purely oscillating eigenvalues |
| 16 | Runge–Kutta stages (figure) |
| 17 | The explicit generalized Runge–Kutta method |
| 18 | Heun's method |
| 19 | The classical fourth-order Runge–Kutta step |
| 20 | The accuracy and cost of RK4 |
| 21 | Example: explicit methods on gene circuits |
| 22 | Lab: the library solve, explicit Euler, and RK4 |
| 23 | Summary: three key takeaways |

## Sources and scope

Notebook-section mappings appear in Beamer source notes, omitted from the projected PDF. Notebook hyperlinks point to their repository locations on the main branch. Slide 17 links the Hairer, Nørsett, and Wanner reference, slides 3, 11, and 15 link the derivation notebook, and slide 22 links the lab.

The deck uses the lecture's notation: the state **x** with n state variables, the input **u** with d inputs, the right-hand side **f**, the Lipschitz constant L, the step Δt and grid points t_k, the exact state **x**(t_k) and the computed state with a hat, the local error **ℓ** and the global error **e**, the bound M, the steady state, the Jacobian **A**, the deviation Δ**x**, the modes, their coefficients c_i, and their amplitude y, the stages **k**_i, and the coefficients a_ij, c_i, and b_i. As in the lecture, c_i names both the mode coefficients and the stage times. The exact-update derivation starts from its second line. The objectives are shortened from the lecture's to fit the slide format; they make the same claims. On the explicit Runge–Kutta slide, the two equations share one line, and the index range i = 1, …, q is left to the lead sentence. The two figures are the lecture's figures.

Source notebook snapshots (SHA-256):

| Notebook | SHA-256 |
|---|---|
| CHEME-5800-L15a-Lecture-InitialValueProblems-Fall-2026.ipynb | `605123451fb42b9c26d343f99f953da5d7d9823ae65e8e50bbef4e894ad11c53` |
| CHEME-5800-L15a-Example-ExplicitMethods-Fall-2026.ipynb | `648d93f0d86fe6cddf7186f2207b0343ba5e9e0f17d728c4e13976956c68894c` |
| CHEME-5800-L15a-Advanced-Derivation-EulerErrorAndStability-Fall-2026.ipynb | `24fa34c0ddd132e28e6a18474f62c28083c63fba670984d1250a3175d2e3707a` |
