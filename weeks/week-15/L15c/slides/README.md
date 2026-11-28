# L15c lecture slides

[PDF deck](CHEME-5800-L15c-Slides-Fall-2026.pdf) · [Editable LaTeX source](CHEME-5800-L15c-Slides-Fall-2026.tex)

The 15-slide deck follows the [Structured State Space Models lecture](../CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb) in its order. It opens with the structured state space model and the HiPPO-LegS matrices, then shows that the hidden state is a fading memory of the input in a warped time variable. It steps the model with the bilinear discretization and relates the step to the memory of the model. It extends the model to several channels, with the LegS model figure, fits the readout by ridge regression, and sets up the forecasting pair. It closes with the example and the Summary.

**Review status:** Written on November 28, 2026, from the uncommitted lecture. One external review pass (7/10) led to fixes in the small-step condition on the memory, the diagonal blocks of the discretization, the condition for the ridge inverse, and the example tasks. The block and inverse fixes were also made in the lecture. Updated the same day after a student-perspective review of the lecture: the meaning of "structured", a delayed target for the reconstruction, plainer objectives, and plain statements in place of the memory metaphors. The deck has no overfull or underfull boxes. It has not yet been reviewed by the instructor.

The style files and Cornell seal are copied unchanged from L14a (identical to L13a, which matches the approved L6a deck). The deck keeps their 16:9 format, typography, palette, title page, and footer. Text and equations are editable in the LaTeX source.

## Build

From this directory:

```sh
make
```

Requirements: XeLaTeX and `latexmk`. The style uses Helvetica Neue when available and includes font fallbacks. The PDF is written here; intermediate files go to the repository's ignored `build/slides/L15c/` directory.

`make figures` copies the lecture figure into `assets/`, which the deck includes. The figure is the light TikZ PDF in its [figure folder](../figs/Fig-LegS-Model/), copied unchanged.

`make clean` removes intermediate LaTeX files. `make distclean` also removes the generated deck PDF. Both preserve the source, figure, and seal assets.

## Lecture coverage

| Slides | Lecture material |
|---|---|
| 1–3 | Title, three learning objectives, and the lecture and example |
| 4 | The structured state space model: the state equation, the readout, and the hidden state |
| 5 | The HiPPO-LegS matrices and their eigenvalues |
| 6 | The time-invariant model, the warped-time projection, and the fading memory |
| 7 | Discrete time: the bilinear recursion and the memory in steps |
| 8 | Several inputs and outputs: the block-diagonal model |
| 9 | A LegS model with several channels (figure) |
| 10 | The eigenvalues and discretization of the blocks, the coupling in the readout, S4, and LSTM networks |
| 11 | Fitting the readout: the stacked hidden states and targets, and the ridge loss |
| 12 | The ridge readout: the minimizer, the shared linear solve, and ill conditioning |
| 13 | Reconstruct or forecast: the targets, the forecasting pair, and the noise floor |
| 14 | Example: forecast a two-channel signal |
| 15 | Summary: three key takeaways |

## Sources and scope

Notebook-section mappings appear in Beamer source notes, omitted from the projected PDF. Notebook hyperlinks point to their repository locations on the main branch. Slide 4 links the S4 paper, slide 5 the HiPPO paper, and slide 6 the warped-time paper.

The deck uses the lecture's notation: the input u, the hidden state **x** of order h, the state matrix **A**, the input matrix **B**, the readout **C**, the LegS entries a_ik and b_i, the Legendre polynomials P_n, the step Δt, the discrete matrices Ā and B̄, the channel counts d_in and d_out, the hidden state size H = h d_in, the stacked matrices **X** and **Y**, the regularization parameter δ, and the forecast horizon τ. The objectives and takeaways are shortened from the lecture's to fit the slide format; they make the same claims. The figure is the lecture's figure.

Source notebook snapshots (SHA-256):

| Notebook | SHA-256 |
|---|---|
| CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb | `b755125d79e2e07cb4a1e95dffe8531c9e5cc265576741d4aed8067d1a5f7186` |
| CHEME-5800-L15c-Example-TwoChannelForecast-Fall-2026.ipynb | `d177411254c6b6386b972a487f1f0d94f984358c21f4fcec2c2ee1674e8f87da` |
