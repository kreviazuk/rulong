extends RefCounted
const C="screen/coast/"
const SEA=Color("102b3bf5")
const LINE=Color("ffffff49")
const Data=preload("res://scripts/features/coast_stories.gd")
const Book=preload("res://scripts/features/coast_events.gd")
const Album=preload("res://scripts/features/coast_album.gd")

static func prompt(g,f,r,y):
 var t=f.town
 if t.curb(f):
  f.hud.pill(g,r-158,y,158,"Cross together" if g.sim.with_ruby() else "Cross street","cross","",true)
  r-=168
 for i in t.paths.size():
  if not t.near(f,i) or t.offers[i]<0:continue
  var row=Data.EVENTS[t.offers[i]]
  var title=Data.PEOPLE[i].name+"  ·  "+row.title
  f.hud.pill(g,r-204,y,204,title,"meet:"+str(i),"",not Book.found(g.s,t.offers[i]))
  return

static func overlay(g,f):
 match f.mode:
  "people":Album.draw(g,f)
  "meet","heard":conversation(g,f)
  "wait","cross":crossing(g,f)
  _:return false
 return true

static func crossing(g,f):
 var waiting=f.mode=="wait"
 var t=f.town
 var w=464.
 var x=round((g.view.x-w)*.5)
 var y=g.view.y-94.
 g.card(g.rect(x,y,w,76),SEA,22,3,LINE)
 var color=g.GOLD if waiting else g.MINT
 g.ui.draw_circle(Vector2(x+24,y+24),6.,color,true,-1.,true)
 var words=t.crossing_line(g,waiting)
 if f.stroll.active():words="With "+g.Life.PEOPLE[f.stroll.who]+"  ·  To "+f.guide.NAMES[f.stroll.site]
 g.txt(words,x+41,y+23,18,g.PAPER,0,w-60)
 var label="Wait for the walk signal." if waiting else ("Traffic has stopped. Cross together." if g.sim.with_ruby() else "Traffic has stopped. You can cross.")
 if not g.s.cn:label="Wait" if waiting else "Walk"
 g.txt(label,x+40,y+51,16,color)
 if waiting:g.button(x+w-88,y+31,76,38,"Cancel",C+"back",g.PAPER,"",15)

static func conversation(g,f):
 var t=f.town
 var row=t.line
 var who=Data.PEOPLE[t.who].name
 var asking=f.mode=="meet"
 var w=minf(g.view.x-2*g.margin,888. if asking else 746.)
 var h=(188. if asking else 171.)-(0. if g.s.cn else (23. if asking else 44.))
 if t.review:
  g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("0a223d66"))
  h+=68.
 g.origin=Vector2((g.view.x-w)*.5,(g.view.y-h)*.5 if t.review else g.view.y-h-14.).round()
 g.card(g.rect(0,0,w,h),SEA,22,4,LINE)
 var status=who+"  ·  "+row.title
 if asking:
  var hint="Reply with Ruby" if g.sim.with_ruby() else "Choose a reply"
  status+="    "+(hint if t.wrong<0 else "Listen again and try a different reply.")
 elif t.review:status+="    Town Journal"
 else:status+="    "+("Saved to your journal" if t.fresh else "Review complete")
 g.txt(status,22,28,16,g.GOLD,0,w-249)
 f.hud.pill(g,w-184,8,119,"Replay audio" if asking else "Hear answer","listen","sound")
 g.close_btn(w-54,9,C+"back")
 if asking:
  g.txt(row.ask,22,63,21,g.WHITE,0,w-45)
  if g.s.cn:g.txt(row.zh,23,89,16,g.MINT,0,w-45)
  var col=(w-48.)/3.
  for j in 3:
   var n=t.options[j]
   var line=row.answer if n==0 else row.others[n-1]
   f.hud.option(g,line,14+j*(col+10),h-78,col,t.wrong==j,j,"pick")
 else:
  var y=62.
  if t.review:
   f.hud.pill(g,w-130,y,114,"Hear question","question","sound")
   g.txt(row.ask,23,y+3,19,g.WHITE,0,w-165)
   if g.s.cn:g.txt(row.zh,23,y+29,15,g.MINT,0,w-165)
   y+=68.
  g.txt(row.answer,23,y,20,g.WHITE,0,w-46)
  if g.s.cn:g.txt(row.meaning,23,y+24,15,g.MINT,0,w-46)
  y+=55. if g.s.cn else 36.
  g.txt(who+"   "+row.thanks,23,y,18,g.PAPER,0,w-165)
  if g.s.cn:g.txt(row.thanks_zh,23,y+24,15,g.MINT,0,w-165)
  f.hud.pill(g,w-130,h-57,114,"Hear reply","thanks","sound")
