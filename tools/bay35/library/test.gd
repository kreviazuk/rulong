extends "res://tools/bay35/library/play.gd"

const Aisles = preload("res://scripts/features/bay35/library/aisles.gd")
const Shift = preload("res://scripts/features/bay35/library/rules/shift.gd")
const SHOTS = "res://docs/screenshots/bay35/library/"
const ASPECTS = [Vector2i(1544, 696), Vector2i(1024, 768)]
var headless := false
var visual := false
var out := ""
var quality := 1
var copy
var cart_position: Vector3

func run():
 headless = DisplayServer.get_name() == "headless"
 if headless: root.size = ASPECTS[0]
 visual = "--visual" in OS.get_cmdline_user_args()
 if not await boot(true): return
 if visual:
  var size = DisplayServer.window_get_size()
  out = SHOTS + "%dx%d/" % [size.x, size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) == OK, "screenshot directory")
  print("Library renderer ", RenderingServer.get_video_adapter_name(), " ", size)
 verify_rules()
 verify_routes()
 await exercise()
 await finish("Library tests")

func verify_rules():
 var s = Shift.new()
 s.reset(false)
 var b = s.books
 check(b.size() == 24 and s.audit() and s.requests.size() == 2, "24 distinct accessions")
 check(b.b01.number == 2 and b.b05.number == 10 and s.less(b.b01, b.b05) and not s.less(b.b05, b.b01), "numeric 2 before 10")
 check(s.less(b.b04, b.b05) and b.b04.home == "A3" and b.b05.home == "A4", "author tiebreak")
 check(b.b09.title == b.b10.title and b.b10.title == b.b11.title and b.b10.volume == 1 and b.b10.copy == 2 and b.b11.volume == 2, "same title, different volume and copy")
 check(s.less(b.b09, b.b10) and s.less(b.b10, b.b11) and not s.less(b.b11, b.b10), "sort volume then copy")
 check(b.b11.home == "B2" and b.b11.loc == "A0", "misfiled second volume")
 check(s.act("take", "b01") == "taken" and s.act("take", "b18") == "busy", "one hand")
 check(s.act("place", "A0") == "on_hold" and s.act("give", "203") == "ask_first", "cannot shelve a hold or skip clarification")
 var before = s.counts()
 check(s.act("scan") == "reserved" and s.act("scan") == "reserved" and before == s.counts() and s.audit(), "duplicate scan idempotent")
 check(s.act("ask") == "asked" and s.act("give", "203") == "desk_first", "must stage at the desk")
 check(s.act("desk") == "desk" and s.act("take", "b01") == "taken" and s.act("give", "416") == "wrong_ticket" and s.audit(), "reject another ticket")
 check(s.act("reader", "1") == "reader" and s.act("ask") == "asked" and s.act("give", "416") == "wrong_book", "correct number, wrong book")
 check(s.act("undo") == "returned" and b.b01.loc == "desk", "undo to desk")
 check(s.act("take", "b10") == "taken" and s.act("give", "416") == "wrong_book" and s.act("undo") == "returned" and b.b10.loc == "B1", "wrong copy back exactly")
 check(s.act("take", "b05") == "taken" and s.act("place", "A0") == "occupied" and s.act("place", "C1") == "wrong_slot" and s.act("undo") == "returned", "occupied shelf, wrong shelf and undo")
 check(s.audit() and s.counts().cart == 2 and s.counts().desk == 1, "no copies lost after mistakes")
 # Negative controls prove that the audit detects a shared slot, duplicate
 # reservation, and a hand still referring to a shelved copy.
 b.b02.loc = b.b03.loc
 check(not s.audit(), "reject a double-occupied slot")
 b.b02.loc = b.b02.home
 s.requests[1].ticket = "203"
 check(not s.audit(), "reject conflicting pickup numbers")
 s.requests[1].ticket = "416"
 s.hand = "b02"
 check(not s.audit(), "reject two locations for one copy")
 s.reset(true)
 check(s.audit() and s.requests.size() == 8 and s.counts().cart == 6, "rush: six returns, eight readers")
 for r in s.requests:
  check(s.act("ask") == "asked" and s.act("take", r.book) == "taken" and s.act("desk") == "desk", "find and stage " + r.name)
  check(s.act("take", r.book) == "taken" and s.act("give", r.ticket) == "served" and s.audit(), "one loan for " + r.name)
  check(s.act("take", r.book) == "served_already", "no second loan " + r.name)
 for book in s.books.values():
  if book.loc != "cart": continue
  check(s.act("take", book.id) == "taken" and s.act("place", book.home) == "placed" and s.audit(), "rush return " + book.code)
 check(s.done() and s.counts().out == 8 and s.counts().shelf == 16 and s.act("give", "914") == "complete", "rush final inventory and duplicate completion")

func verify_routes():
 var plan = Aisles.new()
 var count = 0
 for dt in [.016, 1. / 30., .08, .1]:
  for start in Aisles.FRONT:
   for dest in Aisles.FRONT:
    var pose = plan.initial()
    pose.point = Aisles.FRONT[start]
    pose.cart = pose.point + Vector2.UP * Aisles.HANDLE
    var label = "%s to %s at %.3f s" % [start, dest, dt]
    if not check(plan.plan(pose, dest), "route " + label): continue
    var reached = false
    for frame in 700:
     var arrived = plan.step(pose, Vector2.ZERO, dt, dest)
     count += 1
     if not plan.clear_of_furniture(pose.point, Aisles.CLEARANCE - .001) or not plan._fits(pose.cart, pose.cart_heading):
      check(false, "collision " + label + " " + str(pose))
      break
     if arrived and plan.near(pose, dest):
      reached = true
      break
    check(reached, "unobstructed travel " + label)
 print("Library routes: 64 journeys, ", count, " tray and walker checks")

func exercise():
 await capture("loan-desk")
 metrics("before")
 # Dummy has no readback, but its viewport retains the real stretch policy,
 # camera projection, HUD drawing and hit tests. Exercise both screen shapes.
 for size in (ASPECTS if headless else [root.size]):
  if headless:
   root.size = size
   await frames(3)
   g.view = root.get_visible_rect().size
   g.ui.queue_redraw()
   await frames(3)
   check(g.view.is_equal_approx(Vector2(1109, 500) if size == ASPECTS[0] else Vector2(1000, 750)), "original canvas stretch " + str(size))
  for level in [1, 0, 2]:
   quality = level
   f.quality = level
   if not await enter_shift(): return
   if quality == 1:
    if not await button("lang") or not check(g.language.chinese, "live switch to Chinese"): return
    if not await button("lang") or not check(not g.language.chinese, "live switch to English"): return
    await capture("night")
   elif quality == 0:
    g.toggle_language()
    await frames(3)
    check(g.language.chinese, "low quality in Chinese")
   if not await play_shift(): return
   if not await exit_shift(): return
   metrics("after")
   if quality == 0: g.toggle_language()
 if headless and not await rush_shift(): return
 # Abandon a different unfinished shift via Back, then cold restart from a
 # background save made in a close-up instead of an explicit activity exit.
 if not await enter_shift() or not await button("rush"): return
 if not check(a.shift.requests.size() == 8 and not a.shift.done(), "clean rush after re-entry"): return
 if not await go("cart") or not await take("b08"): return
 g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 await frames(2)
 if not check(a and a.shift.hand == "" and a.shift.books.b08.loc == "cart", "system Back replaces the held book"): return
 if not await exit_shift(): return
 if not await original("screen/visit/resume"): return
 await frames(3)
 if not check(g.visit_free(), "old tour resumed"): return
 if not await original("visit_use"): return
 await frames(3)
 if not check(h.available(), "old inspect input after release"): return
 if not await enter_shift() or not await button("begin") or not await go("A"): return
 pause_checks()
 var saved = JSON.parse_string(FileAccess.get_file_as_string(slot)).state
 check(saved.extensions.coast_position == JSON.parse_string(JSON.stringify(baseline.extensions.coast_position)), "temporary pose absent on disk")
 check(not saved.extensions.get("lights", {}).has("bay35_library") and saved.cash == baseline.cash, "no new key or payout")
 await unload()
 await launch()
 check(g.sim.source == "primary" and g.sim.valid(g.s), "cold reload from same slot")
 var home = f.mode == "home" and g.sim.housed() and is_instance_valid(f.home.stage)
 var street = f.mode == "walk" and g.room < 0 and is_instance_valid(f.stage) and f.point.distance_to(door) < .02 and g.nearest() == 9
 check(f.active and (home or street), "resume at a valid home or outside the library")
 check(h.activity == null and g.s.cash == baseline.cash and not g.s.extensions.get("lights", {}).has("bay35_library"), "no activity survives cold restart")

func rush_shift() -> bool:
 if not await enter_shift() or not await button("rush") or not await button("mute"): return false
 var n = h.spoken.size()
 if not check(a.muted and a.shift.requests.size() == 8, "muted eight-reader shift"): return false
 for i in a.shift.requests.size():
  var reader = a.shift.requests[i]
  var location = a.shift.books[reader.book].loc
  if not await go("cart" if location == "cart" else location.left(1)): return false
  if not await hold(reader.book) or not await button("ask") or not await take(reader.book): return false
  if not check(a.dialogue == reader.detail and h.spoken.size() == n, "silent subtitle " + reader.name): return false
  if i == 0:
   for action in ["verify", "digit:4", "digit:1", "digit:6", "give"]:
    if not await button(action): return false
   if not check(a.verify and a.event == "wrong_ticket" and a.shift.hand == reader.book, "mistyped ticket retains the same copy"): return false
   for action in ["digit:2", "digit:0", "digit:4", "erase", "digit:3", "give"]:
    if not await button(action): return false
  elif not await button("match"): return false
  await wait_motion(.73)
  if not check(reader.served and a.shift.audit(), "rush handover " + reader.name): return false
 for id in ["b18", "b05", "b22"]:
  if not await reshelve(id): return false
 if not check(a.phase == "end" and a.shift.errors == 1 and a.shift.counts().out == 8 and h.spoken.size() == n, "corrected rush, muted through closing"): return false
 if not await button("again") or not check(a.phase == "intro" and a.shift.errors == 0, "play again resets the count"): return false
 return await exit_shift()

func pause_checks():
 var state = a.pose.duplicate(true)
 var data = a.shift.books.duplicate(true)
 for what in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_RESUMED]:
  h.focus_event(what)
  g._notification(what)
 h.advance(.1)
 check(a.paused and a.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "two independent suspension reasons")
 check(a.pose == state and a.shift.books == data, "no movement or transactions in background")
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 h.focus_event(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not a.paused and a.view.render_target_update_mode != SubViewport.UPDATE_DISABLED, "resume only after both")
 unchanged()

func projected_targets():
 var s = a.shift
 var active = a.pose.zoom
 for id in s.books:
  var b = s.books[id]
  if b.loc != active and not (active in ["A", "B", "C"] and b.loc.left(1) == active): continue
  var target = "book:" + id
  var p = a.world(target)
  var clear = a.hot.values().all(func(r): return not r.has_point(p))
  check(a.field.has_point(p) and clear and a.pick(p) == target, "unobstructed " + target + " at " + str(p) + " in " + active)

func observe(label):
 if label in ["cart", "shelf"]: projected_targets()
 if label in ["aisle", "reader", "shelf"]:
  metrics(label)
  check(a.hot.values().all(func(r): return a.field.encloses(r)), "all HUD targets inside " + label)

 if label == "aisle":
  if quality == 1:
   pause_checks()
   await frames(2)
   await capture("aisle")
   await controls()
  elif quality == 0:
   await capture("low-zh")
 elif label == "cart":
  if quality == 1:
   metrics("cart")
   await capture("cart")
 elif label == "reader":
  if quality == 1:
   await capture("reader")
   await speech()
  elif quality == 0:
   await capture("clue-zh")
 elif label == "shelf":
  check(copy == a.room.books.b05 and copy.global_position.distance_to(cart_position) > .2, "same physical book moved to shelf")
  if quality == 1:
   await capture("shelf")
  if quality == 0:
   await button("contrast")
   await capture("spines-zh")
 elif label == "end":
  var nodes = a.view.find_children("Accession_*", "MeshInstance3D", true, false)
  check(nodes.size() == 24 and a.room.books.size() == 24, "one 3D copy per accession")
  if quality == 1: await capture("tally")
 if label == "aisle":
  copy = a.room.books.b05
  cart_position = copy.global_position
 check(a.shift.audit(), "inventory " + label)

func controls():
 # Move without the cart, test cancel and multi-touch, then walk back and push.
 var start = a.pose.point
 var parked = a.pose.cart
 if not await button("push"): return
 key(KEY_W, true)
 await frames(5)
 key(KEY_W, false)
 if not check(not a.pose.pushing and start.distance_to(a.pose.point) > .1 and parked == a.pose.cart, "free walk leaves cart parked"): return
 var p = a.center("contrast")
 var before = a.pose.contrast
 touch(p, true, 7)
 touch(p, false, 8)
 check(a.pose.contrast == before, "unrelated finger release")
 touch(p, false, 7, true)
 await frames(2)
 check(a.pose.contrast == before, "cancelled touch")
 if not await go("cart") or not await button("push"): return
 if not check(a.pose.pushing, "reclaimed cart"): return
 if not await go("C"): return
 var behind = a.room.screen("book:b09")
 check(behind.is_finite() and Rect2(Vector2.ZERO, a.view.size).has_point(behind) and a.room.pick(behind) != "book:b09", "blocked by nearer C shelf")
 if not await take("b17"): return
 key(KEY_ESCAPE, true)
 key(KEY_ESCAPE, false)
 await frames(2)
 check(a and a.shift.hand == "" and a.shift.books.b17.loc == "C0" and a.shift.audit(), "escape returns a wrong selection")
 if not await go("cart") or not await take("b18"): return
 await button("scan")
 var before_scan = a.shift.counts()
 await button("scan")
 check(a.shift.counts() == before_scan and a.shift.audit(), "repeated scans cannot duplicate the cart copy")
 await button("undo")
 await wait_motion(.45)

func speech():
 check(a.room.cast.reader == a.shift.reader, "next voice and character match")
 if not await button("ask"): return
 check(a.dialogue == a.shift.requests[1].line, "recall the original description")
 if not await button("ask"): return
 check(a.dialogue == a.shift.requests[1].detail, "recall the clarification")
 var n = h.spoken.size()
 if not await button("listen"): return
 check(h.spoken.size() > n and h.spoken.back() == a.shift.requests[1].detail, "replay exact English clarification using simulated voice")

func metrics(label):
 print("Library ", label, " quality=", quality, " screen=", root.size, " canvas=", g.view,
  " scene=", a.view.size if a else "-",
  " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
  " nodes=", get_node_count(), " subviewports=", viewports())

func capture(label):
 if not visual: return
 await frames(4)
 var image = root.get_texture().get_image()
 check(image != null and image.get_size() == DisplayServer.window_get_size() and image.save_jpg(out + label + ".jpg", .95) == OK, "render " + label)
