# space — tasks

`[x]` means verified-and-wired: the gate ran this session and printed its number. Never commit or stage —
the user reviews and commits.

Each task is sized to one burst and independently verifiable. Gates print what they did not prove.

## Wave 1

- [x] **1 — `Ref` schema and canonical serialization** (R1)
      `space/Ir.hx`: `Axis`, `Role`, `Frame`, `Box`, `Ref`. `space/Canon.hx`: emit + parse, sorted keys,
      no floats, path-qualified refusal.
      `Role`'s members are chosen here, from the first three traces, and nowhere else (Q3).
      Gate: `space/verify_space.sh` prints round-trip `N/0` plus one refusal with its path.
      **Ran: `roundtrip 3/3`; `refuse space/tests/broken.json:boxes[1].w — not an integer`.**
      Q3 closed: 10 roles — `RTitle RSub RBody RCaption RImage RRule RMark RFolio RHold RField`.

- [x] **2 — trace the first three references** (R1.4, R5.3)
      Data only, under `space/corpus/`. One modular grid, one asymmetric nesting, one non-orthogonal axis —
      the three shapes task 5's recovery gate needs. No code changes.
      Gate: all three parse; coordinate counts printed. Closes Q3.
      **Ran: 3 documents, 52 / 40 / 36 coordinates. They are *authored*, not traced from a measured
      design — the gate prints that as `NOT PROVEN` and the shortfall is carried below.**

- [x] **3 — the coordinate graph** (R2)
      `space/Graph.hx`: `Coord`, `CoordKind`, `coords(ref)`, `literalCost(ref, coord)`, `base(ref)`.
      Gate: coordinate count `= 4·boxes` and the `L₀` total, exact integers, per corpus document; box-order
      independence asserted by shuffling one `Ref` and comparing byte-identical graphs.
      **Ran: `4·boxes` on 3/3; `L₀` 650 / 500 / 432; reversed box order yields a byte-identical graph and
      a byte-identical derived system on 3/3.**

- [x] **4 — the family interface and the six seed members** (R3)
      `space/Fam.hx` (interface + registry) and `space/fams/` — `Align`, `Ratio`, `Rhythm`, `Sym`, `Hold`,
      `Axis`. One file each; none reads the deriver or another family.
      Gate: per-family candidate counts on a fixed `Ref`; every `res >= 0`; the registry mutation check —
      drop the last entry, watch the derived system change with every deriver source byte-unchanged.
      **Ran on `grid-modular`: align 2808, ratio 10400, rhythm 790, sym 784, hold 0, axis 830 candidates;
      0 negative residuals across all six. Registry 6→5: 17 lines of the derived systems moved,
      `Derive.hx` byte-identical.**

- [x] **5 — MDL derivation** (R4)
      `space/Derive.hx`: sort by the total order in R4.3, union-find, spanning forest, return `Sys`.
      Gate: `L <= L₀` printed per document with the compression ratio; idempotence; byte parity across
      `--interp`, `--js`, `--cpp`.
      **Ran: `L/L₀` = 918 / 874 / 935 per mille; idempotent 3/3; 146 lines of derived systems byte-identical
      across all three targets.**

- [x] **6 — the recovery gate** (R5)
      `space/tests/Author.hx`: lay a `Ref` out from a stated system. Run `derive` on it. Assert the stated
      family set returns exactly, residual zero, on all three shapes from task 2.
      Gate: `recover 3/3, residual 0, families exact`, plus the `NOT PROVEN:` line for the traced corpus.
      **Ran: `recover 3/3, residual 0, families exact` — `rhythm(300)` 7/7, `hold(240)` 12/12,
      `axis(750)` 5/5.**

- [x] **7 — wire the subsystem gate**
      `space/verify_space.sh` runs tasks 1–6's checks in order and exits non-zero on any. Root `verify.sh`
      calls it. No gate in this repo passes because a string exists.
      Gate: the script fails when each check is falsified by name — six deliberate breakages, six red runs.
      **Ran: `falsified 6/6` — canon, role, order, residual, registry, recovery. Each breakage is applied
      to a copy of the tree, so the working tree is never touched.**

## Findings

- **R4 as specified does not run.** It priced no parameter, so `rhythm` could pick an interval per pair
  and explain a document at residual zero while meaning nothing. Pricing a parameter at its full width is
  the mirror failure: four of the six families become unselectable at any frame size. Resolved by a derived
  parameter dictionary — **S10**. This is the load-bearing correction of the wave.
- **An edge reads more than its parent.** An alignment to a right edge reads a width; a slope reads two
  cross-axis positions. `Edge` gained `ctx` and the deriver refuses cycles over `from ∪ ctx` — **S11**.
  The cost is R4.3's exactness: minimality is proven only where every accepted edge has empty `ctx`, and
  every document in the corpus currently prints `greedy`, not `proven`.
- **Two families must not price one geometry.** A rhythm of interval zero, a mirror about one source
  position, and a slope of zero are all alignments; each undercut `align` on price and reported the wrong
  relation. Each family now excludes its own degenerate case (R3.7), and `axis` additionally requires
  three collinear boxes — any two points are collinear, so a two-point slope is not evidence.
- **Residuals are in half trace units.** A centreline is `2p + s`, odd for an odd-sized box. Rounding it
  would make "residual 0" mean "close enough".
- **`bits` is an integer doubling loop, not `ceil(log2)` in `Float`.** D76 parity holds by construction.
- **`hold` finds nothing in `grid-modular`.** Correct: that document has no nesting. It is why the corpus
  needs all three shapes.

## Carried

- **The corpus is authored, not traced.** All three documents under `space/corpus/` were composed here,
  not measured off a design. The gate prints this as `NOT PROVEN` on every run. Closing it is data work,
  not code work: a traced document is a file drop, and the build embeds `space/corpus/*.json` at compile
  time so nothing else changes. **Q2 (corpus size) stays open until that happens.**
- **Minimality is greedy, not proven, on every current document.** See S11.

## Parked (user sittings)

- **DECIDE** — promote or veto S5, S6, S7, S8, S9 in `DOCS/DECISIONS.md`, and S10, S11 with them. S5 is
  this change's load-bearing claim; a veto reverts the spec the same turn and tasks 3–6 with it.
- **DECIDE** — Q1: name one concrete "frontend wizard challenge". Blocks no wave-1 task; blocks any surface.
- **REVIEW** — `DOCS/SPACE.mdx` reads as the one document, or it is respecced.

## Not in this change

Ink map, slot ranking, any surface, computer vision, NLP role matching, a general solver, a seventh family.
Reasons in `proposal.md` §Non-goals.
