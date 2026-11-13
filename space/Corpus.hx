package space;

/**
  The corpus reaches the engine as embedded resources, not as file reads.

  A file read would tie the engine to `sys`, which the js target does not have,
  and the parity gate compares js against cpp against the interpreter on the
  same documents. `--macro space.Corpus.embed()` walks `space/corpus/` at
  compile time and hands each document to the compiler, so dropping a `.json`
  into that directory changes what the engine sees without touching a line of
  code — the repo's "corpus is data" delta, enforced by the build rather than
  by discipline.

  Haxe note — an init macro is ordinary Haxe running in the compiler's own
  interpreter, with `sys` available regardless of the output target. `#if macro`
  keeps that code out of the generated program.
**/
class Corpus {
  /** Fixture documents carry this prefix and never enter `names()`. **/
  public static inline var FIXTURE = "t:";

  #if macro
  public static function embed():Void {
    add("space/corpus", "");
    add("space/tests", FIXTURE);
  }

  static function add(dir:String, prefix:String):Void {
    if (!sys.FileSystem.exists(dir)) return;
    var fs = sys.FileSystem.readDirectory(dir);
    fs.sort(Reflect.compare);
    for (f in fs) {
      if (!StringTools.endsWith(f, ".json")) continue;
      var stem = f.substr(0, f.length - 5);
      haxe.macro.Context.addResource(prefix + stem, sys.io.File.getBytes(dir + "/" + f));
    }
  }
  #end

  /** Corpus document stems, ascending. Fixtures excluded. **/
  public static function names():Array<String> {
    var out = new Array<String>();
    for (n in haxe.Resource.listNames()) if (n.substr(0, FIXTURE.length) != FIXTURE) out.push(n);
    haxe.ds.ArraySort.sort(out, Ir.Lex.strCmp);
    return out;
  }

  public static function raw(name:String):String {
    var s = haxe.Resource.getString(name);
    return s == null ? "" : s;
  }

  /** The on-disk path a refusal should name. **/
  public static function path(name:String):String {
    return name.substr(0, FIXTURE.length) == FIXTURE
      ? "space/tests/" + name.substr(FIXTURE.length) + ".json"
      : "space/corpus/" + name + ".json";
  }
}
