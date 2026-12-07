# Fig-Closed-Open is a run of the L16a example, not a TikZ drawing: the script runs the notebook and saves the figure.
ROOT := ../../../../..

Fig-Closed-Open.pdf: Fig-Closed-Open.jl ../../CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb ../../Include.jl $(ROOT)/code/src/SocialMarket.jl
	julia --startup-file=no --project=$(ROOT) Fig-Closed-Open.jl

.PHONY: clean
clean:
	$(RM) Fig-Closed-Open.pdf Fig-Closed-Open.png
