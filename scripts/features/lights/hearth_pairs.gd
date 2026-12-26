extends RefCounted
# Each turn reveals two cards. The opponent only knows previously exposed faces.
const B=preload("res://scripts/features/lights/hearth_book.gd")
const Art=preload("res://scripts/features/lights/build_art.gd")
const FACES=[1,2,3,6,12,13,15,20,23]
const PAPER="fff7e2"
const DARK="173f4a"
const GOLD="ffcb68"
var keys=[]
var names=[]
var deck=[]
var claimed=[]
var memory=[]
var exposed=[]
var points=[0,0]
var turn=0
var delay=0.
var attempts=0
var done=false
var line=""
var recall=4

func deal(h,w,me,guest):
 keys=[me,guest]
 names=[w.members[me].name,"独自挑战" if guest=="" else w.members[guest].name]
 if guest!="":recall=clampi(int(w.members[guest].age/3)+2,3,8)
 var faces=FACES.duplicate()
 faces.shuffle()
 deck=faces.slice(0,6)+faces.slice(0,6)
 deck.shuffle()
 claimed.resize(12)
 claimed.fill(-1)
 line="找出六对相同图案"

func rect(i):
 return Rect2(34+(i%4)*153,23+(i/4)*137,138,123)

func flip(i):
 if done or i not in range(12) or i in exposed or claimed[i]>=0 or exposed.size()==2:return
 exposed.append(i)
 memory.erase(i)
 memory.append(i)
 while memory.size()>recall:memory.pop_front()
 if exposed.size()==2:
  delay=.85
  line="配成一对！" if deck[exposed[0]]==deck[exposed[1]] else "记住它们的位置"
 else:delay=.7

func opponent():
 var unseen=[]
 for i in 12:
  if claimed[i]==-1 and not exposed.has(i):unseen.append(i)
 for i in memory:
  if i not in unseen:continue
  if exposed.size()==1:
   if deck[i]==deck[exposed[0]]:return i
  else:
   for j in memory:
    if j!=i and j in unseen and deck[i]==deck[j]:return i
 var new_cards=unseen.filter(func(n):return not memory.has(n))
 return unseen.pick_random() if new_cards.is_empty() else new_cards.pick_random()

func tick(h,w,dt):
 if done:return
 delay-=dt
 if delay>0:return
 if exposed.size()<2:
  if turn==1:flip(opponent())
  return
 attempts+=1
 var match_found=deck[exposed[0]]==deck[exposed[1]]
 if match_found:
  points[turn]+=1
  for i in exposed:
   claimed[i]=turn
   memory.erase(i)
 elif keys[1]!="":turn=1-turn
 exposed.clear()
 delay=.71
 line="配对成功，继续翻牌" if match_found else "再试试看"
 if points[0]+points[1]<6:return
 done=true
 line="平局" if points[0]==points[1] else names[int(points[1]>points[0])]+" 赢了"
 if keys[1]=="":line="用 %d 次找齐六对"%attempts
 if h.data.play==h.s.day:
  line+="  ·  练习局"
  return
 h.data.play=h.s.day
 h.sim.advance(20)
 for key in keys:
  if key=="":continue
  var r=h.data.actors[key]
  B.benefit(h.sim,key,r,{"fun":25,"social":15},0)
  B.feel(h.s,r,1)
  B.gain(h,key,w.members[key],3)
  if key.begins_with("p"):B.Visits.remember(h.sim,w.members[key].id,"一起玩翻翻乐")
 var text=names[0]+(" 和 "+names[1] if keys[1]!="" else "")+" 玩翻翻乐  ·  "+line
 h.sim.event(text)
 B.note(h,text)
 h.save()

func input(g,kind,p):
 if kind!="down":return
 if Rect2(681,363,278,55).has_point(p):
  g.change("home")
  return
 if turn or done:return
 for i in 12:
  if rect(i).has_point(p):flip(i)

func draw(h):
 h.box(0,0,1000,450,"195750")
 for i in 12:
  var t=rect(i)
  var x=t.position.x
  var y=t.position.y
  var c=t.get_center()
  var face=claimed[i]>=0 or exposed.has(i)
  h.box(x,y+5,138,123,"0d3835",15)
  h.box(x,y,138,123,["f9cd76","9bded8"][claimed[i]] if claimed[i]>=0 else PAPER,15)
  if face:
   h.oval(c.x,c.y-9,49,37,"fff7e5")
   Art.thing(h,deck[i],c.x,c.y-11)
   h.text(B.P.STUFF[deck[i]],c.x,c.y+36,16,DARK)
  else:
   h.box(x+6,y+6,126,111,"317e87",12)
   for j in 8:
    var a=Vector2.from_angle(j*PI*.25)
    h.dot(c.x+a.x*25,c.y+a.y*25,6,"63aca5")
   h.text(i+1,c.x,c.y,25,PAPER)
 h.box(657,17,326,415,PAPER,20)
 h.text("家里的翻翻乐",820,56,27,DARK)
 for i in 2:
  h.box(680,90+i*64,279,53,GOLD if i==turn and not done else "d7e7dc",13)
  h.text(names[i],766,117+i*64,19,DARK,153)
  h.text(str(points[i])+" 对" if i==0 or keys[i]!="" else "%d 次"%attempts,915,117+i*64,18,DARK)
 h.text(line,820,245,20,DARK,278)
 h.text("本局完成" if done else names[turn]+" 翻牌",820,288,18,"9e583f",271)
 h.text("每天首局完成用时 20 分钟",820,324,15,DARK)
 h.btn(681,363,278,55,"回家" if done else "离开本局",GOLD)
