package space.fams;

import space.Ir;
import space.Graph;

/**
  `align` — one box's edge or centreline sits on another's, on one axis.

  Three anchors per box per axis: near (left/top), centre, far (right/bottom).
  Nine ordered selector pairs, which is the whole closed vocabulary and the
  reason `cost` is `bits(9) = 4` rather than a dictionary entry.

  Everything is computed in half trace units. A centre is `2p + s`, an odd
  number for an odd-sized box; halving it would round a real relation into an
  approximate one and make "residual 0" a lie.

  Anchors other than *near* read a size coordinate, and that coordinate is
  declared in `ctx`. An edge that predicts `T.x` from `F`'s right edge cannot be
  decoded before `F.w` is known, and the deriver refuses the edge if honouring
  that would make `T.x` its own ancestor.
**/
class Align {
  public static function def():space.Fam.FamDef {
    return {name: "align", cost: Graph.bits(9), free: false, edges: edges};
  }

  static function anchor2(p:Int, s:Int, sel:Int):Int {
    return switch sel { case 0: 2 * p; case 1: 2 * p + s; case _: 2 * (p + s); }
  }

  public static function edges(ref:Ref):Array<Edge> {
    var out = new Array<Edge>();
    var bs = Graph.sortedBoxes(ref);
    for (ax in [X, Y]) {
      var pk = Graph.posKind(ax);
      var sk = Graph.sizeKind(ax);
      for (f in bs) for (t in bs) {
        if (f.id == t.id) continue;
        var pf = Graph.pos(f, ax);
        var sf = Graph.size(f, ax);
        var pt = Graph.pos(t, ax);
        var st = Graph.size(t, ax);
        for (a in 0...3) for (b in 0...3) {
          var pred = anchor2(pf, sf, a) - (b == 0 ? 0 : b == 1 ? st : 2 * st);
          var ctx = new Array<Coord>();
          if (a != 0) ctx.push({box: f.id, k: sk});
          if (b != 0) ctx.push({box: t.id, k: sk});
          out.push({
            fam: "align",
            from: {box: f.id, k: pk},
            to: {box: t.id, k: pk},
            ctx: ctx,
            param: a * 3 + b,
            res: Graph.abs(pred - 2 * pt)
          });
        }
      }
    }
    return out;
  }
}
