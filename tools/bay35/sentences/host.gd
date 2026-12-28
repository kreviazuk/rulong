extends RefCounted

# Local routing adapter. The original park, its book and its screen remain
# alive. For this preview only we borrow the existing modal slot over the
# preview, including the real focus, save, input and draw lifecycle.
const OPEN = "sentences:open"
var controller
var screen

func attach(g):
 controller = load("res://scripts/features/bay35/sentences/main.gd")
 screen = g.venues.screen_for(g.venues.word_park.PAGE)
 screen.run = paint
 screen.command = command

func detach(g):
 if g.quest.hunt and g.quest.hunt.get_script() == controller:
  g.quest._close_hunt(g)
 screen.run = g.venues.word_park.paint
 screen.command = g.venues.word_park.command
 screen = null

func paint(g):
 var park = g.venues.word_park
 park.paint(g)
 if park.mode != "preview" or not g.sim.is_solo():return
 # Split only the footer note area. All original hit regions stay intact.
 var todo = 0
 for word in park.cards:
  if not park.book.progress.known.has(word[0]):todo += 1
 var note = "Up to $%d left to earn" % (todo * park.Book.WORD_REWARD + park.Book.BONUS) if todo else "Already cleared. No repeat rewards."
 if park.review:note = "Correct answers leave this list. New words still earn rewards."
 g.card(g.rect(17,399,591,53),Color(g.quiet.SHEET,1.),0,0)
 g.txt(note,24,425,16,g.TEAL,0,365)
 g.button(404,399,203,53,controller.entry_label(g),park.ui.C + OPEN,g.GOLD,"",18,true)

func command(g,op):
 var park = g.venues.word_park
 if op != OPEN:
  park.command(g,op)
  return
 if park.mode != "preview" or g.quest.hunt or not g.sim.is_solo() or not g.quest.pauses.is_empty():return
 var activity = controller.new()
 activity.start(g)
 if activity.mount(g,g):g.quest.hunt = activity
 else:activity.release()
 g.ui.queue_redraw()
