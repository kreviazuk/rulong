extends "res://tools/bay35/baggage/play.gd"

const Desk = preload("res://scripts/features/bay35/baggage/rules/desk.gd")

func full(): return true

func capture(label):
 if not visual: return
 await frames(4)
 var image = root.get_texture().get_image()
 if not check(image != null and image.get_size() == root.size, "full resolution " + label): return
 var path = out + label + ".jpg"
 if check(image.save_jpg(path, .94) == OK, "capture " + path): shots += 1
 if a == null: return
 var vp = a.viewport
 var visible = Viewport.RENDER_INFO_TYPE_VISIBLE
 var calls = vp.get_render_info(visible, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 print("BAGGAGE_VIEW ", path, " quality=", f.quality, " pixels=", vp.size,
  " visible=", calls, " shadow=", vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  " primitives=", vp.get_render_info(visible, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  " frame_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
  " [nodes,views]=", counts())
 check(calls > 0, "rendered baggage meshes")

# Exhaust every alternative on a disposable desk, independent of the touch
# walkthrough below. A tag number alone must never authorize a handover.
func manifests():
 var desk = Desk.new()
 var total = 0
 for i in desk.view().flights.size():
  desk.reset(i)
  for j in desk.view().total:
   if j > 0: desk.act("next")
   var v = desk.view()
   check(v.case_index == j and v.score == j and not v.done, "order starts once")
   var matches = []
   for bag in v.bags:
    var same = bag.flight == v.flight and bag.tag == v.request.tag
    if same: matches.append(bag.id)
    desk.act("belt:" + str(bag.belt))
    desk.act("take:" + bag.id)
    desk.act("give")
    check(not desk.view().done and not desk.view().verified, "cannot skip verification " + bag.id)
    desk.act("ask")
    desk.act("verify")
    check(not desk.view().verified, "cannot skip reading tag")
    desk.act("flip")
    desk.act("verify")
    check(desk.view().verified == same, "manifest match " + v.flight + " + " + v.request.tag)
    if not same:
     desk.act("give")
     check(not desk.view().done, "wrong claim blocked")
    desk.act("return")
    check(not desk.view().verified and desk.view().held.is_empty(), "return resets verification")
   check(matches == ([] if v.request.belt == 0 else [v.request.id]), "at most one match")
   desk.act("delay")
   check(not desk.view().done, "no delay before dispatch confirmation")
   desk.act("scan")
   desk.act("delay")
   if v.request.belt != 0:
    check(not desk.view().done and not desk.view().cleared, "cannot report a present case")
    for op in ["belt:" + str(v.request.belt), "take:" + v.request.id, "flip", "verify", "give"]: desk.act(op)
   var closed = desk.view()
   check(closed.done and closed.delayed == (v.request.belt == 0) and closed.score == j + 1, "only correct outcome")
   for op in ["give", "delay", "scan", "verify"]: desk.act(op)
   check(desk.view() == closed, "double settlement rejected")
   total += 1
 check(total >= 12 and desk.view().flights.size() >= 3, "three complete manifests")

func notify_game(what):
 g._notification(what)
 h.lifecycle(what)

func snapshot():
 var record = JSON.parse_string(FileAccess.get_file_as_string(slot)).state
 check(record == JSON.parse_string(JSON.stringify(life_before)), "on-disk position and Life identical")
 check(record.extensions[Position.KEY].has("street") and not record.extensions.get("lights", {}).has("bay35_baggage"), "no session data on disk")
 return record

func pause_drag():
 var v = a.view()
 var points = a.points()
 if not check(not points.is_empty(), "visible bags for drag"): return false
 var id = points.keys().front()
 var p = points[id]
 var q = a.desk_point()
 touch(p, true)
 drag(p, q)
 if not check(a.view().drag_id == id, "hold bag under primary finger"): return false
 touch(q, true, 8)
 touch(q, false, 8)
 check(a.view().drag_id == id and a.view().held == "", "ignore secondary pointer")
 touch(q, false, 5, true)
 check(a.view().drag_id == "" and a.view().held == "", "cancel avoids drop")
 advance(18)
 await frames()
 points = a.points()
 if points.is_empty(): return false
 p = points.values().front()
 touch(p, true)
 drag(p, q)
 if not check(a.view().drag_id != "", "fresh drag before app pause"): return false
 notify_game(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 notify_game(Node.NOTIFICATION_APPLICATION_PAUSED)
 var paused_view = a.view()
 var slots = a.scene.slot_uv(id)
 touch(q, false)
 advance(24)
 check(a.paused and not paused_view.speaking and paused_view.drag_id == "", "silence and release on focus loss")
 check(a.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED and a.scene.slot_uv(id) == slots, "paused viewport and conveyor")
 check(a.view().elapsed == paused_view.elapsed and a.view().held == v.held, "no phantom drag or elapsed time")
 snapshot()
 notify_game(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(a.paused, "still in background after focus in")
 notify_game(Node.NOTIFICATION_APPLICATION_RESUMED)
 await frames(3)
 return check(not a.paused and a.viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED and a.view().elapsed > paused_view.elapsed, "resume on both notifications")

func lap():
 var id = a.view().request.id
 var start = a.scene.slot_uv(id)
 var n = roundi(a.scene.lap_seconds() / DT)
 if not check(n > 12 and n < 6000, "bounded lap"): return false
 advance(n / 2)
 var across = a.scene.slot_uv(id)
 advance(n - n / 2)
 var back = a.scene.slot_uv(id)
 print("BAGGAGE lap seconds=", a.scene.lap_seconds(), " normalized start=", start, " halfway=", across, " return=", back)
 return check(across.distance_to(start) > .08 and back.distance_to(start) < .02, "same bag comes around")

func listening():
 if not await button("detail", true): return false
 var v = a.view()
 check(v.detail and not v.line.is_empty(), "ask about size and material with mouse")
 if not await button("ask"): return false
 v = a.view()
 if not check(v.asked and v.request.tag.right(2) == "04" and "zero" in v.line.to_lower() and "four" in v.line.to_lower(), "spoken suffix preserves leading zero"): return false
 if not await button("cc"): return false
 check(not a.view().captions and a.view().line == v.line, "hide English for listening without losing phrase")
 if not await button("cc"): return false
 check(a.view().captions and a.view().line == v.line, "restore exact subtitle for silent play")
 if not await button("listen"): return false
 check(a.view().plays == v.plays + 1 and h.utterances.back() == v.line, "replay exact English via mock")
 if not await button("lang"): return false
 check(g.language.chinese and a.view().line == v.line, "real language switch retains English")
 advance(18)
 await capture("01-arrivals-zh")
 if not await button("lang"): return false
 check(not g.language.chinese and a.view().line == v.line, "English again")
 return true

func lookalikes():
 var v = a.view()
 if not check(v.waiting != "" and v.name != v.waiting, "two travelers with identical luggage"): return false
 if not await take("b"): return false
 var item = a.view().item
 if not await button("flight:1"): return false
 check(a.view().index == 1 and a.view().held == "", "holding desk is private to the flight")
 if not await button("flight:0"): return false
 advance(17)
 if not check(a.view().index == 0 and a.view().item == item and a.view().held == "b" and a.view().asked, "return to held bag and passenger"): return false
 for key_name in ["color", "strap", "pattern", "size", "material"]:
  check(item[key_name] == v.request[key_name], "same " + key_name)
 check(item.tag != v.request.tag, "different claim tag")
 var p = a.desk_point()
 var q = p + Vector2(85., 0.)
 touch(p, true)
 drag(p, q)
 touch(q, false)
 check(absf(a.view().yaw) > .01, "rotate case by hand")
 if not await button("flip"): return false
 advance(21)
 await capture("02-inspection-en")
 if not await quiz("verify", true): return false
 if not check(a.view().event == "other_owner" and not a.view().verified, "protect second passenger's bag"): return false
 if not await button("give"): return false
 check(not a.view().done and a.view().held == "b", "wrong handoff refused")
 if not await button("return"): return false
 advance(20)
 check(a.view().held == "" and "b" in a.points(), "returned to a reserved slot")
 # A different airline carries an identical six-digit tag on the next belt.
 if not await button("belt:2"): return false
 advance(18)
 if not await take("i") or not await button("flip") or not await quiz("verify"): return false
 check(a.view().item.tag == v.request.tag and a.view().event == "wrong_flight" and not a.view().verified, "flight mismatch on identical digits")
 if not await button("return"): return false
 if not await button("belt:1"): return false
 advance(20)
 if not await button("lang"): return false
 if not await button("mute"): return false
 var count = h.utterances.size()
 if not await shift(): return false
 return check(a.view().muted and h.utterances.size() == count, "silent full shift including delay, off-belt and second claimant")

func ticket():
 # Temporary valid 0.34.1 ticket. No changes to the legacy journey API.
 g.sim.extension_state("lights").trips = {"p":2, "d":1, "b":[0, 2], "st":1, "c1":-1, "step":0, "sp":[0, 0, 0], "m":[], "tr":0, "rd":0, "rc":0}
 g.sim.save()
 return check(g.sim.saved and g.sim.valid(g.s), "checked-in ticket and two tray items in sandbox")

func restart():
 # Simulate shutdown while a checked bag is on the table.
 if not await enter() or not await take("a"): return false
 notify_game(Node.NOTIFICATION_APPLICATION_PAUSED)
 var disk = snapshot()
 var door = f.point
 watch_tree(a.viewport)
 await unload()
 released()
 if not await launch(true, false): return false
 check(g.sim.source == "primary" and g.sim.valid(g.s) and a == null, "cold load without auto-opening activity")
 check(g.s.extensions.lights.trips == disk.extensions.lights.trips and g.s.cash == disk.cash and g.s.bad == disk.bad, "preserve ticket, tray, cash and study list on disk")
 if f.mode == "home": f.leave_home(g)
 await frames(4)
 if not check(is_instance_valid(f.stage) and f.mode == "walk", "restored playable street"): return false
 return check(f.point.distance_to(door) < .05 and f.action(g) == "airport" and f.stage.can_stand(f.point, f.heading), "safe restart at original station")

func settle_airport():
 # Let the original street react to the day/night jump before saving the
 # baseline. Do not attribute the old town's own clock work to the desk.
 await frames(5)
 for attempt in 6:
  var state = g.s.duplicate(true)
  var previous = counts()
  await frames(3)
  if counts() == previous and state == g.s: return
 print("BAGGAGE street still active, measuring only activity node IDs")

func exercise():
 manifests()
 if not await arrival(): return false
 check(not g.s.extensions.get("lights", {}).has("trips"), "no ticket required")
 await capture("00-station-en")
 if not await enter() or not await pause_drag() or not lap(): return false
 if not await listening() or not await lookalikes() or not await leave(): return false
 if not ticket(): return false
 for index in [1, 2]:
  f.quality = 0 if index == 1 else 2
  g.s.time = 1230 if index == 1 else 780
  await settle_airport()
  if not await enter(): return false
  if not await button("flight:" + str(index)): return false
  if not check(a.view().index == index and a.view().case_index == 0, "assign flight " + str(index)): return false
  if index == 1:
   if not await button("lang"): return false
   if not await button("detail"): return false
   await capture("07-low-night-en")
  else:
   if not await button("ask"): return false
   await capture("08-high-en")
  if not await shift(): return false
  if not await button("flight:0") or not check(a.view().score == 0, "other flight independent"): return false
  if not await button("flight:" + str(index)) or not check(a.view().complete, "switch back retains result"): return false
  if not await button("replay") or not check(a.view().score == 0 and not a.view().done, "restart flight"): return false
  if not await leave(true): return false
 if not await restart() or not await arrival() or not await enter(): return false
 # Rapid back while dragging must not click the underlying old menu.
 var p = a.points().values().front()
 touch(p, true)
 drag(p, a.desk_point())
 if not await leave(true): return false
 touch(p, false)
 if not await live_reentry(): return false
 if not await button("back"): return false
 return check(f.mode == "walk" and f.action(g) == "airport" and g.s.extensions.lights.trips.p == 2, "original controls and checked ticket after re-entry")
