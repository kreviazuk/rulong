extends RefCounted

# Shared controls and scoring for assessed service shifts.
const SLIP="screen/payslip/"

static func target(g,key):
 var c=g.sim.careers
 var next=c.level(key)+1
 if next>=c.LEVELS.size():return "Promoted to "+c.promoted(key)
 var gap=c.LEVELS[next]-c.score(key)
 if gap>3:return "%d more points to take the promotion test"%(gap-3)
 return "%d more points to become %s. Pass for +1."%[gap,c.jobs[key].ranks[next]]

static func brief(g,f,key,who,rules):
 var c=g.sim.careers
 var next=c.level(key)+1
 g.panel(802,424,who+" · Promotion test","briefcase")
 g.txt(g.Life.ZH[g.room]+"   ·   3 hr    /    18 energy",713,34,17,g.TEAL,2)
 g.card(g.rect(21,72,760,93),g.NAVY,16,1)
 g.txt(c.promoted(key)+"   →   "+c.jobs[key].ranks[next],44,101,23,g.GOLD)
 g.txt("You have %d points. Promotion takes %d."%[c.score(key),c.LEVELS[next]],44,138,17,g.WHITE)
 g.txt("Pass for 1 bonus point",757,102,21,g.MINT,2)
 g.txt("Next base pay · $%d per shift"%(c.jobs[key].base+c.RAISES[next]),757,138,16,g.WHITE,2)
 for i in 3:
  var y=199+i*48
  g.ui.draw_circle(g.origin+Vector2(48,y),16.,g.MINT,true,-1.,true)
  g.txt(i+1,48,y,16,g.TEAL,1)
  g.txt(rules[i],80,y,18,g.INK,0,684)
 g.txt("Earn regular pay and points. No rewards if you leave early.",25,335,15,g.SLATE)
 g.button(21,356,241,49,"Career Center","back",g.PAPER)
 g.button(274,356,507,49,"Start test shift",f.CMD+"start",g.TEAL,"cash")

static func confirm_help(g,f,who,shortcut=""):
 g.panel(540,255,"Ask "+who+" for help?","chat")
 g.txt("Asking for help costs this shift's bonus point.",270,99,20,g.INK,1)
 g.txt("Keep playing. Regular pay and points are safe.",270,142,16,g.SLATE,1)
 g.button(21,181,242,53,"Try again myself",f.CMD+"cancel",g.TEAL)
 g.button(275,181,244,53,"Ask "+who+" for help"+shortcut,f.CMD+"ask",g.GOLD)

static func header(g,f,title,subtitle):
 g.panel(916,466,title,"chat")
 g.txt(subtitle,272,34,18,g.TEAL,0,156)
 g.button(433,12,132,45,"Show text" if f.audio_only else "Audio only",f.CMD+"audio",g.MINT if f.audio_only else g.PAPER,"",16)
 g.button(577,12,132,45,"Hide hints" if f.translated else "Hints",f.CMD+"zh",g.MINT,"",16)
 g.button(721,12,119,45,"Replay",f.CMD+"listen",g.GOLD,"sound",17)

static func replies(g,f,who,label,tip,selected=-1):
 var a=f.coach
 var q=a.question
 g.card(g.rect(318,70,578,91),g.PAPER,14,1)
 g.txt(q.ask if not f.audio_only else "Tap Replay to listen.",335,98 if f.translated else 114,20,g.INK,0,544)
 if f.translated:g.txt(q.cn,335,134,16,g.SLATE,0,544)
 if a.answered:
  g.card(g.rect(318,174,578,198),g.MINT,15,1)
  g.txt("✓   "+("Right on the first try" if a.wrong<0 else "Corrected"),338,206,18,g.TEAL)
  g.button(747,185,130,44,"Hear reply",f.CMD+"repeat",g.PAPER,"sound",16)
  g.txt(q.answers[0][0],338,258,20,g.INK,0,535)
  if f.translated:g.txt(q.answers[0][1],338,294,16,g.SLATE,0,535)
  g.txt(q.tip,338,341,17,g.TEAL,0,535)
  g.button(318,388,578,56,label,f.CMD+"continue",g.TEAL)
  return
 for i in 3:
  var y=173+i*77
  var option=q.answers[a.options[i]]
  var box=g.rect(318,y,578,67)
  g.card(box,Color("ffded3") if a.wrong==i else (g.CREAM if i==selected else g.PAPER),13,1,g.GOLD if i==selected else null,2)
  g.ui.draw_circle(g.origin+Vector2(349,y+33),17.,g.MINT,true,-1.,true)
  g.txt(i+1,349,y+33,17,g.TEAL,1)
  g.txt(option[0],380,y+(19 if f.translated else 33),18,g.INK,0,501)
  if f.translated:g.txt(option[1],380,y+48,15,g.SLATE,0,501)
  g.hit(box,f.CMD+"reply:"+str(i))
 g.txt(who+"    "+q.tip if a.wrong>=0 else tip,323,426,16,g.TEAL,0,568)

static func slip(g,pay,r,who,title,accuracy,outcome,advice):
 var c=g.sim.careers
 g.panel(776,440,title,"cash")
 g.txt("3 hr    ·    Energy −18    ·    Wallet $%d"%g.s.cash,692,34,17,g.TEAL,2)
 g.card(g.rect(21,69,734,128),g.NAVY,17,2)
 g.txt("+$%d"%pay.wage,44,111,36,g.GOLD)
 g.txt("Base pay $%d    +    Bonus $%d"%[pay.wage-pay.bonus,pay.bonus],44,165,17,g.CREAM)
 g.txt(outcome,731,108,22,g.MINT,2,432)
 g.txt(accuracy+" %d / %d     ·     Career points %d"%[pay.correct,pay.total,c.score(pay.job)],731,163,17,g.WHITE,2,435)
 var rank="Promoted to %s. Next base pay $%d."%[c.promoted(pay.job),c.base(pay.job)] if pay.promoted else target(g,pay.job)
 g.txt(rank,388,228,20,g.TEAL,1,716)
 g.card(g.rect(21,256,734,94),g.PAPER,13,1)
 g.txt(who+"    "+advice[1],40,282,18,g.INK,0,694)
 var assisted=pay.coaching.get("assisted",r.get("help",[]).count(true))
 var note="Hints %d    ·    New phrases +%d"%[assisted,pay.coaching.fresh]
 if pay.coaching.bond>0:note+="    ·    "+who+" Bond +1 bonus"
 g.txt(note,40,324,16,g.SLATE,0,605)
 g.button(691,298,50,44,"",SLIP+"listen",g.MINT,"sound")
 g.button(21,370,218,50,"Career center","back",g.PAPER)
 g.button(251,370,230,50,who+"'s log",SLIP+"report",g.MINT,"book")
 g.button(493,370,262,50,"Keep shopping",SLIP+"site",g.GOLD,"house")
