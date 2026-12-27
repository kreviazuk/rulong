extends RefCounted

# Tests exercise the real controller, including the original Word Park page.
const OPEN="screen/word_park/wordhunt:open"
var g
var voice=false
var hunt:
 get:return g.quest.hunt if is_instance_valid(g) else null

func attach(game,auto):
 g=game
 voice=not auto and "--voice" in OS.get_cmdline_user_args() and not g.sim.local
 if voice:g.testing=false

func _notification(what):
 if not is_instance_valid(g):return
 if what in [Node.NOTIFICATION_APPLICATION_PAUSED,Node.NOTIFICATION_APPLICATION_RESUMED]:g.notification(what)

func detach():
 if hunt:g.quest._close_hunt(g)
 if voice:g.testing=true
 g=null
