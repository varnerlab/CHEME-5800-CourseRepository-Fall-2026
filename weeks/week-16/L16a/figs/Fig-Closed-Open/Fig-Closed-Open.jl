# Fig-Closed-Open: the closed and open market figure of the L16a example, saved for the key-results slides.
# This script runs the code cells of the example notebook in order, with its default settings, up to the cell
# with the id runs-plot, and saves the figure of that cell as a PDF and a PNG in this folder.
# Run from this folder: julia --startup-file=no --project=../../../../.. Fig-Closed-Open.jl
import JSON # read the notebook file
import REPL # run each cell with the soft scope of a notebook
using Plots # save the figure

notebook = joinpath(@__DIR__, "..", "..", "CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb"); # the example
workspace = Module(:ClosedOpenFigure); # a fresh module for the notebook's globals
Core.eval(workspace, :(include(path::AbstractString) = Base.include(@__MODULE__, path))); # include(...) as in a notebook
figure = nothing; # the figure of the runs-plot cell
for cell ∈ JSON.parsefile(notebook)["cells"] # each cell of the notebook
    if cell["cell_type"] == "code" # run only the code cells
        source = join(cell["source"]); # the cell's code
        result = Base.invokelatest(Base.include_string, REPL.softscope, workspace, source,
            joinpath(dirname(notebook), cell["id"] * ".jl")); # run the cell from the notebook's folder
        if cell["id"] == "runs-plot" # the figure we keep
            global figure = result; # keep the figure
            break; # the later cells are not needed
        end
    end
end
Base.invokelatest(plot!, figure; size = (720, 320), tickfontsize = 10, guidefontsize = 12, legendfontsize = 10); # a smaller figure, so the text is larger on a slide
Base.invokelatest(savefig, figure, joinpath(@__DIR__, "Fig-Closed-Open.pdf")); # the PDF for the slides
Base.invokelatest(savefig, figure, joinpath(@__DIR__, "Fig-Closed-Open.png")); # a PNG to look at
