package space.fams;

import space.Ir;
import space.Graph;

/**
  `sym` — a position is the reflection of another about an axis.

  The axis is derived, not assumed: the page centreline is one candidate among
  many, and a design mirrored about a line two thirds across is as symmetric as
  one mirrored about its middle. The parameter is the axis position in half
  trace units — doubled so a mirror line falling between two units is exact
  rather than rounded, which is the common case for an even reflection.

  `pred = param - pos(F)`, in half units `2*(param - pos(F))`. The reflection is
  of the near edges, not of the whole box; a mirrored pair of unequal size
  differs from a whole-box reflection by a constant, and that constant is
  absorbed by the derived axis rather than by a second parameter. One free
  parameter per family is the rule that keeps pricing honest.

  Symmetry compresses only when the same axis serves several pairs, which is
  exactly when a design is symmetric. A single mirrored pair pays full price and
  is refused, correctly.
**/
class Sym {
  public static function def():space.Fam.FamDef {
    return {name: "sym", cost: 0, free: true, edges: edges};
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    for (ax in [X, Y]) {
      var pk = Graph.posKind(ax);
      // A reflection is only a reflection if it reverses an order, which takes
      // two source positions. One source and many targets is a translation
      // wearing a mirror's clothes — `hold` and `rhythm` already price that,
      // and admitting it here would report a symmetry where a design has an
      // inset. Only axes serving two or more distinct sources enter the
      // vocabulary; the page centreline enters unconditionally, as a prior.
      var srcs = new Map<Int, Array<Int>>();
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var pf = Graph.pos(f, ax);
        var pt = Graph.pos(t, ax);
        if (pf == pt) continue;
        var a = srcs.get(pf + pt);
        if (a == null) { a = []; srcs.set(pf + pt, a); }
        if (a.indexOf(pf) < 0) a.push(pf);
      }
      var vocab = [ax == X ? ref.frame.w : ref.frame.h];   // the page centreline, doubled
      for (s in srcs.keys()) if (srcs.get(s).length >= 2) vocab.push(s);
      vocab = Graph.uniq(vocab);
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var pf = Graph.pos(f, ax);
        var pt = Graph.pos(t, ax);
        // Two boxes at one position are aligned, not mirrored. Leaving the
        // degenerate reflection out keeps each geometry priced by one family.
        if (pf == pt) continue;
        for (p in Graph.near(vocab, pf + pt)) {
          out.push({
            fam: "sym",
            from: {box: f.id, k: pk},
            to: {box: t.id, k: pk},
            ctx: [],
            param: p,
            res: Graph.abs(2 * (p - pf) - 2 * pt)
          });
        }
      }
    }
    return out;
  }
}
