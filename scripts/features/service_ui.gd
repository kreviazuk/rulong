extends RefCounted

# Shared controls and scoring for assessed service shifts.
const SLIP="screen/payslip/"

static func target(g,key):
 var c=g.sim.careers
 var next=c.level(key)+1
 if next>=c.LEVELS.size():return "已升为"+c.promoted(key)
 var gap=c.LEVELS[next]-c.score(key)
 if gap>3:return "再得 %d 分可参加晋升考核"%(gap-3)
 return "再得 %d 分升为%s，考核通过额外 +1"%[gap,c.jobs[key].ranks[next]]

static func brief(g,f,key,who,rules):
 var c=g.sim.careers
 var next=c.level(key)+1
 g.panel(802,424,who+" 的晋升考核","briefcase")
 g.txt(g.Life.ZH[g.room]+"   ·   3 小时    /    体力 18",713,34,17,g.TEAL,2)
 g.card(g.rect(21,72,760,93),g.NAVY,16,1)
 g.txt(c.promoted(key)+"   →   "+c.jobs[key].ranks[next],44,101,23,g.GOLD)
 g.txt("目前 %d 分，晋升需要 %d 分。"%[c.score(key),c.LEVELS[next]],44,138,17,g.WHITE)
 g.txt("通过考核额外 +1 分",757,102,21,g.MINT,2)
 g.txt("晋升后每班底薪 $%d"%(c.jobs[key].base+c.RAISES[next]),757,138,16,g.WHITE,2)
 for i in 3:
  var y=199+i*48
  g.ui.draw_circle(g.origin+Vector2(48,y),16.,g.MINT,true,-1.,true)
  g.txt(i+1,48,y,16,g.TEAL,1)
  g.txt(rules[i],80,y,18,g.INK,0,684)
 g.txt("工资和常规积分照常结算。中途退出不结算。",25,335,15,g.SLATE)
 g.button(21,356,241,49,"返回职业中心","back",g.PAPER)
 g.button(274,356,507,49,"开始考核班",f.CMD+"start",g.TEAL,"cash")

static func confirm_help(g,f,who,shortcut=""):
 g.panel(540,255,"要请 "+who+" 帮忙吗？","chat")
 g.txt("求助后，本班不再获得考核加分。",270,99,20,g.INK,1)
 g.txt("工资和常规积分不受影响，仍可继续答题。",270,142,16,g.SLATE,1)
 g.button(21,181,242,53,"自己再试试",f.CMD+"cancel",g.TEAL)
 g.button(275,181,244,53,"请 "+who+" 帮忙"+shortcut,f.CMD+"ask",g.GOLD)

static func header(g,f,title,subtitle):
 g.panel(916,466,title,"chat")
 g.txt(subtitle,272,34,18,g.TEAL,0,156)
 g.button(433,12,132,45,"显示英文" if f.audio_only else "只听英语",f.CMD+"audio",g.MINT if f.audio_only else g.PAPER,"",16)
 g.button(577,12,132,45,"收起中文" if f.translated else "看中文",f.CMD+"zh",g.MINT,"",16)
 g.button(721,12,119,45,"再听",f.CMD+"listen",g.GOLD,"sound",17)

static func replies(g,f,who,label,tip,selected=-1):
 var a=f.coach
 var q=a.question
 g.card(g.rect(318,70,578,91),g.PAPER,14,1)
 g.txt(q.ask if not f.audio_only else "点「再听」听英语",335,98 if f.translated else 114,20,g.INK,0,544)
 if f.translated:g.txt(q.cn,335,134,16,g.SLATE,0,544)
 if a.answered:
  g.card(g.rect(318,174,578,198),g.MINT,15,1)
  g.txt("✓   "+("第一次就答对了" if a.wrong<0 else "已经改正"),338,206,18,g.TEAL)
  g.button(747,185,130,44,"听回应",f.CMD+"repeat",g.PAPER,"sound",16)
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
 g.txt("3 小时    ·    体力 −18    ·    钱包 $%d"%g.s.cash,692,34,17,g.TEAL,2)
 g.card(g.rect(21,69,734,128),g.NAVY,17,2)
 g.txt("+$%d"%pay.wage,44,111,36,g.GOLD)
 g.txt("底薪 $%d    +    奖金 $%d"%[pay.wage-pay.bonus,pay.bonus],44,165,17,g.CREAM)
 g.txt(outcome,731,108,22,g.MINT,2,432)
 g.txt(accuracy+" %d / %d     ·     职业积分 %d"%[pay.correct,pay.total,c.score(pay.job)],731,163,17,g.WHITE,2,435)
 var rank="晋升为%s，下一班底薪 $%d"%[c.promoted(pay.job),c.base(pay.job)] if pay.promoted else target(g,pay.job)
 g.txt(rank,388,228,20,g.TEAL,1,716)
 g.card(g.rect(21,256,734,94),g.PAPER,13,1)
 g.txt(who+"    "+advice[1],40,282,18,g.INK,0,694)
 var assisted=pay.coaching.get("assisted",r.get("help",[]).count(true))
 var note="求助 %d 次    ·    新表达 +%d"%[assisted,pay.coaching.fresh]
 if pay.coaching.bond>0:note+="    ·    "+who+" 好感额外 +1"
 g.txt(note,40,324,16,g.SLATE,0,605)
 g.button(691,298,50,44,"",SLIP+"listen",g.MINT,"sound")
 g.button(21,370,218,50,"职业中心","back",g.PAPER)
 g.button(251,370,230,50,who+" 的记录",SLIP+"report",g.MINT,"book")
 g.button(493,370,262,50,"继续逛逛",SLIP+"site",g.GOLD,"house")
