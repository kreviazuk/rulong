extends RefCounted

const PAGE="screen/save_recovery"
const C=PAGE+"/"

func register(v):
 v.add_screen("save_recovery",draw,back,command)

func back(g):
 if not g.testing:g.get_tree().quit()

func command(g,op):
 if op=="exit":back(g)
 if op=="retry" and not g.testing:g.get_tree().reload_current_scene()

func draw(g):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),g.NAVY)
 g.panel(610,286,"Couldn't load your save","book",C+"exit")
 g.txt("Autosave paused. Your original file is safe.",30,107,21)
 g.txt("Check free space or restore a backup, then reload.",30,153,16,g.SLATE,0,552)
 g.button(26,206,268,54,"Quit game",C+"exit",g.PAPER)
 g.button(310,206,272,54,"Reload",C+"retry",g.GOLD)
