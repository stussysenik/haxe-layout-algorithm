package space;

/**
  The vocabulary every stage speaks. Nothing here computes; the module is the
  type layer the other five files agree on.

  Haxe note — `typedef` over a structure is a *structural* type: any anonymous
  object carrying the same fields satisfies it, with no class, no allocation
  ceremony, and no runtime tag. `final` on a field makes the record read-only
  after construction, so a stage cannot mutate the document it was handed. That
  is the whole enforcement of "no stage consults the next": stages exchange
  frozen records, never shared mutable state.

  `enum` here is an algebraic data type, not C's integer alias. A `switch` over
  one is exhaustive at compile time, so adding a `Role` member breaks every site
  that must consider it — which is why the lexicon (D53) is an enum rather than
  a string.
**/

/** Composition has two independent axes; nothing in the engine mixes them. **/
enum Axis { X; Y; }

/**
  The closed role lexicon (D53), chosen from the first three corpus documents
  and nowhere else — the answer to SPACE.mdx Q3. A member added later enters by
  decision, like a script name.

  Derivation never reads a role (R4.5). Roles exist for the wave-2 query, which
  asks where a block *of a kind* can live.
**/
enum Role {
  RTitle;    // the primary line
  RSub;      // a secondary line bound to a title
  RBody;     // a text column
  RCaption;  // text bound to an image or a plate
  RImage;    // a plate: mass without text
  RRule;     // a hairline or bar: mass, no content
  RMark;     // an identifying mark
  RFolio;    // a page or index number
  RHold;     // a container whose purpose is to hold others
  RField;    // an interactive input region
}

typedef Frame = { final w:Int; final h:Int; }

typedef Box = {
  final id:String;   // unique within a Ref
  final role:Role;
  final x:Int; final y:Int; final w:Int; final h:Int;   // trace units, origin top-left
  final ink:Int;     // per-mille coverage of the box's own area, 0..1000
}

typedef Ref = {
  final id:String;   // corpus name; equals the document's filename stem
  final frame:Frame;
  final boxes:Array<Box>;
}

/**
  The derivable unit is a coordinate, not a box: each box contributes four.
  A relation that ties two boxes together always ties two of *these*.
**/
enum CoordKind { Cx; Cy; Cw; Ch; }

typedef Coord = { final box:String; final k:CoordKind; }

/**
  One relation instance. `from` is the coordinate that explains; `to` is the
  coordinate explained and encoded by this edge instead of literally.

  `ctx` lists the other coordinates the prediction reads. An alignment to a
  box's right edge reads that box's width; a slope reads both boxes' cross-axis
  positions. Without `ctx` the forest would claim to decode `to` from `from`
  alone and be lying. The deriver treats `ctx` as prerequisites: an edge is
  refused if accepting it would make `to` its own ancestor.

  `res` is the exact deviation between prediction and record, in *half* trace
  units. Halves, not units, because a centreline is `2p + s` — an odd number for
  an odd-sized box — and rounding it would make "residual 0" mean "close
  enough". Every family reports in the same doubled unit, so residuals compare.
**/
typedef Edge = {
  final fam:String;
  final from:Coord;
  final to:Coord;
  final ctx:Array<Coord>;
  final param:Int;
  final res:Int;
}

/**
  One entry of a derived system's parameter dictionary: a value a family reuses.
  A gutter used once is a coincidence and pays its full width in bits; a gutter
  used eleven times is a rhythm and pays once. The dictionary is where a
  template's vocabulary — its intervals, insets, mirror axes and slopes —
  becomes visible as data.
**/
typedef Dict = { final fam:String; final v:Int; }

typedef Sys = {
  final ref:String;
  final dict:Array<Dict>;    // sorted: family name, then value
  final edges:Array<Edge>;   // the accepted forest, in the deriver's total order
  final bits:Int;            // L — description length of ref under this system
  final base:Int;            // L0 — description length with every coordinate literal
}

/**
  Closed-lexicon spelling. Enum-to-string via `Std.string` would work on every
  target, but writing the map out means a renamed member is a compile error at
  this file rather than a silent change in the serialized corpus.
**/
class Lex {
  public static function roleName(r:Role):String {
    return switch r {
      case RTitle: "RTitle"; case RSub: "RSub"; case RBody: "RBody";
      case RCaption: "RCaption"; case RImage: "RImage"; case RRule: "RRule";
      case RMark: "RMark"; case RFolio: "RFolio"; case RHold: "RHold";
      case RField: "RField";
    }
  }

  public static function roleOf(s:String):Null<Role> {
    return switch s {
      case "RTitle": RTitle; case "RSub": RSub; case "RBody": RBody;
      case "RCaption": RCaption; case "RImage": RImage; case "RRule": RRule;
      case "RMark": RMark; case "RFolio": RFolio; case "RHold": RHold;
      case "RField": RField;
      case _: null;
    }
  }

  public static function kindName(k:CoordKind):String {
    return switch k { case Cx: "x"; case Cy: "y"; case Cw: "w"; case Ch: "h"; }
  }

  /** Map key for a coordinate. Stable across targets: ASCII only. **/
  public static function key(c:Coord):String return c.box + "." + kindName(c.k);

  /**
    Byte-order string comparison written by hand. Haxe's `<` on strings is the
    host's comparison — `strcmp` on cpp, UTF-16 order on js — and the parity
    gate compares sorted output across all three targets. Comparing code units
    explicitly removes the target from the answer.
  **/
  public static function strCmp(a:String, b:String):Int {
    var n = a.length < b.length ? a.length : b.length;
    for (i in 0...n) {
      var ca = StringTools.fastCodeAt(a, i);
      var cb = StringTools.fastCodeAt(b, i);
      if (ca != cb) return ca < cb ? -1 : 1;
    }
    return a.length == b.length ? 0 : (a.length < b.length ? -1 : 1);
  }
}
