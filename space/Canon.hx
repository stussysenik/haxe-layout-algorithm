package space;

import space.Ir;

/**
  A parse either yields the whole value or names the path where it failed.
  There is no third case: no partial `Ref`, no null, no exception crossing a
  stage boundary (R1.3).

  Haxe note — a parametrised enum is the language's sum type. `Res<Ref>` cannot
  be read without a `switch` that handles `No`, so a caller that ignores a
  refusal does not compile. This is the same shape as Rust's `Result` and it is
  why the engine needs no error flags.
**/
enum Res<T> {
  Ok(v:T);
  No(at:String, why:String);
}

/**
  Stage 1's serialization — canonical (RFC 8785 in spirit): keys sorted, boxes
  sorted by id, integers only, no insignificant whitespace except one newline
  per box so a corpus document diffs by line.

  Emission is written by hand rather than delegated to `haxe.Json.stringify`,
  whose key order is the host object's iteration order and therefore a different
  file on a different target. Parsing delegates to `haxe.Json.parse` — reading
  is allowed to be lenient, because every field is then validated by path.
**/
class Canon {
  public static function emit(r:Ref):String {
    var bs = r.boxes.copy();
    haxe.ds.ArraySort.sort(bs, function(a, b) return Lex.strCmp(a.id, b.id));
    var sb = new StringBuf();
    sb.add('{"boxes":[');
    for (i in 0...bs.length) {
      var b = bs[i];
      sb.add(i == 0 ? "\n" : ",\n");
      sb.add('{"h":' + b.h + ',"id":' + q(b.id) + ',"ink":' + b.ink
        + ',"role":' + q(Lex.roleName(b.role)) + ',"w":' + b.w
        + ',"x":' + b.x + ',"y":' + b.y + '}');
    }
    sb.add('\n],"frame":{"h":' + r.frame.h + ',"w":' + r.frame.w + '},"id":' + q(r.id) + '}\n');
    return sb.toString();
  }

  static function q(s:String):String {
    var sb = new StringBuf();
    sb.add('"');
    for (i in 0...s.length) {
      var c = s.charAt(i);
      if (c == '"' || c == '\\') sb.add('\\');
      sb.add(c);
    }
    sb.add('"');
    return sb.toString();
  }

  /**
    `at` is the document's path; every refusal is prefixed with it, so the gate
    prints something a reader can open.
  **/
  public static function parse(src:String, at:String):Res<Ref> {
    var root:Dynamic = null;
    try { root = haxe.Json.parse(src); }
    catch (e:Dynamic) return No(at, "not JSON: " + Std.string(e));
    if (root == null || !Reflect.isObject(root)) return No(at, "root is not an object");

    switch keys(root, at, "", ["boxes", "frame", "id"]) { case No(a, w): return No(a, w); case Ok(_): }

    var id:String = Reflect.field(root, "id");
    if (!Std.isOfType(id, String) || id == "") return No(at + ":id", "not a non-empty string");

    var fr:Dynamic = Reflect.field(root, "frame");
    if (fr == null || !Reflect.isObject(fr)) return No(at + ":frame", "not an object");
    switch keys(fr, at, "frame", ["h", "w"]) { case No(a, w): return No(a, w); case Ok(_): }
    var fw = 0, fh = 0;
    switch int(Reflect.field(fr, "w"), at + ":frame.w") { case No(a, w): return No(a, w); case Ok(v): fw = v; }
    switch int(Reflect.field(fr, "h"), at + ":frame.h") { case No(a, w): return No(a, w); case Ok(v): fh = v; }
    if (fw < 1) return No(at + ":frame.w", "not positive");
    if (fh < 1) return No(at + ":frame.h", "not positive");

    var raw:Dynamic = Reflect.field(root, "boxes");
    if (!Std.isOfType(raw, Array)) return No(at + ":boxes", "not an array");
    var arr:Array<Dynamic> = raw;
    if (arr.length < 1) return No(at + ":boxes", "empty");

    var boxes = new Array<Box>();
    var seen = new Map<String, Bool>();
    for (i in 0...arr.length) {
      var p = at + ":boxes[" + i + "]";
      var o = arr[i];
      if (o == null || !Reflect.isObject(o)) return No(p, "not an object");
      switch keys(o, at, "boxes[" + i + "]", ["h", "id", "ink", "role", "w", "x", "y"]) {
        case No(a, w): return No(a, w); case Ok(_):
      }
      var bid:String = Reflect.field(o, "id");
      if (!Std.isOfType(bid, String) || bid == "") return No(p + ".id", "not a non-empty string");
      if (seen.exists(bid)) return No(p + ".id", "duplicate id " + bid);
      seen.set(bid, true);

      var rn:String = Reflect.field(o, "role");
      if (!Std.isOfType(rn, String)) return No(p + ".role", "not a string");
      var role = Lex.roleOf(rn);
      if (role == null) return No(p + ".role", "not in the role lexicon: " + rn);

      var v = new Map<String, Int>();
      for (f in ["x", "y", "w", "h", "ink"]) {
        switch int(Reflect.field(o, f), p + "." + f) {
          case No(a, w): return No(a, w);
          case Ok(n): v.set(f, n);
        }
      }
      if (v.get("w") < 1) return No(p + ".w", "not positive");
      if (v.get("h") < 1) return No(p + ".h", "not positive");
      if (v.get("ink") < 0 || v.get("ink") > 1000) return No(p + ".ink", "outside 0..1000");
      boxes.push({
        id: bid, role: role,
        x: v.get("x"), y: v.get("y"), w: v.get("w"), h: v.get("h"), ink: v.get("ink")
      });
    }
    return Ok({id: id, frame: {w: fw, h: fh}, boxes: boxes});
  }

  /** Exact key set: an unknown field is a refusal, not a field to ignore. **/
  static function keys(o:Dynamic, at:String, where:String, want:Array<String>):Res<Bool> {
    var got = Reflect.fields(o);
    haxe.ds.ArraySort.sort(got, Lex.strCmp);
    var p = where == "" ? at : at + ":" + where;
    if (got.length != want.length) return No(p, "keys " + got.join(",") + " want " + want.join(","));
    for (i in 0...want.length) if (got[i] != want[i])
      return No(p, "keys " + got.join(",") + " want " + want.join(","));
    return Ok(true);
  }

  /**
    "No floats" is a parse rule, not a convention. On js every JSON number
    arrives as a double, so integrality is checked by value rather than by type:
    a coordinate of 12.5 is refused with its path.
  **/
  static function int(v:Dynamic, at:String):Res<Int> {
    if (v == null || !(Std.isOfType(v, Int) || Std.isOfType(v, Float))) return No(at, "not a number");
    var f:Float = cast v;
    if (f != Math.ffloor(f)) return No(at, "not an integer");
    if (f < -1000000000 || f > 1000000000) return No(at, "out of range");
    return Ok(Std.int(f));
  }
}
