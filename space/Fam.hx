package space;

import space.Ir.Ref;
import space.Ir.Edge;

/**
  A family is a record, not a subclass: a name, a price, and a function from a
  document to candidate relations. There is no base class to extend and no
  method to override, so a family cannot reach the deriver, the corpus, or
  another family — R3.1 holds because there is nothing to reach with.

  `cost` is the bits one instance spends on its own structure: the selector a
  closed-vocabulary family needs to say *which* member it used. `free` marks a
  family whose parameter is unbounded — an interval, an inset, a mirror axis, a
  slope. Those are not priced here because their price is a property of the
  whole system: a value used once costs its full width, a value used eleven
  times is entered in the derived dictionary and costs an index. See `Derive`.
**/
typedef FamDef = {
  final name:String;
  final cost:Int;
  final free:Bool;
  final edges:Ref -> Array<Edge>;
}

/**
  The registry. A seventh family is one line here and one file in `space/fams/`;
  `Derive.hx` does not mention a family by name and does not change. The gate
  proves it: dropping the last entry changes the derived system with every byte
  of the deriver's source unchanged.
**/
class Fam {
  public static function all():Array<FamDef> {
    return [
      space.fams.Align.def(),
      space.fams.Ratio.def(),
      space.fams.Rhythm.def(),
      space.fams.Sym.def(),
      space.fams.Hold.def(),
      space.fams.Axis.def()
    ];
  }

  public static function byName(n:String):Null<FamDef> {
    for (f in all()) if (f.name == n) return f;
    return null;
  }
}
