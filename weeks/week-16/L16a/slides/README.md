# L16a key results slides

[PDF deck](CHEME-5800-L16a-Slides-Fall-2026.pdf) · [Editable LaTeX source](CHEME-5800-L16a-Slides-Fall-2026.tex)

The 87-slide deck lists the key results and algorithms of the course in three parts, in the shape of the CHEME 5660 key results deck. Most topics open with a figure slide: a figure from the lecture that teaches the topic, its title in that lecture, and one sentence under it. Most result slides state one result in a box, with at most two bullets on what the result means; the slides on REST and MCP describe a request and a response instead. On the beginning and the middle, a "Used later" note says where the course used the result again. On the end, a "Builds on" note names the earlier results that each tool uses. The deck closes with nine slides on the [market example](../CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb), two Next Steps slides on CHEME 5820, and a closing slide.

**Review status:** Built on December 5, 2026, and synced with the lecture and the example on December 6, 2026. The 26 figure slides were added on December 6, 2026. The deck has no overfull or underfull boxes. It has not yet been reviewed by the instructor.

The style files and Cornell seal are copied unchanged from L15a. The deck keeps their 16:9 format, typography, palette, title page, and footer.

## Build

From this directory:

```sh
make
```

Requirements: XeLaTeX and `latexmk`. The PDF is written here; intermediate files go to the repository's ignored `build/slides/L16a/` directory.

`make figures` copies the six figures into `assets/`. Fig-Hidden-Attention, Fig-RuleNumber, Fig-Ladder, and Fig-Queues-Dealer are the light TikZ PDFs of the lecture's figures. Fig-Closed-Open and Fig-Panic-Run are the price figure of Task 2 and the panic figure of Task 3 of the example: the `make` command in each folder ([Fig-Closed-Open](../figs/Fig-Closed-Open/), [Fig-Panic-Run](../figs/Fig-Panic-Run/)) runs the example notebook with its default settings and saves the figure.

The other 27 figures in `assets/`, from Fig-64-bit-label-pattern to Fig-WMA-Weights, come from the lectures that teach each topic. Twenty-one are copies of the lecture PDFs. The other six (Fig-64-bit-label-pattern, Fig-Stack, Fig-Queue, Fig-Quicksort-Partition, Fig-L4c-ShortestPathComparison, and Fig-KFold-CrossValidation-Schematic) were converted from the lecture SVGs with `rsvg-convert -f pdf`. The `make figures` command does not update these 27 figures.

`make clean` removes intermediate LaTeX files. `make distclean` also removes the generated deck PDF.

## Slides

| Slides | Material |
|---|---|
| 1–2 | Title, and the course in three parts |
| 3–22 | The beginning: numbers in base b, floating-point numbers, stacks, queues, and recursion, quicksort, graphs and their storage, breadth-first search, shortest paths, Dijkstra's algorithm, Bellman–Ford, maximum flow and minimum cut, Ford–Fulkerson, and linear programs and duality |
| 23–43 | The middle: flux balance analysis, iterative methods and the spectral radius, the general iterative method, the singular value decomposition, ordinary least squares, ridge regression, k-fold cross-validation and its algorithm, the Perceptron convergence theorem, online Perceptron training, logistic regression, and gradient descent and its algorithm |
| 44–74 | The end: the weighted majority algorithm, stochastic multi-armed bandits, Thompson sampling, Markov chains, Markov decision processes and value iteration, Q-learning, deep Q-learning, RESTful web services, the Model Context Protocol, linear state space models, explicit Euler, the classical fourth-order Runge–Kutta method, structured state space models, and the fit and forecast of a LegS model |
| 75–84 | The market example: traders on a social graph, the four kinds of graphs and two kinds of traders, hidden colors and bins, base rules and the rule number, the ladder, the queues and the dealer, the dealer's price, closed and open markets, and a panic on four kinds of graphs |
| 85–87 | Next Steps: the key ideas in our market (classification, neurons, attention weights, hidden states, and graphs) in the order CHEME 5820 covers them, and the closing slide |

## Sources

Each result is copied, with its notation, from the deck of the lecture that teaches it (`weeks/week-NN/L*/slides/`). The weeks without a deck are written from their notebooks: types, floating-point numbers, text, stacks and queues, and recursion from the week 1 to 3 lectures, quicksort and breadth-first search from their algorithm notebooks, ridge regression and cross-validation from the L8c lecture and the L8d lab, and the fit and forecast of a LegS model from the L15c example. Each figure slide takes its figure and title from the deck or notebook of the same lecture, and its one sentence is shortened from that lecture's caption. The Stacks and Queues slide shows two figures. Where two sources use different symbols, each slide keeps the notation of its own source; for example, **S** is the stoichiometric matrix on the flux balance analysis slide and the matrix of singular values on the SVD slides.
