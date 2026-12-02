# L15c lecture slides

[PDF deck](CHEME-5800-L15c-Slides-Fall-2026.pdf) · [Editable LaTeX source](CHEME-5800-L15c-Slides-Fall-2026.tex)

The 19-slide deck follows the [Structured State Space Models lecture](../CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb) in its order. It opens with the structured state space model and the HiPPO-LegS matrices, then shows that the hidden state is a fading memory of the past input. It steps the model with the bilinear discretization or the zero-order hold. It extends the model to several channels, with the LegS model figure, chooses the output, with a figure of the state equation that encodes the past inputs and the output matrix that decodes the hidden state (a recall of a past input, a forecast, or another signal), and fits the output matrix by ridge regression. It closes with the example, the lab, and the Summary.

**Review status:** Written on November 28, 2026, from the uncommitted lecture. One external review pass (7/10) led to fixes in the small-step condition on the memory, the diagonal blocks of the discretization, the condition for the ridge inverse, and the example tasks. The block and inverse fixes were also made in the lecture. Updated the same day after a student-perspective review of the lecture: the meaning of "structured", a delayed target for the reconstruction, plainer objectives, and plain statements in place of the memory metaphors. The deck has no overfull or underfull boxes. It has not yet been reviewed by the instructor.

**Synced on December 1, 2026,** to the instructor's lecture edits (objective 1, the fading-memory paragraph, the figure caption, the testing and noise-floor sentences, and the cuts of the order sentence, the coupling paragraph, and the S4 and LSTM paragraph) and to the new zero-order hold material. Discrete Time is now two slides, and the S4 and LSTM slide became a short slide on the blocks of the discrete model, placed before the figure as in the lecture.

**Synced on December 2, 2026,** to the new Task 3 of the example: the example now keeps the output matrix fixed and feeds each forecast back in as the next input, in place of the recall of past inputs. Slide 3 and the example slide changed. The example slide lists the three tasks, with the steps of Tasks 2 and 3 and the loop of the fed-back forecast.

**Synced again on December 2, 2026,** to the lecture's new objectives and takeaways: objective 1 says the discretization gives the discrete matrices, objective 2 names the LegS filter, and the second takeaway is now "One LegS model per input channel".

The style files and Cornell seal are copied unchanged from L14a (identical to L13a, which matches the approved L6a deck). The deck keeps their 16:9 format, typography, palette, title page, and footer. Text and equations are editable in the LaTeX source.

## Build

From this directory:

```sh
make
```

Requirements: XeLaTeX and `latexmk`. The style uses Helvetica Neue when available and includes font fallbacks. The PDF is written here; intermediate files go to the repository's ignored `build/slides/L15c/` directory.

`make figures` copies the two lecture figures into `assets/`, which the deck includes. Each figure is the light TikZ PDF in its figure folder ([LegS model](../figs/Fig-LegS-Model/), [encoding and decoding](../figs/Fig-LegS-EncodeDecode/)), copied unchanged.

`make clean` removes intermediate LaTeX files. `make distclean` also removes the generated deck PDF. Both preserve the source, figure, and seal assets.

## Lecture coverage

| Slides | Lecture material |
|---|---|
| 1–3 | Title, three learning objectives, and the lecture and example |
| 4 | The structured state space model: the state equation, the output equation, and the hidden state |
| 5 | The HiPPO-LegS matrices |
| 6 | The LegS matrices of order three, and their eigenvalues |
| 7 | The modes of the LegS model and their stability |
| 8 | The fading memory of the hidden state |
| 9 | Discrete time: the recursion, the bilinear discretization, and the zero-order hold |
| 10 | Several inputs and outputs: the block-diagonal model |
| 11 | The blocks of the discrete model: the eigenvalues and the discretization of each block |
| 12 | A LegS model with several channels (figure) |
| 13 | Choosing the output: the state equation encodes the past inputs, and the output matrix decodes the hidden state (figure) |
| 14 | Recall, forecast, or another signal, and the forecasting pair with its dimensions |
| 15 | Ridge regression for the output matrix: the stacked hidden states and outputs, and the loss |
| 16 | The ridge regression solution: the minimizer and when the inverse exists |
| 17 | Example: forecast a two-channel signal one step ahead, then many steps ahead on its own forecasts |
| 18 | Lab: a LegS model of a fed-batch bioreactor |
| 19 | Summary: three key takeaways |

## Sources and scope

Notebook-section mappings appear in Beamer source notes, omitted from the projected PDF. Notebook hyperlinks point to their repository locations on the main branch. Slide 5 links the HiPPO paper and the Legendre polynomials, slide 8 the paper on the fading memory, slide 9 the S4 paper, and slide 18 the lab.

The deck uses the lecture's notation: the input u, the hidden state **x** of order h, the state matrix **A**, the input matrix **B**, the output matrix **C**, the output **y** and the predicted output **ŷ**, the LegS entries a_ik and b_i, the Legendre polynomials P_n, the step Δt, the discrete matrices Ā and B̄, the channel counts d_in and d_out, the hidden state size H = h d_in, the stacked inputs **U**_input, the stacked hidden states **X** and outputs **Y**, the regularization parameter δ, and the forecast horizon τ. The objectives and takeaways are shortened from the lecture's to fit the slide format; they make the same claims. The figures are the lecture's figures.

Source notebook snapshots (SHA-256):

| Notebook | SHA-256 |
|---|---|
| CHEME-5800-L15c-Lecture-StructuredStateSpaceModels-Fall-2026.ipynb | `28860b68008fa05eadce625c1accde717394123130f1a1992c79817671bb7034` |
| CHEME-5800-L15c-Example-TwoChannelForecast-Fall-2026.ipynb | `bf761efb4da2fbe6b51ccbd7c5f81fe29c861e3d102b37a4a75b13948b4f83a1` |
