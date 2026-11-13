# space — recover a design's system, then rank the space left in it

## Why

A template today fixes coordinates and varies content. That is the mechanism behind regeneration
roulette (parent `VALORIC.mdx` §3): the layout is a remembered picture, so an edit either matches
the picture or silently breaks it, and there is no third answer the tool can give.

There is a third answer. A layout is boxes plus the relations that hold among them, and for a design
that works, the set of relations explaining it is small, strong, and recoverable by measurement.
Recover it and the coordinates become output: the same system re-solves for new content, two designs
compare as graphs, and an edit is *scored* against the constraints the reference itself satisfies
rather than regenerated against a prompt.

The parent has wanted this organ for three days and could not start it. **D77** — the Cassowary-class
solver — has been scholar-gated on one question: a constraint system's natural answer to
over-constraint is "no solution", which a projectional editor cannot render. This change removes the
question rather than answering it. Under minimum-description-length derivation there is no
unsatisfiable state: over-constraint is a higher residual, always a number, always renderable, always
attributable to a named family. `openspec/changes/place/` unblocks with it.

## What changes

One subsystem, `space`, covering stages 1–3 of the five in `DOCS/SPACE.mdx` §3:

- **`Ref`** — the traced document: frame, boxes, roles, canonical serialization. A reference is data
  under `space/corpus/`; adding one is never a code change.
- **graph** — nodes and candidate edges over a `Ref`. This is parent D52's everything-is-a-graph law
  applied to composition, not a new structure.
- **families** — one interface (`residual`, `cost`) and six seed members: `align`, `ratio`, `rhythm`,
  `sym`, `hold`, `axis`. A family is a loadable (parent D55); the deriver never changes when one is
  added.
- **derive** — the family set minimising `bits(families) + bits(residuals | families)`.

## Non-goals

- **The ink map and slot ranking.** Stages 4–5 are wave 2. Deriving a system is provable on its own,
  and bundling the metric with the derivation is the failure that kept parent D35 parked for three days.
- **Any surface.** No chrome, no canvas, no served page. The engine is headless; a renderer is a walk
  over the graph and is specified separately.
- **Computer vision.** S2 closed this: a reference arrives hand-traced. A CV front end emits the same
  `Ref` schema later or never, and its errors would poison every measurement downstream.
- **NLP → role matching.** S9. It consumes the ranked-slot contract, which does not yet exist.
- **A general constraint solver.** Nothing here solves for coordinates. Derivation reads a layout that
  already exists; re-solving is a later contract built on this one.
- **A seventh family.** Six is the seed set. A seventh enters by decision, like a script name — and if
  a reference in the corpus needs one, that is falsifier 2 firing, not a task.

## Decisions this depends on

| # | Decision | Status |
|---|---|---|
| S1 | Spine: reference → constraints → re-solve | **agreed** |
| S2 | Ingest is a hand-traced corpus into one box schema | **agreed** |
| S3 | Contract is ranked free-space slots (wave 2 consumes this change) | **agreed** |
| S5 | Derivation is MDL over a family registry | proposed (0.85) |
| S8 | This repo owns parent D77 | proposed (0.9) |
| D1 | Haxe for everything | **agreed** (parent, inherited) |
| D53 | One closed, flat, atomic lexicon for every name | **agreed** (parent, inherited) |
| D55 | Everything is a loadable | proposed (parent) |

S5 is proposed, not agreed, and it is this change's load-bearing claim. A veto on S5 reverts the spec
the same turn; tasks 1–2 survive it, tasks 3–5 do not.

## Open questions carried

- **Q3 — the role vocabulary.** `Role` is a closed enum under D53 and its members are not yet chosen.
  Task 1 chooses them from the first three traces and no earlier; a vocabulary invented before the
  corpus exists is the scaffolding the parent's Surgical Minimalism refuses.
- **Q2 — corpus size.** How many references make the derivation gate meaningful. Task 5 answers it by
  running, not by argument.
