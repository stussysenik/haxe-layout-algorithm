package space;

import space.Ir;

/**
  Stage 3 — the minimum-description-length derivation.

  A document costs `L0` bits if every coordinate is written down. A relation
  pays for itself when naming the family, pointing at the parent, spelling the
  parameter and encoding the leftover residual costs less than the coordinate it
  replaces. The derived system is the set of relations that survives that test,
  and `L / L0` is the repo's headline number: a recovered system compresses, a
  coincidence does not.

  Over-constraint has no representation here. Every coordinate may be a root, so
  a forest always exists and `derive` has no unsatisfiable state — the whole
  answer to parent D77. A system that over-determines a layout does not fail; it
  reports a larger `L` and a named family carrying the residual.

  ## What an edge costs

      nfam        bits to name the family among the registry
      ptr         bits to name the parent box, plus 2 if the parent's kind
                  differs from the child's (`ratio` is the only family where it can)
      fam.cost    the family's own selector, for a closed vocabulary
      param       an index into the derived dictionary, or the value's full width
      residual    bits(2*res + 1)

  ## The dictionary, and why the spec needed it

  R4 as written priced no parameter. Under that reading `rhythm` sets its
  interval to whatever distance separates any two boxes, scores a zero residual
  everywhere, and derivation returns a system that explains everything and means
  nothing. Pricing a parameter at its full width is the opposite failure: a
  gutter costs as much as the coordinate it explains, so `rhythm`, `sym`, `hold`
  and `axis` can never be selected and only the two closed-vocabulary families
  survive.

  Both readings are wrong for the same reason: repetition is the thing being
  measured. A value used once is a coordinate wearing a relation's clothes; a
  value used eleven times is the design's vocabulary. So a derived system
  carries a small dictionary, paid for once, and its entries are indexed for
  free — `bits(1) = 0` when a design has one gutter. The dictionary's size is
  capped by arithmetic rather than by taste: an entry only helps while
  `nfam + ptr + bits(size)` stays under the cheapest literal, which at these
  frame widths allows four.

  ## What is proven and what is not

  With `ctx` empty on every edge the accepted set is a minimum spanning forest
  and Kruskal returns the exact optimum. `align` reading a width and `axis`
  reading two cross-axis positions make the dependency structure a hypergraph,
  where the greedy is deterministic and byte-stable but not provably optimal.
  The gate prints the distinction rather than absorbing it: `L <= L0` is
  asserted, optimality is claimed only for documents whose accepted edges carry
  no context.
**/
/** A candidate dictionary entry with its usage count, before ranking. **/
typedef Rank = { final fam:String; final v:Int; final n:Int; }

class Derive {
  static inline var ROUNDS = 6;

  public static function run(ref:Ref):Sys {
    var fams = Fam.all();
    var cost = new Map<String, Int>();
    var free = new Map<String, Bool>();
    for (f in fams) { cost.set(f.name, f.cost); free.set(f.name, f.free); }
    var nfam = Graph.bits(fams.length);
    var ptrBase = Graph.bits(ref.boxes.length);

    var cs = Graph.coords(ref);
    var lit = new Map<String, Int>();
    var litMin = 0;
    for (c in cs) {
      var v = Graph.literalCost(ref, c);
      lit.set(Lex.key(c), v);
      if (litMin == 0 || v < litMin) litMin = v;
    }

    // The largest dictionary whose index still leaves room for a relation to
    // beat the cheapest literal. Derived, not chosen.
    var cap = 0;
    var m = 1;
    while (m <= 16 && nfam + ptrBase + Graph.bits(m) < litMin) { cap = m; m = m * 2; }

    var cands = collect(ref, fams, cost, nfam, ptrBase, lit);
    var fq = freq(cands, free);

    // Sizes to try, largest first. A dictionary entry is only worth its own
    // width if enough edges reuse it, and how many will reuse it is not known
    // until the forest is built — so the sizes are measured rather than
    // reasoned about, and the smallest `L` wins. Zero is always among them:
    // a document with no repeated vocabulary must be able to say so.
    var sizes = new Array<Int>();
    var k = cap;
    while (k >= 1) { sizes.push(k); k = Std.int(k / 2); }
    sizes.push(0);

    var dict = seed(fq, cap);
    var best:Sys = null;
    var bestSel:Array<Edge> = null;
    var seen = new Map<String, Bool>();
    for (_ in 0...ROUNDS) {
      var moved = false;
      for (n in sizes) {
        var d = prefix(dict, n);
        var sig = show(d);
        if (seen.exists(sig)) continue;
        seen.set(sig, true);
        var sel = greedy(cands, priceAll(cands, cost, free, nfam, ptrBase, d), fq, lit);
        var sys = score(ref, sel, d, cost, free, nfam, ptrBase, lit, cs);
        if (best == null || sys.bits < best.bits) { best = sys; bestSel = sel; moved = true; }
      }
      if (!moved) break;
      dict = build(bestSel, free, cap);
    }
    return best;
  }

  /** The first `n` entries of each family's dictionary, in rank order. **/
  static function prefix(dict:Map<String, Array<Int>>, n:Int):Map<String, Array<Int>> {
    var out = new Map<String, Array<Int>>();
    if (n <= 0) return out;
    for (fam in dict.keys()) {
      var d = dict.get(fam);
      var take = d.length < n ? d.length : n;
      if (take > 0) out.set(fam, d.slice(0, take));
    }
    return out;
  }

  /**
    How many distinct coordinate *pairs* each unbounded value fits exactly.

    This is the seed vocabulary, read off the candidates rather than off a
    trial selection. A first pass that priced every parameter at zero would
    leave the seven encodings of an eight-column row tied, and the tie-break
    would pick a star from the first column instead of a chain — same length,
    no repeated interval, no dictionary, no grid. Counting first makes the
    interval those columns share visible before anything is chosen.

    Pairs, not targets, because a forest can use at most one edge per pair. A
    mirror axis fits both directions of every pair it serves, so counting
    targets would credit a symmetry with twice the reach a forest can spend —
    and an evenly spaced row, which is palindromic by construction, would be
    reported as a symmetry rather than as the rhythm it was laid out from.
  **/
  static function freq(cands:Array<Edge>, free:Map<String, Bool>):Map<String, Int> {
    var seen = new Map<String, Bool>();
    var out = new Map<String, Int>();
    for (e in cands) {
      if (free.get(e.fam) != true || e.res != 0) continue;
      var k = e.fam + "\t" + e.param;
      var a = Lex.key(e.from);
      var b = Lex.key(e.to);
      var s = Lex.strCmp(a, b) <= 0 ? k + "\t" + a + "\t" + b : k + "\t" + b + "\t" + a;
      if (seen.exists(s)) continue;
      seen.set(s, true);
      out.set(k, (out.exists(k) ? out.get(k) : 0) + 1);
    }
    return out;
  }

  static function seed(fq:Map<String, Int>, cap:Int):Map<String, Array<Int>> {
    var xs = new Array<Rank>();
    for (k in fq.keys()) if (fq.get(k) >= 2) {
      var p = k.split("\t");
      xs.push({fam: p[0], v: Std.parseInt(p[1]), n: fq.get(k)});
    }
    return rank(xs, cap);
  }

  /**
    Rank order: most used first, then the shorter value, then the forward one.

    The last two keys are not decoration. An interval and its negation fit the
    same columns equally often, and so do a step and its double; leaving the tie
    to the value's spelling would return a system that runs the chain backwards
    or in leaps, describing the same geometry in a form no reader recognises.
  **/
  static function rank(xs:Array<Rank>, cap:Int):Map<String, Array<Int>> {
    var out = new Map<String, Array<Int>>();
    if (cap <= 0) return out;
    haxe.ds.ArraySort.sort(xs, function(a, b) {
      if (a.n != b.n) return a.n > b.n ? -1 : 1;
      var aa = Graph.abs(a.v), ab = Graph.abs(b.v);
      if (aa != ab) return aa < ab ? -1 : 1;
      if (a.v != b.v) return a.v > b.v ? -1 : 1;
      return Lex.strCmp(a.fam, b.fam);
    });
    for (x in xs) {
      var d = out.get(x.fam);
      if (d == null) { d = []; out.set(x.fam, d); }
      if (d.length < cap) d.push(x.v);
    }
    return out;
  }

  // ---- candidates -----------------------------------------------------------

  /**
    Every family's proposals, minus the ones no pricing could rescue: an edge
    whose residual alone already costs more than the coordinate it would
    explain. The bound is optimistic (it assumes a free dictionary index), so
    nothing selectable is discarded.
  **/
  static function collect(ref:Ref, fams:Array<space.Fam.FamDef>, cost:Map<String, Int>,
      nfam:Int, ptrBase:Int, lit:Map<String, Int>):Array<Edge> {
    var out = new Array<Edge>();
    for (f in fams) for (e in f.edges(ref)) {
      var tk = Lex.key(e.to);
      if (Lex.key(e.from) == tk) continue;
      var self = false;
      for (c in e.ctx) if (Lex.key(c) == tk) self = true;
      if (self) continue;
      var l = lit.get(tk);
      if (l == null) continue;
      var fc = cost.get(e.fam);
      if (fc == null) fc = 0;
      if (nfam + ptr(ptrBase, e) + fc + Graph.bits(2 * e.res + 1) >= l) continue;
      out.push(e);
    }
    return out;
  }

  static function ptr(base:Int, e:Edge):Int return base + (e.from.k == e.to.k ? 0 : 2);

  static function freeBits(v:Int):Int return Graph.bits(Graph.abs(v) + 1) + 1;

  static function priceAll(cands:Array<Edge>, cost:Map<String, Int>, free:Map<String, Bool>,
      nfam:Int, ptrBase:Int, dict:Map<String, Array<Int>>):Array<Int> {
    return [for (e in cands) price(e, cost, free, nfam, ptrBase, dict)];
  }

  /** `dict == null` is pass A: unbounded parameters are free. **/
  static function price(e:Edge, cost:Map<String, Int>, free:Map<String, Bool>,
      nfam:Int, ptrBase:Int, dict:Map<String, Array<Int>>):Int {
    var fc = cost.get(e.fam);
    if (fc == null) fc = 0;
    var p = nfam + ptr(ptrBase, e) + fc + Graph.bits(2 * e.res + 1);
    if (free.get(e.fam) == true) {
      if (dict == null) return p;
      var d = dict.get(e.fam);
      p += (d != null && d.indexOf(e.param) >= 0) ? Graph.bits(d.length) : freeBits(e.param);
    }
    return p;
  }

  // ---- the forest -----------------------------------------------------------

  /**
    Kruskal in the total order of R4.3, extended by `param` so ties cannot be
    broken by the target's sort. An edge is refused when its child is already
    explained, when it costs at least as much as the literal it replaces — which
    is what makes `L <= L0` true by construction rather than by measurement —
    or when accepting it would make the child its own ancestor through `from` or
    through `ctx`.
  **/
  static function greedy(cands:Array<Edge>, prices:Array<Int>, fq:Map<String, Int>,
      lit:Map<String, Int>):Array<Edge> {
    var idx = [for (i in 0...cands.length) i];
    haxe.ds.ArraySort.sort(idx, function(a, b) {
      if (prices[a] != prices[b]) return prices[a] < prices[b] ? -1 : 1;
      // Equal length, so prefer the encoding that reuses vocabulary: it is the
      // one whose dictionary stays small, which the per-edge price cannot see.
      var fa = fq.get(cands[a].fam + "\t" + cands[a].param);
      var fb = fq.get(cands[b].fam + "\t" + cands[b].param);
      if (fa == null) fa = 0;
      if (fb == null) fb = 0;
      if (fa != fb) return fa > fb ? -1 : 1;
      return Graph.edgeCmp(prices[a], cands[a], prices[b], cands[b]);
    });

    var explained = new Map<String, Bool>();
    var deps = new Map<String, Array<String>>();
    var out = new Array<Edge>();
    for (i in idx) {
      var e = cands[i];
      var tk = Lex.key(e.to);
      if (explained.exists(tk)) continue;
      var l = lit.get(tk);
      if (l == null || prices[i] >= l) continue;
      var pre = [Lex.key(e.from)];
      for (c in e.ctx) { var k = Lex.key(c); if (pre.indexOf(k) < 0) pre.push(k); }
      if (pre.indexOf(tk) >= 0) continue;
      var cyc = false;
      for (k in pre) if (reaches(deps, k, tk)) { cyc = true; break; }
      if (cyc) continue;
      explained.set(tk, true);
      deps.set(tk, pre);
      out.push(e);
    }
    return out;
  }

  static function reaches(deps:Map<String, Array<String>>, start:String, target:String):Bool {
    var stack = [start];
    var seen = new Map<String, Bool>();
    while (stack.length > 0) {
      var k = stack.pop();
      if (k == target) return true;
      if (seen.exists(k)) continue;
      seen.set(k, true);
      var d = deps.get(k);
      if (d != null) for (x in d) stack.push(x);
    }
    return false;
  }

  // ---- the dictionary -------------------------------------------------------

  /**
    Values an unbounded family used more than once, most-used first, capped.
    A value used once is not vocabulary and is left to pay its own width.
  **/
  static function build(sel:Array<Edge>, free:Map<String, Bool>, cap:Int):Map<String, Array<Int>> {
    var seen = new Map<String, Int>();
    var order = new Array<String>();
    for (e in sel) {
      if (free.get(e.fam) != true) continue;
      var k = e.fam + "\t" + e.param;
      if (!seen.exists(k)) { seen.set(k, 0); order.push(k); }
      seen.set(k, seen.get(k) + 1);
    }
    var xs = new Array<Rank>();
    for (k in order) if (seen.get(k) >= 2) {
      var p = k.split("\t");
      xs.push({fam: p[0], v: Std.parseInt(p[1]), n: seen.get(k)});
    }
    return rank(xs, cap);
  }

  static function dictCost(dict:Map<String, Array<Int>>):Int {
    var t = 0;
    for (fam in dict.keys()) for (v in dict.get(fam)) t += freeBits(v);
    return t;
  }

  static function flat(dict:Map<String, Array<Int>>):Array<Dict> {
    var out = new Array<Dict>();
    for (fam in dict.keys()) for (v in dict.get(fam)) out.push({fam: fam, v: v});
    haxe.ds.ArraySort.sort(out, function(a, b) {
      var c = Lex.strCmp(a.fam, b.fam);
      return c != 0 ? c : (a.v < b.v ? -1 : (a.v > b.v ? 1 : 0));
    });
    return out;
  }

  static function show(dict:Map<String, Array<Int>>):String {
    var sb = new StringBuf();
    for (d in flat(dict)) { sb.add(d.fam); sb.add("="); sb.add(d.v); sb.add(";"); }
    return sb.toString();
  }

  // ---- scoring --------------------------------------------------------------

  static function score(ref:Ref, sel:Array<Edge>, dict:Map<String, Array<Int>>,
      cost:Map<String, Int>, free:Map<String, Bool>, nfam:Int, ptrBase:Int,
      lit:Map<String, Int>, cs:Array<Coord>):Sys {
    var explained = new Map<String, Bool>();
    var total = dictCost(dict);
    for (e in sel) {
      explained.set(Lex.key(e.to), true);
      total += price(e, cost, free, nfam, ptrBase, dict);
    }
    for (c in cs) if (!explained.exists(Lex.key(c))) total += lit.get(Lex.key(c));
    return {ref: ref.id, dict: flat(dict), edges: sel, bits: total, base: Graph.base(ref)};
  }

  // ---- reporting ------------------------------------------------------------

  /** Canonical text form of a derived system. The parity gate diffs this. **/
  public static function render(s:Sys):String {
    var sb = new StringBuf();
    sb.add("sys " + s.ref + " L=" + s.bits + " L0=" + s.base
      + " edges=" + s.edges.length + " dict=" + s.dict.length + "\n");
    for (d in s.dict) sb.add("dict " + d.fam + " " + d.v + "\n");
    for (e in s.edges) {
      sb.add("edge " + e.fam + " " + Lex.key(e.from) + " -> " + Lex.key(e.to)
        + " param=" + e.param + " res=" + e.res);
      if (e.ctx.length > 0) {
        sb.add(" ctx=");
        for (i in 0...e.ctx.length) { if (i > 0) sb.add(","); sb.add(Lex.key(e.ctx[i])); }
      }
      sb.add("\n");
    }
    return sb.toString();
  }

  /** Family name to instance count, ascending by name. **/
  public static function histogram(s:Sys):Array<{fam:String, n:Int}> {
    var seen = new Map<String, Int>();
    var order = new Array<String>();
    for (e in s.edges) {
      if (!seen.exists(e.fam)) { seen.set(e.fam, 0); order.push(e.fam); }
      seen.set(e.fam, seen.get(e.fam) + 1);
    }
    haxe.ds.ArraySort.sort(order, Lex.strCmp);
    return [for (f in order) {fam: f, n: seen.get(f)}];
  }

  /** True when no accepted edge reads a coordinate outside `from` — the case where the forest is provably minimal. **/
  public static function exact(s:Sys):Bool {
    for (e in s.edges) if (e.ctx.length > 0) return false;
    return true;
  }
}
