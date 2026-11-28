# L15d: the supplied figures of the lab.
#
# This file is supplied: you do not change it. Each function returns a figure built from the runs
# that the notebook computes.
module L15dPlots

using Plots # plot, plot!, xlabel!, ylabel!, and title!
using Colors: RGBA # the see-through panel color

# the functions that the notebook calls -
export plot_runs, plot_test_runs;

# the name and units of each entry of the state [V, X, Glc, Gln, P, Lac, Amm] -
const STATE_LABELS = ["Volume (L)", "Cells (gDW/L)", "Glucose (mM)", "Glutamine (mM)",
    "Titer (mg/L)", "Lactate (mM)", "Ammonia (mM)"];

# the colors of the runs, in order -
const RUN_COLORS = [:dodgerblue3, :firebrick2, :darkorange2, :seagreen4];

"""
    plot_runs(t::Vector{Float64}, states::Vector{Matrix{Float64}}, runs::Vector{Int64},
        entries::Vector{Int64}) -> Plots.Plot

Plot the entries `entries` of the state against time for the runs `runs`, one panel per entry and
one line per run. `states[i]` holds the states of run `i`, one row per time in `t`.
"""
function plot_runs(t::Vector{Float64}, states::Vector{Matrix{Float64}}, runs::Vector{Int64},
    entries::Vector{Int64})

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per entry of the state

    # one panel per entry, with one line per run -
    for j ∈ 1:length(entries) # each entry
        p = plot(framestyle = :box, background_color_inside = panel, fg_legend = :transparent,
            legend = false); # an empty panel
        for r ∈ 1:length(runs) # each run
            color = RUN_COLORS[mod1(r, length(RUN_COLORS))]; # the color of run r, reused after four runs
            plot!(p, t, states[runs[r]][:, entries[j]], lw = 2, c = color, label = "run $(runs[r])"); # the entry over the run
        end
        ylabel!(p, STATE_LABELS[entries[j]]); # the axis of the entry
        xlabel!(p, "Time (h)"); # the time axis
        push!(panels, p); # keep the panel
    end
    plot!(panels[1], legend = :topleft); # the legend in the first panel

    # the panels in a grid of two columns -
    number_of_rows = cld(length(panels), 2); # enough rows for every panel
    return plot(panels..., layout = (number_of_rows, 2), size = (900, 300 * number_of_rows), margin = 4 * Plots.mm);
end

"""
    plot_test_runs(t::Vector{Float64}, simulated::Vector{Matrix{Float64}}, emulated::Vector{Matrix{Float64}},
        runs::Vector{Int64}, entries::Vector{Int64}) -> Plots.Plot

Compare the simulated and the emulated states of the runs `runs`: one row of panels per run and one
column per entry in `entries`. The simulation is a wide pale line, and the emulator is a dashed line.
`simulated[i]` and `emulated[i]` hold the states of run `i` in their own units, one row per time in `t`.
"""
function plot_test_runs(t::Vector{Float64}, simulated::Vector{Matrix{Float64}}, emulated::Vector{Matrix{Float64}},
    runs::Vector{Int64}, entries::Vector{Int64})

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per run and entry

    # one row per run, one column per entry -
    for r ∈ 1:length(runs) # each run
        color = RUN_COLORS[mod1(r, length(RUN_COLORS))]; # the color of run r
        for j ∈ 1:length(entries) # each entry
            p = plot(framestyle = :box, background_color_inside = panel, fg_legend = :transparent,
                legend = false, title = "Run $(runs[r])", titlefontsize = 10); # an empty panel
            plot!(p, t, simulated[runs[r]][:, entries[j]], lw = 6, c = color, alpha = 0.3, label = "simulation"); # the simulated entry
            plot!(p, t, emulated[runs[r]][:, entries[j]], lw = 2, ls = :dash, c = color, label = "emulator"); # the emulated entry
            ylabel!(p, STATE_LABELS[entries[j]]); # the axis of the entry
            if r == length(runs) # the bottom row
                xlabel!(p, "Time (h)"); # the time axis
            end
            push!(panels, p); # keep the panel
        end
    end
    plot!(panels[1], legend = :topleft); # the legend in the first panel

    # the panels in a grid -
    return plot(panels..., layout = (length(runs), length(entries)), size = (900, 260 * length(runs)), margin = 3 * Plots.mm);
end

end # module
