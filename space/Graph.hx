package space;

import space.Ir;

/**
  Stage 2 — a `Ref` read as a set of coordinates and their literal prices.

  The graph carries no ordering assumption about boxes (R2.3): coordinates come
  out sorted by box id, so two `Ref`s differing only in box order produce
  byte-identical graphs. `verify_space.sh` proves this by shuffling a document
  and diffing.
**/
class Graph {
  /**
    `ceil(log2(n))` — the bits to name one value out of `n`.

    R2.2 specified this in `Float` and clamped. It is computed by integer
    doubling instead: `Math.log(8)/Math.log(2)` is not guaranteed to land on
    3.0, and the direction it misses by is the target's business, not the
    spec's. Doubling is exact on every target for the magnitudes here
    (frame dimensions, residuals), so parent D76's parity law holds by
    construction rather than by clamping after the fact.
  **/
  public static function bits(n:Int):Int {
    if (n <= 1) return 0;
    var b = 0;
    var v = 1;
    while (v < n) { v = v * 2; b++; }
    return b;
  }

  public static function abs(n:Int):Int return n < 0 ? -n : n;

  public static function axisOf(k:CoordKind):Axis {
    return switch k { case Cx | Cw: X; case Cy | Ch: Y; }
  }

  /** Box ids, ascending. The one place box order is decided. **/
  public static function ids(ref:Ref):Array<String> {
    var out = [for (b in ref.boxes) b.id];
    haxe.ds.ArraySort.sort(out, Lex.strCmp);
    return out;
  }

  /** R2.1 — `4 * boxes` coordinates in a deterministic order. **/
  public static function coords(ref:Ref):Array<Coord> {
    var out = new Array<Coord>();
    for (id in ids(ref)) {
      out.push({box: id, k: Cx});
      out.push({box: id, k: Cy});
      out.push({box: id, k: Cw});
      out.push({box: id, k: Ch});
    }
    return out;
  }

  public static function boxOf(ref:Ref, id:String):Null<Box> {
    for (b in ref.boxes) if (b.id == id) return b;
    return null;
  }

  public static function value(ref:Ref, c:Coord):Int {
    var b = boxOf(ref, c.box);
    if (b == null) return 0;
    return switch c.k { case Cx: b.x; case Cy: b.y; case Cw: b.w; case Ch: b.h; }
  }

  /** The span a coordinate is drawn from: the frame's extent on its axis. **/
  public static function range(ref:Ref, k:CoordKind):Int {
    return axisOf(k) == X ? ref.frame.w : ref.frame.h;
  }

  /** R2.2 — what one coordinate costs with no relation explaining it. **/
  public static function literalCost(ref:Ref, c:Coord):Int return bits(range(ref, c.k));

  /** R4.4 — `L0`, the all-literal baseline every derived system is judged against. **/
  public static function base(ref:Ref):Int {
    var t = 0;
    for (c in coords(ref)) t += literalCost(ref, c);
    return t;
  }

  /**
    Axis-indexed accessors. Families are written once per concept rather than
    once per axis: `align` is one routine run twice, not an X routine beside a
    near-identical Y routine.
  **/
  public static function posKind(a:Axis):CoordKind return a == X ? Cx : Cy;

  public static function sizeKind(a:Axis):CoordKind return a == X ? Cw : Ch;

  public static function pos(b:Box, a:Axis):Int return a == X ? b.x : b.y;

  public static function size(b:Box, a:Axis):Int return a == X ? b.w : b.h;

  /** Boxes in id order. Every family iterates this, never `ref.boxes`. **/
  public static function sortedBoxes(ref:Ref):Array<Box> {
    var out = ref.boxes.copy();
    haxe.ds.ArraySort.sort(out, function(p, q) return Lex.strCmp(p.id, q.id));
    return out;
  }

  /** Ascending, deduplicated. A family's parameter vocabulary is built with this. **/
  public static function uniq(xs:Array<Int>):Array<Int> {
    var s = xs.copy();
    haxe.ds.ArraySort.sort(s, function(p, q) return p < q ? -1 : (p > q ? 1 : 0));
    var out = new Array<Int>();
    for (v in s) if (out.length == 0 || out[out.length - 1] != v) out.push(v);
    return out;
  }

  /**
    Round-half-up integer division, positive divisor. Per-mille parameters are
    the only place the engine divides; doing it here keeps the rounding rule in
    one file, so `ratio` and `axis` cannot disagree about a half.
  **/
  public static function divRound(a:Int, b:Int):Int {
    var n = a;
    var d = b;
    if (d < 0) { n = -n; d = -d; }
    var half = Std.int(d / 2);
    return n >= 0 ? Std.int((n + half) / d) : -Std.int((-n + half) / d);
  }

  /**
    `x` and its immediate neighbours in an ascending vocabulary.

    Every unbounded family predicts monotonically in its parameter, so among all
    vocabulary values only the exact fit and the two values adjacent to it can
    ever produce the smallest residual. Emitting three candidates per pair
    instead of the whole vocabulary drops the candidate count by two orders of
    magnitude and provably discards nothing selectable: a farther value has a
    strictly larger residual than the neighbour on its side, and costs no less.
  **/
  public static function near(v:Array<Int>, x:Int):Array<Int> {
    var i = 0;
    while (i < v.length && v[i] < x) i++;
    var out = new Array<Int>();
    if (i - 1 >= 0) out.push(v[i - 1]);
    if (i < v.length) out.push(v[i]);
    if (i + 1 < v.length) out.push(v[i + 1]);
    if (out.indexOf(x) < 0) out.push(x);
    return uniq(out);
  }

  /**
    Total order over edges (R4.3, extended by the parameter dictionary).
    Ties broken all the way down to `param`, so the accepted forest is identical
    across targets and across runs. `cost` is supplied by the deriver because it
    depends on the dictionary, which is not a property of the edge.
  **/
  public static function edgeCmp(ca:Int, a:Edge, cb:Int, b:Edge):Int {
    if (ca != cb) return ca < cb ? -1 : 1;
    var c = Lex.strCmp(a.fam, b.fam);
    if (c != 0) return c;
    c = Lex.strCmp(Lex.key(a.from), Lex.key(b.from));
    if (c != 0) return c;
    c = Lex.strCmp(Lex.key(a.to), Lex.key(b.to));
    if (c != 0) return c;
    if (a.param != b.param) return a.param < b.param ? -1 : 1;
    if (a.res != b.res) return a.res < b.res ? -1 : 1;
    return 0;
  }
}
