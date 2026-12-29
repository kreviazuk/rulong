extends RefCounted

const Book=preload("res://scripts/features/passport/book.gd")
const C="screen/passport/"
const SKY=Color("d9eff1")
const PEACH=Color("ffddc4")
const LEMON=Color("ffe8a8")
const SOFT_CARD=Color("f5efe0")

func stars_text(count:int)->String:
 var out=""
 for i in 3:out+="★" if i<count else "☆"
 return out

func draw(g,p):
 var coast=g.venues.coast
 if coast!=null and coast.active and is_instance_valid(coast.stage):
  g.ui.draw_texture_rect(coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 match p.mode:
  "gate":draw_gate(g,p)
  "exam":draw_exam(g,p)
  "exam_done":draw_exam_done(g,p)
  _:draw_hub(g,p)

func course_label(g,td):
 if td.get("lesson")=="Beach" and g.language.chinese:return "OPD 图解词典 · 海滩（推荐 2 关）"
 return g.language.display(td.course_label)

func topic(g,tr,tier):
 var official=[]
 for key in Book.LICENSES:
  var spec=Book.GATES[key]
  if spec[0]==tr.id and spec[1]==tier:official.append(g.language.display(spec[2]))
 if not official.is_empty():
  return ("持证 · " if g.language.chinese else "License · ")+" / ".join(official)
 var title=g.language.display(tr.tiers[tier-1].topic)
 if tr.id=="ocean" and tier==1:title="浮潜与海滩" if g.language.chinese else "Snorkeling at the beach"
 return ("练习 · " if g.language.chinese else "Practice · ")+title

func exam_label(g):
 return "10 题考证 →" if g.language.chinese else "10-question exam →"

func draw_hub(g,p):
 var total=0
 var detail={}
 var state=Book.read_state(g.s)
 g.panel(936,468,"Bay Passport","play_stars",C+"close")
 g.card(g.rect(252,13,208,42),LEMON,21,0)
 g.card(g.rect(470,13,204,42),g.MINT if state.passes>0 else SOFT_CARD,21,0)
 g.txt("Day Passes   ·   %d"%state.passes,572,33,16,g.TEAL if state.passes>0 else g.SLATE,1,186)
 g.button(686,12,176,44,"Word Park",C+"word_park",g.GOLD,"book",17)
 for i in Book.TRACKS.size():
  var tr=Book.TRACKS[i]
  var info=Book.evaluate_track(g.s,tr)
  total+=info.stars
  if i==p.selected:detail=info
  var x=18+(i%2)*224
  var y=68+(i/2)*96
  var selected=i==p.selected
  var bg=g.MINT if info.stars==3 else (LEMON if selected else SOFT_CARD)
  var stroke=g.TEAL if selected else Color("183a431f")
  var box=g.rect(x,y,214,86)
  g.card(box,bg,15,2,stroke,2 if selected else 1)
  g.pic(tr.icon,x+28,y+28,30)
  g.txt(tr.title,x+50,y+26,16,g.INK,0,154)
  g.raw_txt(stars_text(info.stars),x+18,y+62,18,g.CORAL if info.stars>0 else g.SLATE,0,76)
  var mastery="Lv.%d"%info.mastery
  if tr.id not in ["commerce","bonds"]:mastery+="  +%d%%"%info.bonus_pct
  g.txt(mastery,x+202,y+62,14,g.TEAL,2,114)
  g.hit(box,C+"select:"+str(i))
 var cur=Book.TRACKS[p.selected]
 g.txt("Stars   ★ %d / 24"%total,356,33,17,g.INK,1,188)
 g.card(g.rect(472,68,446,382),g.PAPER,18,2,Color("183a4322"),1)
 g.pic(cur.icon,506,99,36)
 g.txt(cur.title,534,90,22,g.INK,0,256)
 var note="日常活动无需证照，完成课程或考试可得星章。" if g.language.chinese else "Everyday activities are open. Study or test for stars."
 g.raw_txt(note,534,114,15,g.TEAL,0,368)
 for t in 3:
  var td=cur.tiers[t]
  var prog=detail.tiers[t]
  var unlocked=detail.stars>=t+1
  var targeted=p.focus_tier==t+1
  var ry=136+t*78
  var rbox=g.rect(488,ry,414,70)
  var row_bg=g.MINT if unlocked else (LEMON if targeted else SKY)
  g.card(rbox,row_bg,13,1,g.TEAL if targeted else null,2 if targeted else 1)
  var badge=stars_text(t+1).left(t+1)
  g.raw_txt(badge,502,ry+20,16,g.CORAL if unlocked else g.TEAL,0,54)
  g.raw_txt(topic(g,cur,t+1),558,ry+20,16,g.INK,0,262)
  var status=("已获得" if g.language.chinese else "Earned") if unlocked else "%d / %d"%[prog.done,prog.need]
  g.txt(status,890,ry+20,14,g.TEAL if unlocked else g.SLATE,2,72)
  g.raw_txt(course_label(g,td),502,ry+46,14,g.SLATE,0,388)
  g.hit(rbox,C+"tier:"+str(t+1))
 var target_tier=clampi(p.focus_tier,1,3)
 if detail.stars<3:
  g.button(488,382,202,54,"Open Lesson  →",C+"study:"+str(target_tier),g.TEAL,"book",17)
  g.button(700,382,202,54,exam_label(g),C+"exam:"+str(target_tier),g.GOLD,"play_stars",17)
 else:
  g.button(488,382,414,54,"All 3 Stars Unlocked   ·   Practice More",C+"study:"+str(target_tier),g.TEAL,"book",17)

func draw_gate(g,p):
 var spec=Book.GATES[p.gate_key]
 var tr=Book.track_by_id(spec[0])
 var need_stars=int(spec[1])
 var detail=Book.evaluate_track(g.s,tr)
 var td=tr.tiers[need_stars-1]
 var prog=detail.tiers[need_stars-1]
 var state=Book.read_state(g.s)
 g.panel(760,412,"License Required","play_stars",C+"close")
 g.card(g.rect(24,70,712,108),g.NAVY,18,2)
 g.pic(tr.icon,64,124,44)
 g.txt(spec[2],102,102,24,g.WHITE,0,460)
 g.txt("Requires  %s   ·   %s"%[tr.title,stars_text(need_stars)],102,140,17,g.GOLD,0,500)
 g.button(586,98,132,48,"Passport",C+"hub",SKY,"",16)
 g.card(g.rect(24,192,712,118),SOFT_CARD,16,1)
 g.txt("Recommended Word Park Unit",44,218,16,g.TEAL,0,440)
 g.txt("Progress   %d / %d"%[prog.done,prog.need],716,218,16,g.SLATE,2,200)
 g.raw_txt(course_label(g,td),44,250,21,g.INK,0,670)
 g.txt("Learn these words in Word Park, or pass a 10-question exam right now.",44,284,15,g.SLATE,0,672)
 g.button(24,330,236,60,"Quick Prep  →",C+"gate_study",g.TEAL,"book",18)
 g.button(272,330,224,60,exam_label(g),C+"gate_exam",g.GOLD,"play_stars",18)
 if state.passes>0:
  g.button(508,330,228,60,"Use Day Pass (%d)"%state.passes,C+"gate_pass",g.MINT,"",17)
 else:
  g.card(g.rect(508,330,228,60),PEACH,15,1)
  g.txt("Day Pass · 0",622,350,15,g.INK,1,206)
  g.txt("Clear Mistakes in Word Park",622,373,12,g.SLATE,1,210)
  g.hit(g.rect(508,330,228,60),C+"word_park_review")

func draw_exam(g,p):
 var tr=Book.TRACKS[p.selected]
 var word=p.exam_words[p.exam_index]
 var total=p.exam_words.size()
 var checked=p.exam_picked!=-1
 var ok=p.exam_picked==p.exam_right
 g.panel(900,456,"%s   ·   %s Exam"%[tr.title,stars_text(p.exam_tier)],"play_stars",C+"exam_abort")
 g.bar(24,70,710,float(p.exam_index+(1 if checked else 0))/maxi(1,total))
 g.txt("%d / %d   ·   Need %d"%[p.exam_index+1,total,p.exam_need],876,72,15,g.SLATE,2,154)
 g.card(g.rect(24,94,852,104),g.NAVY,18,2)
 g.txt("Pick the matching meaning" if not p.exam_reverse else "Pick the English expression",450,118,15,g.MINT,1,680)
 var prompt=p.exam_book.clue(g.language,word) if p.exam_reverse else p.exam_book.label(word)
 g.raw_txt(prompt,450,158,31,g.WHITE,1,720)
 if not p.exam_reverse or checked:
  g.button(800,122,58,52,"",C+"exam_listen",g.GOLD,"sound")
 for i in p.exam_options.size():
  var x=24+(i%2)*432
  var y=214+(i/2)*76
  var box=g.rect(x,y,420,66)
  var good=checked and i==p.exam_right
  var bad=checked and i==p.exam_picked and not ok
  var bg=g.MINT if good else (PEACH if bad else SKY)
  g.card(box,bg,15,2,g.TEAL if good else (g.CORAL if bad else null),2)
  g.ui.draw_circle(g.origin+Vector2(x+30,y+33),17,g.PAPER,true,-1,true)
  g.txt("✓" if good else ("×" if bad else "ABCD"[i]),x+30,y+32,18,g.INK,1,28)
  var opt=p.exam_options[i]
  var label=p.exam_book.label(opt) if p.exam_reverse else p.exam_book.clue(g.language,opt)
  g.raw_txt(label,x+60,y+32,20,g.INK,0,344)
  if not checked:g.hit(box,C+"exam_pick:"+str(i))
 if checked:
  var msg="Correct!" if ok else "Not quite — keep going."
  g.txt(msg,28,396,19,g.TEAL if ok else g.CORAL,0,540)
  g.raw_txt(p.exam_book.label(word)+"   ·   "+p.exam_book.clue(g.language,word),28,426,17,g.INK,0,560)
  g.button(624,382,252,58,"Finish Exam" if p.exam_index+1>=total else "Next  →",C+"exam_next",g.TEAL,"",19)
 else:
  var scoring="已答对 %d / %d   ·   错词进入复习，考试不改变已掌握词数。" if g.language.chinese else "Score %d / %d   ·   Errors go to review. Only practice marks words as learned."
  g.raw_txt(scoring%[p.exam_correct,p.exam_index],28,412,16,g.SLATE,0,780)

func draw_exam_done(g,p):
 var tr=Book.TRACKS[p.selected]
 g.panel(760,390,"License Exam Result","play_stars",C+"close")
 g.card(g.rect(24,72,712,216),g.NAVY,18,2)
 g.pic(tr.icon,380,118,46)
 if p.exam_passed:
  var result="考证通过   %s" if g.language.chinese else "Exam passed   %s"
  g.raw_txt(result%stars_text(p.exam_tier),380,164,28,g.GOLD,1,660)
  var note="Score %d / %d"%[p.exam_correct,p.exam_words.size()]
  if p.exam_correct<p.exam_words.size():note+=("   ·   错词已加入复习" if g.language.chinese else "   ·   Mistake saved for review")
  g.txt(note,380,206,19,g.MINT,1,640)
  g.raw_txt(topic(g,tr,p.exam_tier),380,246,17,g.WHITE,1,660)
  if p.pending_ready(g):
   g.button(24,310,340,58,"Back to Passport",C+"hub",g.PALE,"",18)
   g.button(384,310,352,58,"Start Activity  →",C+"resume_gate",g.TEAL,"compass",19)
  else:
   g.button(210,310,340,58,"Back to Passport",C+"hub",g.TEAL,"",19)
 else:
  if p.exam_save_failed:
   g.raw_txt("证照保存失败，请检查可用空间。" if g.language.chinese else "Could not save your certificate. Check free space.",380,175,22,PEACH,1,665)
  else:
   g.txt("Almost There   ·   %d / %d"%[p.exam_correct,p.exam_words.size()],380,164,26,PEACH,1,660)
   var note="需答对 %d 题，错词已加入复习。" if g.language.chinese else "Need %d correct answers. Mistakes saved for review."
   g.raw_txt(note%p.exam_need,380,210,18,g.WHITE,1,650)
  if p.exam_save_failed:
   g.button(24,310,340,58,"Back to Passport",C+"hub",g.PALE,"",18)
   g.button(384,310,352,58,"重新保存" if g.language.chinese else "Save again",C+"retry_save",g.TEAL,"",19)
   return
  g.button(24,310,226,58,"Back",C+"hub",g.PALE,"",18)
  g.button(264,310,232,58,"Retry Exam",C+"exam:"+str(p.exam_tier),g.GOLD,"",18)
  g.button(510,310,226,58,"Review mistakes",C+"word_park_review",g.TEAL,"book",18)
