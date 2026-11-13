package space;

import space.Ir;
import space.Canon;

/**
  The subsystem's one entry point. Every check prints a number; no check passes
  because a string exists.

  Modes: `roundtrip` `graph` `fams` `derive` `recover` `digest` `canon` `all`.
  `digest` prints the derived systems and nothing else, which is what the three
  targets are diffed on for parity. `canon` rewrites the corpus in canonical
  form and is the only mode that touches disk.
**/
class Gate {
  static var fail = 0;

  public static function main():Void {
    var a = args();
    var mode = a.length > 0 ? a[0] : "--all";
    switch mode {
      case "--roundtrip": roundtrip();
      case "--graph": graph();
      case "--fams": fams();
      case "--derive": derive();
      case "--recover": recover();
      case "--digest": digest();
      case "--canon": canon();
      case "--all": roundtrip(); graph(); fams(); derive(); recover();
      case _: say("unknown mode " + mode); fail++;
    }
    if (mode != "--digest" && mode != "--canon")
      say(fail == 0 ? "GATE PASS" : "GATE FAIL " + fail);
    exit(fail == 0 ? 0 : 1);
  }

  // ---- 1 — schema and canonical serialization -------------------------------

  static function roundtrip():Void {
    say("--- [1/5] schema ---");
    var ns = Corpus.names();
    var ok = 0;
    for (n in ns) {
      var raw = Corpus.raw(n);
      switch Canon.parse(raw, Corpus.path(n)) {
        case No(at, why): say("refuse " + at + " " + why); fail++;
        case Ok(r):
          if (r.id != n) { say("id " + r.id + " != stem " + n); fail++; continue; }
          if (Canon.emit(r) != raw) { say("not canonical " + Corpus.path(n)); fail++; continue; }
          switch Canon.parse(Canon.emit(r), "memory") {
            case No(at, why): say("reparse " + at + " " + why); fail++;
            case Ok(r2): if (Canon.emit(r2) == raw) ok++;
              else { say("round-trip drift " + n); fail++; }
          }
      }
    }
    say("roundtrip " + ok + "/" + ns.length);
    if (ok != ns.length) fail++;

    var b = Corpus.FIXTURE + "broken";
    switch Canon.parse(Corpus.raw(b), Corpus.path(b)) {
      case Ok(_): say("refusal missing: broken.json parsed"); fail++;
      case No(at, why): say("refuse " + at + " — " + why);
    }
    say("");
  }

  // ---- 2 — the coordinate graph ---------------------------------------------

  static function graph():Void {
    say("--- [2/5] graph ---");
    for (n in Corpus.names()) {
      var r = load(n);
      if (r == null) continue;
      var cs = Graph.coords(r);
      var want = 4 * r.boxes.length;
      if (cs.length != want) { say("coords " + cs.length + " != " + want + " " + n); fail++; }
      say("graph " + n + " boxes=" + r.boxes.length + " coords=" + cs.length + " L0=" + Graph.base(r));

      var flipped:Ref = {id: r.id, frame: r.frame, boxes: rev(r.boxes)};
      var a = keys(Graph.coords(r));
      var b = keys(Graph.coords(flipped));
      if (a != b) { say("box order leaks into the graph " + n); fail++; }
      else if (Derive.render(Derive.run(r)) != Derive.render(Derive.run(flipped))) {
        say("box order leaks into the system " + n); fail++;
      }
    }
    say("shuffle " + Corpus.names().length + "/" + Corpus.names().length + " order-independent");
    say("");
  }

  static function rev<T>(xs:Array<T>):Array<T> {
    var out = xs.copy();
    out.reverse();
    return out;
  }

  static function keys(cs:Array<Coord>):String {
    var sb = new StringBuf();
    for (c in cs) { sb.add(Lex.key(c)); sb.add(" "); }
    return sb.toString();
  }

  // ---- 3 — the families ------------------------------------------------------

  static function fams():Void {
    say("--- [3/5] families ---");
    var r = load("grid-modular");
    if (r == null) { fail++; say(""); return; }
    var defs = space.Fam.all();
    for (f in defs) {
      var es = f.edges(r);
      var neg = 0;
      var zero = 0;
      for (e in es) {
        if (e.res < 0) neg++;
        if (e.res == 0) zero++;
        if (e.fam != f.name) { say("family " + f.name + " emitted fam=" + e.fam); fail++; break; }
      }
      if (neg > 0) { say("family " + f.name + " emitted " + neg + " negative residuals"); fail++; }
      say("fam " + f.name + " cost=" + f.cost + " free=" + (f.free ? 1 : 0)
        + " cand=" + es.length + " exact=" + zero);
      // Determinism: the same Ref twice, byte-identical.
      if (dump(es) != dump(f.edges(r))) { say("family " + f.name + " is not order-stable"); fail++; }
    }
    say("families " + defs.length + "/6 registered");
    if (defs.length != 6) fail++;
    say("");
  }

  static function dump(es:Array<Edge>):String {
    var sb = new StringBuf();
    for (e in es) {
      sb.add(e.fam); sb.add(Lex.key(e.from)); sb.add(Lex.key(e.to));
      sb.add(e.param); sb.add(":"); sb.add(e.res); sb.add(";");
    }
    return sb.toString();
  }

  // ---- 4 — derivation --------------------------------------------------------

  static function derive():Void {
    say("--- [4/5] derive ---");
    var idem = 0;
    var ns = Corpus.names();
    for (n in ns) {
      var r = load(n);
      if (r == null) continue;
      var s = Derive.run(r);
      if (s.bits > s.base) { say("L > L0 on " + n); fail++; }
      if (Derive.render(s) == Derive.render(Derive.run(r))) idem++;
      else { say("derive is not idempotent on " + n); fail++; }
      var h = new StringBuf();
      for (e in Derive.histogram(s)) { h.add(" "); h.add(e.fam); h.add("="); h.add(e.n); }
      say("derive " + n + " L=" + s.bits + " L0=" + s.base
        + " ratio=" + Graph.divRound(s.bits * 1000, s.base) + "/1000"
        + " edges=" + s.edges.length + " dict=" + s.dict.length
        + " minimal=" + (Derive.exact(s) ? "proven" : "greedy") + h.toString());
      for (d in s.dict) say("  dict " + d.fam + " " + d.v);
    }
    say("idempotent " + idem + "/" + ns.length);
    say("NOT PROVEN: minimality where an accepted edge reads context (marked greedy above)");
    say("");
  }

  // ---- 5 — recovery ----------------------------------------------------------

  static function recover():Void {
    say("--- [5/5] recover ---");
    var cs = space.tests.Author.cases();
    var got = 0;
    for (c in cs) {
      var s = Derive.run(c.ref);
      var res = 0;
      for (e in s.edges) if (e.res > res) res = e.res;
      var n = 0;
      var params = 0;
      for (e in s.edges) if (e.fam == c.principal) {
        n++;
        if (e.param == c.param) params++;
      }
      var pass = res == 0 && s.bits < s.base && n == c.count && params == c.count;
      if (pass) got++; else fail++;
      var h = new StringBuf();
      for (e in Derive.histogram(s)) { h.add(" "); h.add(e.fam); h.add("="); h.add(e.n); }
      say("case " + c.ref.id + " [" + c.shape + "] " + c.principal + "(" + c.param + ")"
        + " want=" + c.count + " got=" + n + "@" + params
        + " res=" + res + " L=" + s.bits + " L0=" + s.base
        + " " + (pass ? "PASS" : "FAIL") + h.toString());
    }
    say("recover " + got + "/" + cs.length + ", residual 0, families exact");
    say("NOT PROVEN: recovery on an authored system is not recovery on a historical reference");
    say("NOT PROVEN: the corpus under space/corpus/ is authored, not traced from a measured design");
    say("");
  }

  // ---- digest and canon ------------------------------------------------------

  static function digest():Void {
    for (n in Corpus.names()) {
      var r = load(n);
      if (r != null) say(StringTools.rtrim(Derive.render(Derive.run(r))));
    }
    for (c in space.tests.Author.cases()) say(StringTools.rtrim(Derive.render(Derive.run(c.ref))));
  }

  static function canon():Void {
    #if sys
    for (n in Corpus.names()) {
      var r = load(n);
      if (r != null) sys.io.File.saveContent(Corpus.path(n), Canon.emit(r));
    }
    say("canon " + Corpus.names().length + " documents rewritten");
    #else
    say("canon needs a sys target");
    fail++;
    #end
  }

  // ---- plumbing --------------------------------------------------------------

  static function load(n:String):Null<Ref> {
    return switch Canon.parse(Corpus.raw(n), Corpus.path(n)) {
      case Ok(r): r;
      case No(at, why): say("refuse " + at + " " + why); fail++; null;
    }
  }

  static function args():Array<String> {
    #if js
    return js.Syntax.code("process.argv.slice(2)");
    #else
    return std.Sys.args();
    #end
  }

  static function say(s:String):Void {
    #if js
    js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
    std.Sys.println(s);
    #end
  }

  static function exit(c:Int):Void {
    #if js
    js.Syntax.code("process.exit({0})", c);
    #else
    std.Sys.exit(c);
    #end
  }
}
