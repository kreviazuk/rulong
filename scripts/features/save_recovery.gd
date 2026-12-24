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
 g.panel(610,286,"暂时无法打开进度","book",C+"exit")
 g.txt("已暂停自动保存，原文件会保留。",30,107,21)
 g.txt("请检查存储空间或恢复备份，再重新读取。",30,153,16,g.SLATE,0,552)
 g.button(26,206,268,54,"退出游戏",C+"exit",g.PAPER)
 g.button(310,206,272,54,"重新读取",C+"retry",g.GOLD)
