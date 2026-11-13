package space.tests;

import space.Ir;

/**
  R5 — the recovery gate's generator.

  Deriving a low `L` proves the objective works. It does not prove the objective
  is *right*: a system that compresses well may still be a different system than
  the one a designer used. The only way to know is to author a layout from a
  stated system and check that derivation hands the same system back.

  Each case below lays boxes out from one principal relation with irregular
  cross-axis values, so the principal family is the only cheap explanation and a
  coincidence cannot stand in for it. What is asserted per case: every accepted
  edge carries residual zero, `L < L0`, and the principal family appears exactly
  as often as the generator used it.
**/
typedef Case = {
  final ref:Ref;
  final shape:String;
  final principal:String;
  final count:Int;
  final param:Int;
}

class Author {
  public static function cases():Array<Case> {
    return [grid(), nest(), oblique()];
  }

  static function box(id:String, role:Role, x:Int, y:Int, w:Int, h:Int):Box {
    return {id: id, role: role, x: x, y: y, w: w, h: h, ink: 400};
  }

  /**
    A modular grid: eight plates on one baseline at a constant interval.
    Stated system — `rhythm(300)` across the row, seven instances.
  **/
  static function grid():Case {
    var bs = new Array<Box>();
    for (k in 0...8) bs.push(box("c" + k, RImage, 200 + k * 300, 400, 240, 600));
    return {
      ref: {id: "auth-grid", frame: {w: 4000, h: 4000}, boxes: bs},
      shape: "modular grid", principal: "rhythm", count: 7, param: 300
    };
  }

  /**
    Asymmetric nesting: a panel and six children held at one inset on the X
    axis, stacked at irregular Y so nothing else repeats.
    Stated system — `hold(240)`, twelve instances: six positions, six widths.
  **/
  static function nest():Case {
    // Chosen so no vertical inset repeats and none coincides with a far inset:
    // an incidental second use would enter the dictionary and add a true
    // relation the generator never stated, which the count assertion would read
    // as a failure to recover rather than as the extra structure it is.
    var ys = [420, 940, 1560, 2180, 2680, 3060];
    var bs = [box("panel", RHold, 200, 200, 3600, 3200)];
    for (k in 0...ys.length) bs.push(box("k" + k, RBody, 440, ys[k], 3120, 200));
    return {
      ref: {id: "auth-nest", frame: {w: 4000, h: 4000}, boxes: bs},
      shape: "asymmetric nesting", principal: "hold", count: 12, param: 240
    };
  }

  /**
    A non-orthogonal axis: six plates on a line of slope 750 per mille, at
    irregular Y so no single interval explains the X positions.
    Stated system — `axis(750)`, five instances.
  **/
  static function oblique():Case {
    var ys = [300, 720, 1260, 1700, 2340, 3000];
    var bs = new Array<Box>();
    for (k in 0...ys.length)
      bs.push(box("d" + k, RImage, 200 + space.Graph.divRound((ys[k] - ys[0]) * 750, 1000), ys[k], 400, 260));
    return {
      ref: {id: "auth-axis", frame: {w: 4000, h: 4000}, boxes: bs},
      shape: "non-orthogonal axis", principal: "axis", count: 5, param: 750
    };
  }
}
