# space — spec

Stages 1–3 of `DOCS/SPACE.mdx` §3. Headless: zero DOM, zero renderer knowledge.

Arithmetic law (parent D76): Haxe `Int` wraps on `cpp` and promotes to a double on `js`. Any product,
ratio or logarithm is computed in `Float` and clamped to an `Int` before it enters a record, so
`cpp == js == eval` byte parity holds over every number this spec names.

---

## R1 — `Ref` is the traced document

```haxe
enum Axis { X; Y; }

// Chosen in task 1 from the first three corpus documents. Q3 is closed.
enum Role { RTitle; RSub; RBody; RCaption; RImage; RRule; RMark; RFolio; RHold; RField; }

typedef Frame = { final w:Int; final h:Int; }

typedef Box = {
  final id:String;     // unique within a Ref, from the closed lexicon (D53)
  final role:Role;
  final x:Int; final y:Int; final w:Int; final h:Int;   // trace units, origin top-left
  final ink:Int;       // per-mille coverage of the box's own area, 0..1000
}

typedef Ref = {
  final id:String;     // corpus name, e.g. "brockmann-1958-beethoven"
  final frame:Frame;
  final boxes:Array<Box>;
}
```

1. A `Ref` SHALL serialize canonically (parent canon 2, RFC 8785-style): sorted keys, no floats,
   byte-stable, human-diffable.
2. A `Ref` SHALL round-trip: `parse(emit(r)) == r`, byte-identical, on every corpus document.
3. A parse failure SHALL return a path-qualified refusal, never a partial `Ref` and never null.
4. Corpus documents live under `space/corpus/` and are data. Adding one SHALL NOT require a code change.
5. `Role`'s members SHALL be chosen from the first three traced references and no earlier. A member
   added later enters by decision, like a script name (D53).

**Gate:** round-trip N/0 over the corpus; one deliberately malformed document refused with its path.

---

## R2 — a `Ref` is a graph of coordinates

The derivable unit is a **coordinate**, not a box. Each box contributes four: `x`, `y`, `w`, `h`.

```haxe
typedef Coord = { final box:String; final k:CoordKind; }
enum CoordKind { Cx; Cy; Cw; Ch; }
```

1. `coords(ref)` SHALL return `4 * ref.boxes.length` coordinates in a deterministic order.
2. Every coordinate SHALL have a **literal cost**: `bits(range)` where `range` is `frame.w` for `Cx`/`Cw`
   and `frame.h` for `Cy`/`Ch`, and `bits(n) = ceil(log2(n))` computed by integer doubling —
   `while (v < n) { v *= 2; b++ }`. Not `Float`: `log(8)/log(2)` is not guaranteed to land on 3.0 and the
   direction it misses by is the target's business, so the doubling loop is what makes D76's parity law
   hold by construction rather than by clamping after the fact.
3. The graph SHALL carry no ordering assumption about boxes: two `Ref`s differing only in box order
   SHALL produce identical graphs.

**Gate:** coordinate count and literal-cost total are exact integers, asserted per corpus document.

---

## R3 — a family proposes edges and prices them

```haxe
typedef Edge = {
  final fam:String;        // family name, closed lexicon
  final from:Coord;        // the coordinate that explains
  final to:Coord;          // the coordinate explained
  final ctx:Array<Coord>;  // other coordinates the prediction reads
  final param:Int;         // family-specific; per-mille where the concept is fractional
  final res:Int;           // residual in half trace units, always >= 0
}

typedef Fam = {
  final name:String;
  final cost:Int;                        // bits for one instance's own selector
  final free:Bool;                       // param unbounded: priced by the derived dictionary
  final edges:Ref -> Array<Edge>;        // candidate generation, deterministic
}
```

1. A family SHALL expose exactly `name`, `cost`, `free`, and `edges`. It SHALL NOT read the deriver, the
   corpus, or another family.
2. `edges(ref)` SHALL be deterministic and order-stable: the same `Ref` yields the same array, byte-identical.
3. `res` SHALL be the exact non-negative deviation, in **half** trace units, between the coordinate the edge
   predicts and the coordinate the `Ref` records. Halves because a centreline is `2p + s`, odd for an
   odd-sized box; rounding it would make "residual 0" mean "close enough". A family that cannot state a
   residual is not a family.
6. `ctx` SHALL list every coordinate the prediction reads besides `from`. An alignment to a box's right
   edge reads that box's width; a slope reads both boxes' cross-axis positions. Without `ctx` the forest
   would claim to decode `to` from `from` alone and be lying, and the acyclicity check in R4 would not
   see the dependency it must refuse.
7. Two families SHALL NOT price one geometry. A rhythm of interval zero, a mirror about a single source
   position, a slope of zero, and a slope supported by fewer than three boxes are all alignments or
   translations; each family excludes them, or the cheaper family shadows the truer one and the derived
   system names the wrong relation.
4. The six seed members SHALL be:

   | name | explains | `param` | residual |
   |---|---|---|---|
   | `align` | one coordinate from another on the same axis | edge pair selector | \|predicted − actual\| |
   | `ratio` | `Cw`/`Ch` from another `Cw`/`Ch` | ratio, per-mille, from a closed vocabulary | \|predicted − actual\| |
   | `rhythm` | a coordinate from an earlier one at a repeated interval | interval, trace units | \|predicted − actual\| |
   | `sym` | a coordinate from its reflection about a derived axis | axis position, trace units | \|predicted − actual\| |
   | `hold` | a coordinate from its container's, at a constant inset | inset, trace units | \|predicted − actual\| |
   | `axis` | a coordinate from collinearity at an angle | angle, per-mille of a turn | \|predicted − actual\| |

5. A family registry SHALL be a loadable (parent D55). Adding a seventh family SHALL touch no file the
   deriver owns.

**Gate:** per family, candidate count on a fixed `Ref` is an exact integer; every emitted `res` is `>= 0`;
mutation check — deleting the registry's last entry changes the derived system and changes no deriver source.

---

## R4 — derivation is a minimum spanning forest over coordinates

The description length of a candidate system `S` over `Ref` is:

```
L(S) = dictCost(S)
     + Σ(e ∈ S) [ nfam + ptr(e) + fam(e).cost + paramBits(e, S) + bits(2·e.res + 1) ]
     + Σ(c ∉ explained(S)) literalCost(c)

nfam        = bits(|registry|)
ptr(e)      = bits(|boxes|) + (e.from.k == e.to.k ? 0 : 2)
paramBits   = 0 for a closed vocabulary (already in fam.cost);
              bits(|dict[fam]|) if the value is in the derived dictionary;
              bits(|param| + 1) + 1 otherwise
dictCost    = Σ over dictionary entries of bits(|v| + 1) + 1
```

An edge pays for itself by removing a coordinate that would otherwise be encoded literally.

1. Each coordinate SHALL be explained by **at most one** edge. A coordinate with no incoming edge is a
   root and is encoded at its literal cost.
2. The derived system SHALL minimise `L`. Because every coordinate may be a root, a spanning forest
   always exists, so **`derive` has no unsatisfiable state**. This is the whole answer to parent D77:
   over-constraint raises `L`; it never returns "no solution".
3. An unbounded parameter SHALL be priced by a **derived dictionary**, not by `fam.cost`. Pricing it at
   nothing lets `rhythm` set its interval per pair, score zero everywhere, and explain nothing; pricing it
   at full width makes `rhythm`, `sym`, `hold` and `axis` unselectable at any frame size. Repetition is
   what is being measured: a value used once is a coordinate, a value used eleven times is the design's
   vocabulary. The dictionary SHALL be capped at the largest size where `nfam + ptr + bits(size)` stays
   under the cheapest literal — derived, not chosen — and its size SHALL be selected by measuring `L` at
   each candidate size rather than by argument.
4. `derive` SHALL be exact where it can be and SHALL say so where it cannot. Edges are taken in ascending
   `(cost, seed frequency descending, fam, from.box, from.k, to.box, to.k, param, res)` — a total order,
   so the result is byte-stable across targets and across runs. With `ctx` empty on every accepted edge
   the result is a minimum spanning forest and the optimum is exact; where an accepted edge carries
   context the dependency structure is a hypergraph and the greedy is deterministic but not provably
   minimal. The gate SHALL print which case each document is in.
5. `derive` SHALL return the edge set, the dictionary, `L`, and the literal baseline `L₀ = Σ literalCost(c)`.
   The **compression ratio** `L / L₀` is the repo's headline number: a recovered system compresses, a
   coincidence does not.
6. Derivation SHALL NOT consult `Role`. A system is geometric; roles belong to the wave-2 query.

```haxe
typedef Dict = { final fam:String; final v:Int; }

typedef Sys = {
  final ref:String;
  final dict:Array<Dict>;    // the derived vocabulary, sorted by family then value
  final edges:Array<Edge>;   // the accepted forest, in the order above
  final bits:Int;            // L
  final base:Int;            // L0
}
```

**Gate:** `L <= L₀` on every corpus document, with the value printed; `derive` is idempotent and
byte-identical across `--interp`, `--js` and `--cpp`.

---

## R5 — the recovery gate

The change is proven when derivation recovers a system that was *authored*, not merely one that scores well.

1. A generator SHALL produce a `Ref` from a stated system — a chosen family set with chosen parameters —
   by laying boxes out from it.
2. `derive` run on that `Ref` SHALL return the stated family set, exactly: same families, same parameters,
   zero residual.
3. This SHALL hold on ≥3 authored systems of differing shape, at minimum one modular grid, one asymmetric
   nesting, and one non-orthogonal axis.
4. The gate SHALL print what it did not prove (parent Face Law): recovery on authored systems is not
   recovery on historical references, and the corpus number stands beside it unclaimed.

**Gate:** `recover 3/3, residual 0, families exact` — and a printed `NOT PROVEN:` line for the traced corpus.
