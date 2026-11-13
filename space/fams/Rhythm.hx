package space.fams;

import space.Ir;
import space.Graph;

/**
  `rhythm` — a position repeated at a constant interval.

  A column grid is this family and nothing more: twelve columns are eleven
  rhythm edges carrying one interval. The interval is unbounded, so the family
  declares `free` and lets the deriver price it — which is the mechanism that
  makes a grid compress and a coincidence not. One interval used once costs its
  full width in bits and never beats writing the coordinate down; the same
  interval used eleven times is entered in the derived dictionary once and each
  use after that costs an index.

  The candidate vocabulary is every pairwise distance in the document, and each
  pair is offered its exact distance plus the two adjacent vocabulary values —
  the near-miss column that a dictionary interval explains at a residual of one
  or two half-units.
**/
class Rhythm {
  public static function def():space.Fam.FamDef {
    return {name: "rhythm", cost: 0, free: true, edges: edges};
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    for (ax in [X, Y]) {
      var pk = Graph.posKind(ax);
      var vocab = new Array<Int>();
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var d = Graph.pos(t, ax) - Graph.pos(f, ax);
        if (d != 0) vocab.push(d);
      }
      vocab = Graph.uniq(vocab);
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var pf = Graph.pos(f, ax);
        var pt = Graph.pos(t, ax);
        // An interval of zero is an alignment. Two families pricing one
        // geometry would let the cheaper one shadow the other, and the derived
        // system would name the wrong relation.
        if (pf == pt) continue;
        for (p in Graph.near(vocab, pt - pf)) {
          if (p == 0) continue;
          out.push({
            fam: "rhythm",
            from: {box: f.id, k: pk},
            to: {box: t.id, k: pk},
            ctx: [],
            param: p,
            res: Graph.abs(2 * (pf + p) - 2 * pt)
          });
        }
      }
    }
    return out;
  }
}
