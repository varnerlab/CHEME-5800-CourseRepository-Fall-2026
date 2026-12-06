# Week 16 — The end of the beginning

The last lecture looks back at the course in three parts: how a computer stores data and runs
algorithms, linear algebra and learning from data, and decisions, connections, and dynamics. A key
results deck lists the key results and algorithms of each part.

The lecture then builds one last model, a market of traders on a social graph. Each social trader
carries a hidden color, which its policy moves from what the traders it follows intend to do.
Orders wait in a buy queue and a sell queue, and a dealer fills the orders left over. The example builds
the market, runs it closed and open, and starts a panic among the most-followed traders on four kinds of
graphs. The lecture closes with next steps toward CHEME 5820.

| Session | Schedule | Repository disposition |
|---|---|---|
| L16a | The end of the beginning: the course in three parts, and a market on a social graph | [Lecture](L16a/CHEME-5800-L16a-Lecture-TheEndOfTheBeginning-Fall-2026.ipynb) · [Example](L16a/CHEME-5800-L16a-Example-SocialGraphMarket-Fall-2026.ipynb) · [Key results deck](L16a/slides/CHEME-5800-L16a-Slides-Fall-2026.pdf) |
| L16b–L16d | Semester complete | No class |

The market code lives in the course package (`code/src/SocialMarket.jl`). The market extends the
[Wolfram market](https://github.com/varnerlab/Wolfram-markets-abm-paper), and the hidden-color figure
is adapted from a CHEME 5660 figure. The deck's LaTeX source and build instructions are in the
[slides folder](L16a/slides/README.md).

## Instructor validation

```bash
julia --startup-file=no --project=. instructor/validation/week-16/runtests.jl
```
