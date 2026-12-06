# Fig-Panic-Run: the panic figure of the L16a example, saved for the key-results slides.
# This script runs the code cells of the example notebook in order, with its default settings, and saves
# the figure of the cell with the id panic-plot as a PDF and a PNG in this folder.
# Run from this folder: julia --startup-file=no --project=../../../../.. Fig-Panic-Run.jl
import JSON # read the notebook file
import REPL # run each cell with the soft scope of a notebook
using Plots # save the figure

notebook = joinpath(@__DIR__, "..", "..", "CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb"); # the example
workspace = Module(:PanicFigure); # a fresh module for the notebook's globals
Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path))); # include(...) as in a notebook
figure = nothing; # the figure of the panic-plot cell
for cell ∈ JSON.parsefile(notebook)["cells"] # each cell of the notebook
    if cell["cell_type"] == "code" # run only the code cells
        source = join(cell["source"]); # the cell's code
        result = Base.invokelatest(Base.include_string, REPL.softscope, workspace, source,
            joinpath(dirname(notebook), cell["id"] * ".jl")); # run the cell from the notebook's folder
        if cell["id"] == "panic-plot" # the figure we keep
            global figure = result; # keep the figure
        end
    end
end
for panel ∈ figure.subplots # each panel of the figure
    Base.invokelatest(plot!, panel; tickfontsize = 10, guidefontsize = 12, legendfontsize = 10); # larger text for a slide
end
Base.invokelatest(savefig, figure, joinpath(@__DIR__, "Fig-Panic-Run.pdf")); # the PDF for the slides
Base.invokelatest(savefig, figure, joinpath(@__DIR__, "Fig-Panic-Run.png")); # a PNG to look at
