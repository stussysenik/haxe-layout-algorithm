package space.fams;

import space.Ir;
import space.Graph;

/**
  `ratio` — one dimension drawn from another by a proportion.

  The proportion comes from a closed vocabulary, per-mille, and that is the
  family's entire claim: a design's proportions are a small named set (halves,
  thirds, quarters, the golden section, the root-two rectangle), not an
  arbitrary real. A layout whose widths relate by 0.6837 does not have a ratio
  system; it has coordinates. Pricing at `bits(16) = 4` rather than by
  dictionary says so — a member of the vocabulary is cheap, everything else is
  not expressible.

  Both directions and both axes are candidates: a height may be drawn from a
  width. Squares and columns of equal measure are the `1000` entry.
**/
class Ratio {
  /** Ascending, deduplicated, and closed. A seventh proportion is a decision. **/
  public static final VOCAB = [
    250,   // 1:4
    333,   // 1:3
    500,   // 1:2
    618,   // golden, minor
    667,   // 2:3
    707,   // 1:√2
    750,   // 3:4
    1000,  // 1:1
    1333,  // 4:3
    1414,  // √2:1
    1500,  // 3:2
    1600,  // 8:5
    1618,  // golden, major
    2000,  // 2:1
    3000,  // 3:1
    4000   // 4:1
  ];

  public static function def():space.Fam.FamDef {
    return {name: "ratio", cost: Graph.bits(VOCAB.length), free: false, edges: edges};
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    var cs = new Array<Coord>();
    for (b in bs) { cs.push({box: b.id, k: Cw}); cs.push({box: b.id, k: Ch}); }
    for (f in cs) for (t in cs) {
      if (f.box == t.box && f.k == t.k) continue;
      var vf = Graph.value(ref, f);
      var vt = Graph.value(ref, t);
      for (r in VOCAB) {
        out.push({
          fam: "ratio",
          from: f,
          to: t,
          ctx: [],
          param: r,
          res: Graph.abs(Graph.divRound(2 * vf * r, 1000) - 2 * vt)
        });
      }
    }
    return out;
  }
}
