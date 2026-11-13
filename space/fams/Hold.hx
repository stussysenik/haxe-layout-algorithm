package space.fams;

import space.Ir;
import space.Graph;

/**
  `hold` — a box sits inside another at a constant inset.

  Two shapes, because a container constrains both edges and the two are not the
  same relation. The near shape explains a position: `T.x = C.x + inset`. The
  far shape explains a *size*: `T.w = C.w - inset - (T.x - C.x)`, which is the
  right edge holding its distance, and it reads the two positions it subtracts —
  declared in `ctx`, so a forest that used them cannot also derive them from
  this edge.

  One vocabulary serves both shapes on both axes, which is the family's real
  claim: a padded container uses *one* inset at left, right, top and bottom, so
  four relations share one dictionary entry. A container whose four insets all
  differ is not holding anything; it is four coordinates.

  Candidates are restricted to geometric containment. A relation between boxes
  that do not nest is `align` or `rhythm`, and letting `hold` propose it would
  price the same geometry twice.
**/
class Hold {
  public static function def():space.Fam.FamDef {
    return {name: "hold", cost: 0, free: true, edges: edges};
  }

  static function holds(c:Box, t:Box):Bool {
    if (c.id == t.id) return false;
    if (c.w * c.h <= t.w * t.h) return false;
    return c.x <= t.x && c.y <= t.y && c.x + c.w >= t.x + t.w && c.y + c.h >= t.y + t.h;
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    var pairs = new Array<{c:Box, t:Box}>();
    for (c in bs) for (t in bs) if (holds(c, t)) pairs.push({c: c, t: t});

    var vocab = new Array<Int>();
    for (p in pairs) for (ax in [X, Y]) {
      vocab.push(Graph.pos(p.t, ax) - Graph.pos(p.c, ax));
      vocab.push((Graph.pos(p.c, ax) + Graph.size(p.c, ax)) - (Graph.pos(p.t, ax) + Graph.size(p.t, ax)));
    }
    vocab = Graph.uniq(vocab);
    if (vocab.length == 0) return out;

    for (p in pairs) for (ax in [X, Y]) {
      var pk = Graph.posKind(ax);
      var sk = Graph.sizeKind(ax);
      var pc = Graph.pos(p.c, ax);
      var sc = Graph.size(p.c, ax);
      var pt = Graph.pos(p.t, ax);
      var st = Graph.size(p.t, ax);

      for (v in Graph.near(vocab, pt - pc)) out.push({
        fam: "hold",
        from: {box: p.c.id, k: pk},
        to: {box: p.t.id, k: pk},
        ctx: [],
        param: v,
        res: Graph.abs(2 * (pc + v) - 2 * pt)
      });

      for (v in Graph.near(vocab, (pc + sc) - (pt + st))) out.push({
        fam: "hold",
        from: {box: p.c.id, k: sk},
        to: {box: p.t.id, k: sk},
        ctx: [{box: p.c.id, k: pk}, {box: p.t.id, k: pk}],
        param: v,
        res: Graph.abs(2 * (pc + sc - v - pt) - 2 * st)
      });
    }
    return out;
  }
}
