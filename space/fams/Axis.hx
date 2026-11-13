package space.fams;

import space.Ir;
import space.Graph;

/**
  `axis` — collinearity at an angle. Two boxes lie on one line that is not
  horizontal or vertical.

  The parameter is the line's slope in per-mille: units of the explained axis
  per thousand units of the cross axis. Predicting `T.x` from `F.x` needs the
  distance travelled along the cross axis, so both boxes' `y` are read and
  declared in `ctx`. This is the only family whose prediction crosses axes, and
  it is why `ctx` exists on `Edge` at all: without it the forest would claim to
  decode an `x` from an `x` while quietly consuming two `y`s.

  Both directions are generated and share one dictionary, so a design built on a
  single oblique carries one entry rather than two. A slope used once costs its
  full width and loses to the literal — an accidental diagonal through two boxes
  is not an axis.
**/
class Axis {
  public static function def():space.Fam.FamDef {
    return {name: "axis", cost: 0, free: true, edges: edges};
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    // Any two boxes are collinear, so a slope read off one pair is not
    // evidence of anything. A slope enters the vocabulary only when three or
    // more boxes sit on it exactly — the definition of an axis, and the reason
    // a near-horizontal accident of one pair cannot undercut `align`.
    var on = new Map<Int, Array<String>>();
    for (ax in [X, Y]) {
      var cx = ax == X ? Y : X;
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var d = Graph.pos(t, cx) - Graph.pos(f, cx);
        if (d == 0) continue;
        var s = Graph.divRound(1000 * (Graph.pos(t, ax) - Graph.pos(f, ax)), d);
        if (s == 0) continue;
        if (Graph.pos(f, ax) + Graph.divRound(d * s, 1000) != Graph.pos(t, ax)) continue;
        var a = on.get(s);
        if (a == null) { a = []; on.set(s, a); }
        if (a.indexOf(f.id) < 0) a.push(f.id);
        if (a.indexOf(t.id) < 0) a.push(t.id);
      }
    }
    var vocab = new Array<Int>();
    for (s in on.keys()) if (on.get(s).length >= 3) vocab.push(s);
    vocab = Graph.uniq(vocab);
    if (vocab.length == 0) return out;

    for (ax in [X, Y]) {
      var cx = ax == X ? Y : X;
      var pk = Graph.posKind(ax);
      var ck = Graph.posKind(cx);
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var d = Graph.pos(t, cx) - Graph.pos(f, cx);
        if (d == 0) continue;
        var pf = Graph.pos(f, ax);
        var pt = Graph.pos(t, ax);
        for (s in Graph.near(vocab, Graph.divRound(1000 * (pt - pf), d))) {
          // A slope of zero is an alignment carried across a distance. Letting
          // `axis` price it would shadow `align` and `rhythm` and report an
          // oblique where the design has a straight edge.
          if (s == 0) continue;
          out.push({
            fam: "axis",
            from: {box: f.id, k: pk},
            to: {box: t.id, k: pk},
            ctx: [{box: f.id, k: ck}, {box: t.id, k: ck}],
            param: s,
            res: Graph.abs(2 * pf + Graph.divRound(2 * d * s, 1000) - 2 * pt)
          });
        }
      }
    }
    return out;
  }
}
