/**
  The board, derived at read time.

  Counts come from the checkbox ledgers themselves, one `tasks.md` per change
  under `openspec/changes`, and the wave from `tasks/state.json`. Nothing here stores a count: a
  hand-written "Status" heading is drift with a timestamp on it, and two
  renderings of one number disagree within a week.
**/
class Board {
  static function main():Void {
    var wave = "?";
    if (sys.FileSystem.exists("tasks/state.json")) {
      var st:Dynamic = haxe.Json.parse(sys.io.File.getContent("tasks/state.json"));
      wave = Std.string(Reflect.field(st, "wave"));
    }
    Sys.println("wave " + wave);

    var dir = "openspec/changes";
    if (!sys.FileSystem.exists(dir)) return;
    var names = sys.FileSystem.readDirectory(dir);
    names.sort(Reflect.compare);
    for (n in names) {
      var f = dir + "/" + n + "/tasks.md";
      if (!sys.FileSystem.exists(f)) continue;
      var done = 0;
      var open = 0;
      var next = "";
      for (line in sys.io.File.getContent(f).split("\n")) {
        var t = StringTools.ltrim(line);
        if (StringTools.startsWith(t, "- [x]")) done++;
        else if (StringTools.startsWith(t, "- [ ]")) {
          open++;
          if (next == "") next = StringTools.trim(t.substr(5));
        }
      }
      Sys.println(n + " " + done + "/" + (done + open) + (next == "" ? "" : "   next: " + next));
    }
  }
}
