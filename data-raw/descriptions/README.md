# How the indicator descriptions were made

Every indicator in vdemlite has a one-sentence `description`, written for vdemlite. It says
what the indicator measures and which way is higher. `searchdem()` searches and shows these
descriptions, and the mirror's `codebook.parquet` holds them. They were drafted by an AI
model, Claude, from the V-Dem Codebook, then checked by a second model and by hand. This
page explains how. They summarize the codebook rather than quote it, so check the
[V-Dem Codebook](https://www.v-dem.net/data/the-v-dem-dataset/) for the exact question
wording and response scale.

## Drafting

- **Source:** one description per codebook entry, 695 in all, covering V-Dem v14 to v16. An
  indicator's other versions (`_osp`, `_ord`, `_mean`) and the options of a
  multiple-selection question share the description of their entry.
- **Model:** Claude Opus 5.5 (`claude-opus-5-5`) drafted each description from the
  codebook entry's name, question, clarification, responses, scale and aggregation, through
  the Anthropic API (`draft.R`, December 5, 2026).
- **Instructions:**
  - At most 25 words, in our own words, with no run of six or more words copied from the
    codebook.
  - Say which way is higher, reading the responses: in many expert-coded variables the
    lowest answer is the worst case, so higher means *less* of what the name mentions
    ("censorship").
  - Don't say "higher means" for scales that aren't ordered.
  - Name an index's components only when the entry lists them.
- **Trial:** the maintainer read a trial of 15 varied entries and approved the instructions
  before the full run.

## Checks

- **Automatic** (`check.R`): every entry has a description, of at most 30 words, with no
  run of eight or more words from the codebook entry. Five failed and were reworded by
  hand: four repeated a factual phrase from the codebook, and one was 31 words long.
- **A second model** (`verify.R`): Claude Sonnet 5.5, a different model from the drafter,
  read every description beside its full codebook entry. It answered OK, or PROBLEM with a
  reason.
  - **Does the check work?** To find out, 10 wrong descriptions were mixed in. Five had the
    direction reversed and five described another variable. It caught all 10
    (`verify-planted.csv`).
  - **What it flagged:** 36 of the 695 descriptions (5%). Most said "higher means ..." for
    scales that aren't ordered, or named components the entry doesn't list, as in the
    direct-democracy indices.
  - **What happened to those:** the drafting model rewrote the 36, given the checker's
    reasons. The maintainer read the before-and-after list. 35 then passed. The last flag
    was judged a false positive: the checker's own reason says the description matches the
    entry.
- **By hand:** the maintainer read a random 20 of the descriptions that had passed, each
  beside its codebook question and responses. All 20 matched. They are marked `reviewed` in
  `descriptions.csv`.

## Why not read all 695 by hand

A description can only be checked against its codebook entry; read on its own, it checks
little. So every description was checked by a second model against its entry, the planted
errors show how well that check works, and a random sample was read by hand.

## Records

All in this folder:

| File | What it holds |
|---|---|
| `descriptions.csv` | Every description, with `reviewed` marking the 20 read by hand. Edits made by hand stay: `draft.R` never redrafts an entry that has a description. |
| `verify.csv` | The second model's verdict and reason for each description. |
| `verify-planted.csv` | How it did on the planted errors. |
| `draft.R`, `check.R`, `verify.R`, `entry.R` | The scripts. They need ellmer, vdemdata at the release's version, and an Anthropic API key. |

New V-Dem releases add descriptions only for new codebook entries. Those are drafted and
checked the same way: it's one of the steps for adding a release in `data-raw/mirror/README.md`.
