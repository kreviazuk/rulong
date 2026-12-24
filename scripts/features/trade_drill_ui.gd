extends RefCounted

const C = "screen/learning/"
const Art = preload("res://scripts/features/trade_art.gd")

static func draw(g, f):
 var t = f.trade
 var row = t.row
 g.panel(926, 466, t.practice_title(g) + "    %d / %d" % [t.cursor + 1, t.queue.size()], "ruby" if g.sim.with_ruby() else "planner")
 if f.mode == "drill":
  g.button(486, 16, 108, 42, "已提示" if t.hinted else "提示", C + "hint", g.GOLD if t.hinted else g.MINT, "", 17)
 g.button(604, 16, 114, 42, "听 Ruby" if g.sim.with_ruby() else "听清单", C + "listen", g.TEAL, "", 17)
 g.button(728, 16, 114, 42, "隐藏中文" if f.cn else "显示中文", C + "cn", g.NAVY if f.cn else g.MINT, "", 17)
 _draw_cue(g, f, t, row)
 if f.mode == "encouraged":
  _draw_encouraged(g, f, t, row)
 else:
  _draw_drill(g, f, t, row)

static func _draw_cue(g, f, t, row):
 g.card(g.rect(22, 76, 882, 115), g.INK, 18, 4)
 Art.draw(g.ui, t.npc, g.origin + Vector2(78, 134), 38)
 g.txt(t.shop_name(), 136, 97, 15, g.GOLD, 0, 280)
 g.txt("口语练习 · 不消费", 886, 97, 14, Color("9FB3C8"), 2, 240)
 if f.cn:
  g.txt(str(row.get("cue", "")), 136, 132, 22, g.WHITE, 0, 750)
  g.txt(str(row.get("cue_zh", "")), 136, 166, 16, Color("C8D6E5"), 0, 750)
 else:
  g.txt(str(row.get("cue", "")), 136, 144, 23, g.WHITE, 0, 750)

static func _draw_drill(g, f, t, row):
 var strip_bg = Color("FFF5D6") if t.hinted else (Color("FDECEB") if t.wrong >= 0 and f.message != "" else g.PAPER)
 var tip = "试着用英语回应 Ruby 的心愿" if t.spoken else "选一句自然的话回应 Ruby"
 if not g.sim.with_ruby():tip = "试着用英语告诉店员你要买什么" if t.spoken else "按清单选一句合适的英语"
 var strip_txt = "参考  " + str(row.get("say", "")) if t.hinted else (f.message if f.message != "" else tip)
 var strip_col = g.INK if t.hinted or f.message != "" else g.SLATE
 g.card(g.rect(22, 195, 738, 57), strip_bg, 14, 0)
 g.txt(strip_txt, 38, 224, 17, strip_col, 0, 706)
 g.button(772, 200, 132, 46, "自己说" if not t.spoken else "选回答", C + "method", g.NAVY, "", 17)
 if t.spoken:
  f.ui.input_controls(g, f, 276)
  tip = "说出或输入英文，同一件商品可以有不同说法。" if f.voice.has_mic() else "输入英文，同一件商品可以有不同说法。"
  if t.hinted and f.message != "":tip = f.message
  g.txt(tip, 26, 362, 15, g.SLATE, 0, 870)
 else:
  for i in range(min(3, t.choices.size())):
   var col = g.CORAL if i == t.wrong else g.NAVY
   g.button(22, 260 + i * 60, 882, 50, str(t.choices[i]), C + "decide:" + str(i), col, "", 17)

static func _draw_encouraged(g, f, t, row):
 g.button(486, 16, 108, 42, "到店试试", C + "in_store", g.GOLD, "", 17)
 var praise = "说得很自然，Ruby 听懂了！" if g.sim.with_ruby() else "说对了，和清单上的一样！"
 if t.assisted:praise = "借助提示完成了这句！"
 if f.message != "":praise = f.message
 g.card(g.rect(22, 202, 882, 48), Color("E6F6F0"), 14, 0)
 g.txt(praise, 40, 226, 17, g.INK, 0, 846)
 g.card(g.rect(22, 262, 882, 104), g.PAPER, 16, 2)
 g.txt("地道说法", 40, 284, 14, g.TEAL, 0, 200)
 g.txt(str(row.get("say", "")), 40, 314, 21, g.INK, 0, 846)
 if f.cn:g.txt(str(row.get("zh", "")), 40, 344, 16, g.SLATE, 0, 846)
 var due = "今天再试一次" if t.due_day <= g.s.day else "下次练习在第 %d 天" % t.due_day
 g.txt(due, 26, 408, 16, g.SLATE, 0, 480)
 var last = t.cursor + 1 >= t.queue.size()
 g.button(544, 382, 170, 50, "听示范", C + "model", g.TEAL, "", 17)
 g.button(726, 382, 178, 50, "完成" if last else "下一句", C + "continue", g.MINT, "", 17)
