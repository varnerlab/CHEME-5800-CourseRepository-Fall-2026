# Fig-Panic-Run is a run of the L16a example, not a TikZ drawing: the script runs the notebook and saves the figure.
ROOT := ../../../../..

Fig-Panic-Run.pdf: Fig-Panic-Run.jl ../../CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb ../../Include.jl $(ROOT)/code/src/SocialMarket.jl
	julia --startup-file=no --project=$(ROOT) Fig-Panic-Run.jl

.PHONY: clean
clean:
	$(RM) Fig-Panic-Run.pdf Fig-Panic-Run.png
