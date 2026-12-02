# L15d: the supplied figures of the lab.
#
# This file is supplied: you do not change it. Each function returns a figure built from the runs
# that the lab and the advanced notebook on the bioreactor model compute.
module L15dPlots

using Plots # plot, plot!, scatter!, vspan!, xlabel!, ylabel!, and title!
using Colors: RGBA # the see-through panel color

# the functions that the notebook calls -
export plot_runs, plot_test_runs, plot_simulation, plot_sweep;

# the name and units of each entry of the state [V, X, Glc, Gln, P, Lac, Amm] -
const STATE_LABELS = ["Volume (L)", "Cells (gDW/L)", "Glucose (mM)", "Glutamine (mM)",
    "Titer (mg/L)", "Lactate (mM)", "Ammonia (mM)"];

# the colors of the runs, in order -
const RUN_COLORS = [:dodgerblue3, :firebrick2, :darkorange2, :seagreen4];

# the number of columns of panels in the figures with two columns -
const NUMBER_OF_COLUMNS = 2;

"""
    plot_runs(runs::Vector{<:NamedTuple}, corrupted::Vector{Matrix{Float64}}, shown::Vector{Int64},
        entries::Vector{Int64}) -> Plots.Plot

Plot the measurements of a few runs against time, one panel per entry of the state, in two
columns. Each run has one color: the noiseless measurements are a line, and the noise-corrupted
measurements are points.

### Arguments
- `runs::Vector{<:NamedTuple}`: the simulated runs. Run `i` is the named tuple `(t = t, s = s, pump = pump)`
  that `simulate(...)` returns, and `runs[i].s` holds its noiseless measurements, one row per time in `runs[i].t`.
- `corrupted::Vector{Matrix{Float64}}`: the noise-corrupted measurements. `corrupted[i]` has the same size as `runs[i].s`.
- `shown::Vector{Int64}`: the indices of the runs to plot.
- `entries::Vector{Int64}`: the entries of the state to plot, for example `[2, 3]` for the cells and glucose.

### Returns
The figure, with the legend in the first panel.

### Example
```julia
plot_runs(runs, corrupted, train[1:3], [2, 3, 5, 6]); # the cells, glucose, titer, and lactate of three training runs
```
"""
function plot_runs(runs::Vector{<:NamedTuple}, corrupted::Vector{Matrix{Float64}}, shown::Vector{Int64},
    entries::Vector{Int64})

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per entry of the state, filled below

    # one panel per entry, with the points and the line of each run -
    for j ∈ 1:length(entries) # each entry
        p = plot(framestyle = :box, # a box around the panel
            background_color_inside = panel, # the see-through panel
            fg_legend = :transparent, # no frame around the legend
            legend = false); # an empty panel, with no legend yet
        for r ∈ 1:length(shown) # each run to plot
            i = shown[r]; # the index of the run
            color = RUN_COLORS[mod1(r, length(RUN_COLORS))]; # the color of the run; mod1 starts the colors over after four runs
            scatter!(p, runs[i].t, corrupted[i][:, entries[j]], # the noise-corrupted entry against time
                markersize = 1.5, # small points
                markerstrokewidth = 0, # no outline around each point
                c = color, # the color of the run
                alpha = 0.5, # half see-through
                label = ""); # no legend entry for the points
            plot!(p, runs[i].t, runs[i].s[:, entries[j]], # the noiseless entry against time
                lw = 2, # the line width
                c = color, # the color of the run
                label = "run $(i)"); # the legend entry of the run
        end
        ylabel!(p, STATE_LABELS[entries[j]]); # the axis of the entry
        xlabel!(p, "Time (h)"); # the time axis
        push!(panels, p); # keep the panel
    end
    plot!(panels[1], legend = :topleft); # the legend in the first panel

    # the panels in a grid of two columns -
    number_of_rows = cld(length(panels), NUMBER_OF_COLUMNS); # enough rows for every panel; cld divides and rounds up
    return plot(panels..., # each panel, passed as its own argument
        layout = (number_of_rows, NUMBER_OF_COLUMNS), # the grid: rows and two columns
        size = (900, 300 * number_of_rows), # the width and the height of the figure (pixels)
        margin = 4 * Plots.mm); # the space around each panel
end

"""
    plot_test_runs(runs::Vector{<:NamedTuple}, corrupted::Vector{Matrix{Float64}}, forecasts::Vector{Matrix{Float64}},
        shown::Vector{Int64}, entries::Vector{Int64}, m::Int64) -> Plots.Plot

Compare the measurements and the forecasts of a few runs: one row of panels per run, and one column
per entry of the state. A gray box marks the warm-up, up to the time `runs[i].t[m]`. The noiseless
measurements are a wide pale line, the noise-corrupted measurements are points, and the forecast is
a dashed line.

### Arguments
- `runs::Vector{<:NamedTuple}`: the simulated runs. Run `i` is the named tuple `(t = t, s = s, pump = pump)`
  that `simulate(...)` returns, and `runs[i].s` holds its noiseless measurements, one row per time in `runs[i].t`.
- `corrupted::Vector{Matrix{Float64}}`: the noise-corrupted measurements in their units. `corrupted[i]` has the same size as `runs[i].s`.
- `forecasts::Vector{Matrix{Float64}}`: the forecasts in their units. `forecasts[i]` holds the forecasts of
  run `i` for the times `runs[i].t[m + 1]` to `runs[i].t[end]`, one row per time.
- `shown::Vector{Int64}`: the indices of the runs to plot, one row of panels per run.
- `entries::Vector{Int64}`: the entries of the state to plot, one column of panels per entry.
- `m::Int64`: the step of the last measurement in the warm-up.

### Returns
The figure, with the legend in the first panel.

### Example
```julia
plot_test_runs(runs, corrupted, forecasts, test[1:3], [2, 3, 5], m); # the cells, glucose, and titer of three test runs
```
"""
function plot_test_runs(runs::Vector{<:NamedTuple}, corrupted::Vector{Matrix{Float64}}, forecasts::Vector{Matrix{Float64}},
    shown::Vector{Int64}, entries::Vector{Int64}, m::Int64)

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per run and entry, filled below

    # one row per run, one column per entry -
    for r ∈ 1:length(shown) # each run to plot
        i = shown[r]; # the index of the run
        color = RUN_COLORS[mod1(r, length(RUN_COLORS))]; # the color of the run; mod1 starts the colors over after four runs
        t = runs[i].t; # the saved times of the run (h)
        t_forecast = t[(m + 1):end]; # the times of the forecasts, after the warm-up (h)
        for j ∈ 1:length(entries) # each entry
            p = plot(framestyle = :box, # a box around the panel
                background_color_inside = panel, # the see-through panel
                fg_legend = :transparent, # no frame around the legend
                legend = false, # no legend yet
                title = "Run $(i)", # the run in the title of the panel
                titlefontsize = 10); # a small title
            vspan!(p, [t[1], t[m]], # the gray box of the warm-up, from the first time to the time of step m
                c = :gray, # gray
                alpha = 0.25, # mostly see-through
                label = "warm-up"); # the legend entry
            plot!(p, t, runs[i].s[:, entries[j]], # the noiseless entry against time
                lw = 6, # a wide line
                c = color, # the color of the run
                alpha = 0.3, # pale
                label = "noiseless"); # the legend entry
            scatter!(p, t, corrupted[i][:, entries[j]], # the noise-corrupted entry against time
                markersize = 1.5, # small points
                markerstrokewidth = 0, # no outline around each point
                c = color, # the color of the run
                alpha = 0.5, # half see-through
                label = "noise-corrupted"); # the legend entry
            plot!(p, t_forecast, forecasts[i][:, entries[j]], # the forecast entry against time, after the warm-up
                lw = 2, # the line width
                ls = :dash, # a dashed line
                c = color, # the color of the run
                label = "forecast"); # the legend entry
            ylabel!(p, STATE_LABELS[entries[j]]); # the axis of the entry
            if r == length(shown) # the bottom row
                xlabel!(p, "Time (h)"); # the time axis
            end
            push!(panels, p); # keep the panel
        end
    end
    plot!(panels[1], legend = :bottomright); # the legend in the first panel, below the rising cells

    # the panels in a grid: one row per run, one column per entry -
    return plot(panels..., # each panel, passed as its own argument
        layout = (length(shown), length(entries)), # the grid: rows and columns
        size = (900, 260 * length(shown)), # the width and the height of the figure (pixels)
        margin = 3 * Plots.mm); # the space around each panel
end

"""
    plot_simulation(run::NamedTuple) -> Plots.Plot

Plot one simulated run: one panel per entry of the state against time, and a last panel with the
fraction of each step during which the pump ran, drawn as a dashed step line.

### Arguments
- `run::NamedTuple`: the named tuple `(t = t, s = s, pump = pump)` that `simulate(...)` returns.

### Returns
The figure, with the panels in two columns.

### Example
```julia
plot_simulation(baseline); # every entry of the state, and the pump, of one run
```
"""
function plot_simulation(run::NamedTuple)

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per entry of the state, and one for the pump, filled below

    # one panel per entry of the state -
    for j ∈ 1:size(run.s, 2) # each entry
        p = plot(run.t, run.s[:, j], # the entry against time
            lw = 3, # the line width
            c = RUN_COLORS[1], # the first run color
            framestyle = :box, # a box around the panel
            background_color_inside = panel, # the see-through panel
            legend = false); # no legend
        ylabel!(p, STATE_LABELS[j]); # the axis of the entry
        xlabel!(p, "Time (h)"); # the time axis
        push!(panels, p); # keep the panel
    end

    # the pump: the fraction of each step during which it ran -
    p = plot(framestyle = :box, # a box around the panel
        background_color_inside = panel, # the see-through panel
        legend = false); # an empty panel, with no legend
    text_color = p[1][:legend_font_color]; # the font color of the legend, which the theme sets: p[1] is the first subplot of p
    plot!(p, run.t[1:(end - 1)], run.pump, # the pump fraction of each step, at the start time of the step
        seriestype = :steppost, # hold each value flat until the start time of the next step
        lw = 2, # the line width
        ls = :dash, # a dashed line
        c = text_color); # the text color, so that the line shows on the light and the dark theme
    ylabel!(p, "Pump fraction"); # the axis of the pump
    xlabel!(p, "Time (h)"); # the time axis
    push!(panels, p); # keep the panel

    # the panels in a grid of two columns -
    number_of_rows = cld(length(panels), NUMBER_OF_COLUMNS); # enough rows for every panel; cld divides and rounds up
    return plot(panels..., # each panel, passed as its own argument
        layout = (number_of_rows, NUMBER_OF_COLUMNS), # the grid: rows and two columns
        size = (900, 260 * number_of_rows), # the width and the height of the figure (pixels)
        margin = 4 * Plots.mm); # the space around each panel
end

"""
    plot_sweep(runs::Vector{<:NamedTuple}, labels::Vector{String}, entries::Vector{Int64};
        legend::Symbol = :topleft) -> Plots.Plot

Compare simulated runs that differ in one parameter: one panel per entry of the state, in two
columns, with one line per run in its own color.

### Arguments
- `runs::Vector{<:NamedTuple}`: the runs to compare, each the named tuple `(t = t, s = s, pump = pump)` that `simulate(...)` returns.
- `labels::Vector{String}`: the legend label of each run, one entry per run.
- `entries::Vector{Int64}`: the entries of the state to plot, one panel per entry.
- `legend::Symbol`: where the legend sits in the last panel, for example `:topleft` (the default) or `:bottomright`.

### Returns
The figure, with the legend in the last panel.

### Example
```julia
plot_sweep(runs, labels, [2, 5]); # the cells and the titer of runs that differ in one parameter
```
"""
function plot_sweep(runs::Vector{<:NamedTuple}, labels::Vector{String}, entries::Vector{Int64};
    legend::Symbol = :topleft)

    # initialize -
    panel = RGBA(0.5, 0.5, 0.5, 0.12); # a see-through panel, for the light and the dark theme
    panels = []; # one panel per entry of the state, filled below

    # one panel per entry, with one line per run -
    for j ∈ 1:length(entries) # each entry
        p = plot(framestyle = :box, # a box around the panel
            background_color_inside = panel, # the see-through panel
            fg_legend = :transparent, # no frame around the legend
            legend = false); # an empty panel, with no legend yet
        for r ∈ 1:length(runs) # each run
            color = RUN_COLORS[mod1(r, length(RUN_COLORS))]; # the color of run r; mod1 starts the colors over after four runs
            plot!(p, runs[r].t, runs[r].s[:, entries[j]], # the entry of run r against time
                lw = 3, # the line width
                c = color, # the color of the run
                label = labels[r]); # the legend entry of the run
        end
        ylabel!(p, STATE_LABELS[entries[j]]); # the axis of the entry
        xlabel!(p, "Time (h)"); # the time axis
        push!(panels, p); # keep the panel
    end
    plot!(panels[end], legend = legend); # the legend in the last panel

    # the panels in a grid of two columns -
    number_of_rows = cld(length(panels), NUMBER_OF_COLUMNS); # enough rows for every panel; cld divides and rounds up
    return plot(panels..., # each panel, passed as its own argument
        layout = (number_of_rows, NUMBER_OF_COLUMNS), # the grid: rows and two columns
        size = (900, 300 * number_of_rows), # the width and the height of the figure (pixels)
        margin = 4 * Plots.mm); # the space around each panel
end

end # module
