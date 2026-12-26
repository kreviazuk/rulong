extends RefCounted

const Coach=preload("res://scripts/features/cafe_coaching.gd")
const Menu=preload("res://scripts/features/cafe_items.gd")
const JOURNAL="screen/cafe_journal/"

static func progress(g):
 var c=g.sim.careers
 var next=c.level("barista")+1
 if next>=c.LEVELS.size():return "Top rank   ·   "+c.promoted("barista")
 var left=c.LEVELS[next]-int(c.record("barista").points)
 return "%d points to %s   ·   Base pay $%d"%[left,c.jobs.barista.ranks[next],c.jobs.barista.base+c.RAISES[next]]

static func result(g,f):
 var outcome=f.receipt.coaching
 var r=Coach.read(g.s)
 if outcome.trained<0:
  if f.correct==3:return "Mia    All three right! Try new phrases next shift."
  var i=Coach.recommend(r)
  return "Mia    Remember %s? Let's practice %s next."%[r.guests[i],Coach.SKILLS[i]]
 if not outcome.applied:return "Mia    "+r.guests[outcome.trained]+" · Nice recovery. Try again next shift."
 var line="Teamwork   ·   "+Coach.SKILLS[outcome.trained]
 if outcome.bond>0:line+="   ·   Mia bond +1"
 if outcome.fresh:line+="   ·   New phrase +1"
 return line

static func practice(g,f):
 var r=Coach.read(g.s)
 var chosen=f.skill
 var lesson=Coach.lesson(r,chosen)
 var ready=f.step=="ready"
 var can_pick=g.sim.careers.level("barista")>0 and not ready
 g.panel(926,466,"Team up with Mia","cup")
 g.txt("Warm-up   /   "+Coach.SKILLS[chosen],254,34,18,g.TEAL,0,275)
 g.button(577,12,134,45,"Hide hints" if f.cn else "Hints",f.CMD+"cn",g.MINT,"",16)
 g.button(721,12,123,45,"Replay",f.CMD+"listen",g.GOLD,"sound",17)
 g.card(g.rect(21,68,306,378),g.NAVY,17,2)
 var badge=g.rect(39,85,68,68)
 g.card(badge,f.MILK,14,0)
 if is_instance_valid(f.portrait):g.ui.draw_texture_rect(f.portrait.get_texture(),badge,false)
 g.txt("Mia",124,101,23,g.GOLD)
 g.txt("Day %d counter shift"%r.day,124,135,16,g.MINT)
 g.txt(Coach.recall(r,chosen,f.SpecialOrder.journal_index(g.s,chosen)),38,183,17,g.WHITE,0,272)
 g.txt(Coach.FEEDBACK[r.issues[chosen]],38,213,16,g.MINT,0,272)
 var label="Practice chosen for this shift" if ready else ("Pick a skill to practice" if can_pick else "Choose a skill once you're a barista")
 g.txt(label,38,257,15,g.GOLD,0,264)
 for i in 3:
  var y=278+i*53
  var active=chosen==i
  var box=g.rect(35,y,278,46)
  g.card(box,g.MINT if active else Color("28545a"),10,0)
  g.txt(Coach.SKILLS[i],48,y+23,16,g.INK if active else g.WHITE)
  g.txt("First try %d / %d"%[r.hits[i],r.shifts],300,y+23,15,g.TEAL if active else g.MINT,2,138)
  if can_pick:g.hit(box,f.CMD+"skill:"+str(i))
 g.card(g.rect(344,68,560,89),f.MILK,15,1)
 g.txt(lesson.ask,363,97 if f.cn else 112,20,f.BROWN,0,523)
 if f.cn:g.txt(lesson.cn,363,133,16,g.SLATE,0,523)
 if ready:
  g.card(g.rect(344,169,560,193),g.PAPER,15,1)
  g.txt("✓   Use this reply",366,199,19,g.TEAL)
  g.button(749,181,134,44,"Listen",f.CMD+"repeat",g.MINT,"sound",16)
  g.txt(lesson.answers[0][0],366,250,20,g.INK,0,515)
  if f.cn:g.txt(lesson.answers[0][1],366,284,16,g.SLATE,0,515)
  g.txt(lesson.tip,366,328,17,f.BROWN,0,515)
  g.txt("Ace order %d on your first try for teamwork credit at shift end."%(chosen+1),348,384,16,g.TEAL,0,547)
  g.button(344,405,560,44,"Start shift",f.CMD+"begin",g.TEAL,"briefcase",17)
  return
 for i in 3:
  var y=169+i*71
  var pair=lesson.answers[f.choices[i]]
  var box=g.rect(344,y,560,64)
  var missed=f.missed==i
  g.card(box,f.ROSE if missed else g.PAPER,13,1)
  g.ui.draw_circle(g.origin+Vector2(373,y+32),16.,g.CORAL if missed else g.MINT,true,-1.,true)
  g.txt("×" if missed else str(i+1),373,y+32,16,g.WHITE if missed else g.TEAL,1)
  g.txt(pair[0],404,y+(18 if f.cn else 32),18,g.INK,0,485)
  if f.cn:g.txt(pair[1],404,y+46,15,g.SLATE,0,485)
  g.hit(box,f.CMD+"try:"+str(i))
 g.txt("How would you reply?" if f.missed<0 else "Try again",348,398,17,g.INK)
 g.txt("Practice won't affect wages or tips." if f.missed<0 else lesson.tip,348,429,16,g.SLATE,0,360)
 g.button(720,389,184,57,"Skip to shift",f.CMD+"begin",g.PAPER,"",17)

static func journal(g,f,ticket):
 var r=Coach.read(g.s)
 var i=f.journal_skill
 g.panel(926,466,"Mia's shift log","book")
 g.txt("%d shifts    ·    %d team wins    ·    Mia bond %d"%[r.shifts,r.together,g.sim.greet(1)],840,34,17,g.TEAL,2,552)
 g.card(g.rect(21,68,304,378),g.NAVY,16,2)
 g.txt(g.sim.careers.promoted("barista"),40,102,23,g.GOLD)
 g.txt("%d pts"%g.sim.careers.record("barista").points,303,102,18,g.MINT,2)
 g.txt(progress(g),40,142,16,g.WHITE,0,265)
 g.txt("Skill",40,194,16,g.MINT)
 g.txt("First try / Shifts",305,194,15,g.MINT,2)
 for j in 3:
  var y=218+72*j
  var box=g.rect(34,y,278,63)
  var active=j==i
  g.card(box,g.PAPER if active else Color("28545a"),12,0)
  g.txt(Coach.SKILLS[j],48,y+21,17,g.INK if active else g.WHITE)
  g.txt("%d / %d"%[r.hits[j],r.shifts],297,y+21,16,g.TEAL if active else g.MINT,2,120)
  g.bar(48,y+43,249,float(r.hits[j])/r.shifts,g.TEAL if active else g.GOLD)
  g.hit(box,JOURNAL+"view:"+str(j))
 g.card(g.rect(342,68,562,378),g.PAPER,16,2)
 g.txt("Day %d   ·   %s"%[r.day,ticket.guest],362,99,21,g.INK,0,308)
 g.txt("Mia recommends this skill" if i==Coach.recommend(r) else Coach.SKILLS[i],882,99,16,g.TEAL,2,194)
 f.SpecialOrder.draw_drink(g,ticket,391,158,72)
 Menu.draw(g,ticket.goal[1],427,122,72,72)
 g.txt(Coach.recall(r,i,ticket.get("special",-1)),510,146,17,g.INK,0,374)
 g.txt(Coach.FEEDBACK[r.issues[i]],510,177,16,g.TEAL,0,374)
 for j in 2:
  var y=203+j*116
  var who=ticket.guest if j==0 else "You"
  var en=ticket.en if j==0 else ticket.say[0][0]
  var zh=ticket.zh if j==0 else ticket.say[0][1]
  g.card(g.rect(355,y,535,108),f.MILK if j==0 else g.MINT,12,0)
  g.txt(who,371,y+17,15,f.BROWN if j==0 else g.TEAL)
  var wraps=g.FONT.get_string_size(en,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x>449
  var start=g.origin+Vector2(371,y+(45 if wraps else 57))
  g.ui.draw_multiline_string(g.FONT,start,en,HORIZONTAL_ALIGNMENT_LEFT,449,17,2,g.INK)
  g.txt(zh,371,y+89,15,g.SLATE,0,449)
  g.button(829,y+29,49,49,"",JOURNAL+("order" if j==0 else "listen"),g.PAPER,"sound")
