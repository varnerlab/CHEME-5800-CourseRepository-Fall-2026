# Week 15 — Numerical solution of initial value problems, and structured state space models

Week 15 opens with initial value problems and explicit methods. The lecture
derives the explicit Euler update and introduces Runge–Kutta methods. The worked example compares both methods
with a library solver on gene circuits and tests the Euler step limit.

The second half of the week builds structured state space models. The L15c lecture
introduces the HiPPO-LegS model, its multi-input form, and the ridge regression
fit of its output matrix. The example forecasts a two-channel signal, and the lab fits
a LegS model to noise-corrupted synthetic measurements of a fed-batch bioreactor.

| Session | Schedule | Repository disposition |
|---|---|---|
| L15a | Initial value problems and explicit methods | [Lecture](L15a/CHEME-5800-L15a-Lecture-InitialValueProblems-Fall-2026.ipynb) · [Example](L15a/CHEME-5800-L15a-Example-ExplicitMethods-Fall-2026.ipynb) · [Error and stability derivation](L15a/CHEME-5800-L15a-Advanced-Derivation-EulerErrorAndStability-Fall-2026.ipynb) |
| L15b | Follow a gene circuit with a library solver, implement explicit Euler, and compare it with RK4 | [Lab](L15b/CHEME-5800-L15b-Lab-ExplicitMethods-Fall-2026.ipynb) |
| L15c | Structured state space models | [Lecture](L15c/CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb) · [Example](L15c/CHEME-5800-L15c-Example-TwoChannelForecast-Fall-2026.ipynb) |
| L15d | Implement the bilinear discretization and the zero-order hold, fit the output matrix by ridge regression, and forecast the runs of a fed-batch bioreactor | [Lab](L15d/CHEME-5800-L15d-Lab-BioreactorEmulator-Fall-2026.ipynb) · [Bioreactor model](L15d/CHEME-5800-L15d-Advanced-FedBatchBioreactorModel-Fall-2026.ipynb) |

The three-gene model is adapted from the 2024 Lab 9b source. The maintained-solver
comparisons use `OrdinaryDiffEq.Tsit5` through the shared root environment. The L15c
and L15d material is adapted from the CHEME 5820 structured state space lectures,
example, bioreactor lab, and bioreactor model notebook.

The L15a and L15c lectures each have a slide deck in their slides folders
([L15a deck](L15a/slides/CHEME-5800-L15a-Slides-Fall-2026.pdf), [L15c deck](L15c/slides/CHEME-5800-L15c-Slides-Fall-2026.pdf)),
with editable LaTeX source and build instructions in each folder's README.

## Instructor validation

```bash
julia --startup-file=no --project=. instructor/validation/week-15/runtests.jl
```
