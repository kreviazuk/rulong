extends "res://tools/bay32/yacht/play.gd"

# --headless --fixed-fps 30 --audio-driver Dummy -s tools/bay32/yacht/input_test.gd
# -- --smoke --coast [--zh]. Run the real Surface._input and _process loop.
const DEADLINE=240
var checks=0
var failures=0
var elapsed=0
var finished=false

func check(condition,label):
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL ",label," at frame ",elapsed)
 return condition

func key_input(code,pressed=true):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=pressed
 root.push_input(event,true)

func click(point):
 for pressed in [true,false]:
  var event=InputEventMouseButton.new()
  event.device=0
  event.button_index=MOUSE_BUTTON_LEFT
  event.position=point
  event.pressed=pressed
  root.push_input(event,true)

func wait_frames(count=3):
 for i in count:await process_frame

func watchdog():
 elapsed+=1
 if elapsed<DEADLINE or finished:return
 check(false,"live input timeout")
 finish()

func finish():
 if finished:return
 finished=true
 process_frame.disconnect(watchdog)
 print("Yacht live input: ",checks," checks, frames=",elapsed,", failures=",failures)
 quit(mini(failures,1))

func exercise():
 await wait_frames()
 var chinese="--zh" in OS.get_cmdline_user_args()
 if not check(game!=null and game.phase=="chart" and g.language.chinese==chinese,"localized opening"):return
 key_input(KEY_ENTER)
 key_input(KEY_W)
 await wait_frames(45)
 key_input(KEY_W,false)
 if not check(game!=null and game.phase=="sail" and game.boat.speed>0.,"live throttle and cast off"):return
 key_input(KEY_ESCAPE)
 await wait_frames()
 if not check(game!=null and game.phase=="paused" and game.hot.get("exit") is Rect2,"pause with exit button"):return
 click(h.ui.position+game.hot.exit.get_center())
 await wait_frames()
 if not check(game==null and f.primary(g)=="quay:27" and g.ui.visible,"unmount and ashore"):return
 for area in g.hitboxes:
  if area[1]==COUNTER:
   click(area[0].get_center())
   break
 await wait_frames()
 if not check(choosing and hot.get("board") is Rect2,"mouse access to counter"):return
 click(h.ui.position+hot.board.get_center())
 await wait_frames()
 if not check(game!=null and game.phase=="chart","mouse re-entry"):return
 key_input(KEY_ESCAPE)
 await wait_frames()
 if not check(game==null and g.ui.visible and g.is_processing(),"close and restore"):return
 key_input(KEY_ENTER)
 await wait_frames()
 check(game!=null and game.phase=="chart" and g.language.chinese==chinese,"keyboard re-entry")

func run():
 process_frame.connect(watchdog)
 if not setup(true):
  check(false,"isolated preview unavailable")
  finish()
  return
 await exercise()
 if finished:return
 if game!=null:ashore()
 f.close(g)
 g.queue_free()
 await wait_frames()
 finish()
