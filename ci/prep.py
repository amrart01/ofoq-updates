import sys
s = open(sys.argv[1]).read().replace("@main\n", "")
env = "    @Environment(\\.widgetFamily) var family\n    let e: PEntry\n"
for name in ("WidgetView", "LockView", "QiblaView"):
    i = s.index("struct " + name + ": View {")
    j = s.index(env, i)
    s = s[:j] + "    let e: PEntry\n    var forced: WidgetFamily = .systemSmall\n    var family: WidgetFamily { forced }\n" + s[j + len(env):]
open(sys.argv[2], "w").write(s)
