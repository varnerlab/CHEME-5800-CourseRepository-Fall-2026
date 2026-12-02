# =============================================================================
# CHEME 5800 | L15d local setup
# =============================================================================
# Every class-meeting folder carries one of these, and running it from the first
# cell of the notebook is the only setup a student performs.
#
# The file is in three sections, in this order:
#
#   1. PATHS   locate this folder, so nothing depends on the working directory
#   2. CODE    load the root bootstrap and any source this meeting needs
#   3. IMPORTS every `using` for this meeting, in one block
#
# Section 3 is deliberately the only place a `using` appears. To see what a
# notebook can call, read that block and nothing else.
#
# The root bootstrap in section 2 activates the single pinned course environment
# (root Project.toml and Manifest.toml). That is why no weekly folder carries a
# Project.toml of its own: a cloned repository and an extracted weekly bundle
# resolve to the same package versions the material was written against.
# =============================================================================


# --- 1. PATHS ----------------------------------------------------------------
# The macro `@__DIR__` gives the folder holding *this* file, not `pwd()`, so the joins below
# hold whether the notebook was launched from here or from the repository root.
# The guard makes re-running the setup cell harmless, which matters because a
# `const` may not be rebound once it is set.
if !isdefined(@__MODULE__, :CHEME5800_L15D_ROOT)
    const CHEME5800_L15D_ROOT = @__DIR__
end


# --- 2. CODE -----------------------------------------------------------------
# The repository root `Include.jl` activates the course environment and imports
# the course package. It is the only place environment handling lives.
# Reuse a completed bootstrap; reload it if the active project has changed.
if !isdefined(@__MODULE__, :CHEME5800_BOOTSTRAP_LOADED) ||
        Base.active_project() != CHEME5800_PROJECT
    include(joinpath(@__DIR__, "..", "..", "..", "Include.jl"))
end

# The module `L15dLegS` holds the student functions mydiscretize(...) and myfit(...). The
# include is deliberately unguarded: students edit `src/Compute.jl` during the
# lab, and re-running this setup file must reload those edits. Julia 1.12
# replaces the module silently. Notebook calls stay qualified
# (`L15dLegS.mydiscretize(...)`) so they resolve against the replacement module.
include(joinpath(@__DIR__, "src", "Compute-solution.jl"))

# The supplied reactor simulator, LegS helpers, and figures; loaded once.
if !isdefined(@__MODULE__, :L15dBioreactor)
    include(joinpath(@__DIR__, "src", "Bioreactor.jl"))
end
if !isdefined(@__MODULE__, :L15dUtility)
    include(joinpath(@__DIR__, "src", "Utility.jl"))
end
if !isdefined(@__MODULE__, :L15dPlots)
    include(joinpath(@__DIR__, "src", "Visualize.jl"))
end


# --- 3. IMPORTS --------------------------------------------------------------
# Everything this meeting brings into scope. One `using` per line so each can
# be annotated and each shows up on its own line in a diff.
#
# Already imported by the root bootstrap above, listed so this block is the
# whole picture rather than most of it:
#   VLDataScienceMachineLearningPackage   the course package, with build, MyMimoLegSHippoModel, legs, discretize, rollout, and fit_readout!
#
# Standard library:
using LinearAlgebra # norms for the checks
using Statistics # mean for the errors of the forecasts
using Random # the seeded random draws of the feed policies, the split, and the noise
using Test # @test for the checks in the notebook
#
# Packages:
using Plots # figures and plot themes
using DataFrames # the table of the test runs, one row per run
using PrettyTables # the formatting of that table
#
# The supplied modules are included above. The leading dot means "a module
# defined here", as opposed to an installed package of the same name:
using .L15dBioreactor # build_parameters and simulate
using .L15dUtility # scale_columns, unscale_columns, inputrows, and forecastrun
using .L15dPlots # plot_runs, plot_test_runs, plot_simulation, and plot_sweep
#
# There is deliberately no `using .L15dLegS`. Re-running this file replaces
# that module, and on Julia 1.12 a second `using` of the replacement makes every
# exported name ambiguous. The notebook calls L15dLegS.mydiscretize(...) and
# L15dLegS.myfit(...) by their qualified names instead.
