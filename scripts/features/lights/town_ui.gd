extends RefCounted

const INK="193d47"
const PAPER="fff5df"
const MILK="fffdf3"
const GOLD="ffcb5b"
const TEAL="207766"
const SKY=["a9e7e2","324f7f","ffcb8b","aacee9"]
const FIELD=["94ce8a","539785","dfaa67","e3eff0"]
const LEAVES=["f59cad","347c6c","c86a3a","86b4c4"]
const GLOW=["ffedac","ffe9a8","fff3c9","fffceb"]
const ROOF=["d96850","35899e","7b6296","c55642","458776","a44942"]
const COLORS=["de846d","57c4d7","ffbe6f","ed8aad","7fa380","af704c","d89069","859cc6"]

static func plot(i):return Rect2(15+(i%3)*213,115+(i/3)*147,202,140)
static func room(i):return Rect2(14+(i%4)*150,119+(i/4)*148,140,136)

static func sky(h,season):
 h.box(0,0,1000,450,SKY[season])
 var glow=GLOW[season]
 h.dot(114,148,65,"ffffff2a")
 h.dot(114,148,49,glow)
 for i in 5:
  var x=fposmod(i*242+h.time*7,1290)-100
  var y=116+sin(i*3.2)*18
  h.oval(x,y,63,7,"fff8e8bf")
  h.oval(x-18,y-7,19,13,"fff8e8bf")
  h.oval(x+5,y-11,22,19,"fff8e8bf")
 for i in 11:
  h.oval(105*i,239,124,62+sin(i*8.12)*26,LEAVES[season])
  h.oval(97*i,268,139,77+sin(i*2.21)*21,FIELD[season])
 h.box(0,243,1000,207,FIELD[season])
 for j in 57:
  var x=posmod(179*j,1000)
  var y=254+posmod(j*j*7,192)
  h.oval(x,y,7+j%5,3,Color(Color(LEAVES[season]),.32))
 if season in [0,3]:
  for j in 28:
   var x=fposmod(j*137+sin(h.time+j)*20.,1000)
   var y=fposmod(j*45+h.time*(18+j%7),450.)
   h.oval(x,y,4,2.4,"ffded4" if season==0 else "ffffff")

static func model(h,x,y,i,level):
 var c=ROOF[i]
 h.oval(x,y+5,70,9,"173e5037")
 if i==0:
  h.box(x-49,y-19,98,21,"9c6746",8)
  for j in range(3+level*2):
   var xx=x-47+j*94./(2+level*2)
   var yy=y-20-10*sin(j*7.8)-18
   h.line(xx,y-14,xx,yy,"29724f",4)
   for k in 5:
    var v=Vector2.from_angle(k*TAU/5.)*8
    h.dot(xx+v.x,yy+v.y,7,[c,"fffbdf","ef8a9e"][j%3])
   h.dot(xx,yy,6,GOLD)
  return
 if i==1:
  h.oval(x,y,81,12,"4ab4c9")
  for j in 3:h.oval(x-36+j*31+sin(j+h.time)*13,y+3+j%2*5,17,2,"c5fbfb")
  h.poly([Vector2(x-41,y-18),Vector2(x+45,y-18),Vector2(x+23,y+1),Vector2(x-25,y+1)],"b16d44")
  h.line(x,y-13,x,y-81,INK,4)
  for d in [-1,1]:
   h.poly([Vector2(x+d*4,y-70),Vector2(x+d*4,y-23),Vector2(x+d*37,y-23)],"fffde6" if d==-1 else "ef825c")
  if level:h.line(x-34,y-13,x+36,y-13,GOLD,4)
  return
 if i==5:
  for v in [-1,1]:
   h.box(x+v*64-4,y-74,8,77,"8c4733",2)
   h.box(x+v*64-9,y-8,18,12,"655962",3)
  for j in 5:
   var xx=x-52+j*26
   var yy=y-53+sin(PI*j/4)*18
   if j<4:h.line(xx,yy-17,xx+26,y-70+sin(PI*(j+1)/4)*18,INK,2)
   h.line(xx,yy-17,xx,yy+20,"b4433c",3)
   h.oval(xx,yy,11,14,"ed6848" if j%2 else GOLD)
   h.oval(xx,yy,5,13,"ffe0a4")
  return
 var width=31 if i==3 else 49
 var height=62 if i==3 else 44+7*level
 h.box(x-width,y-height,width*2,height,"ffe5b7",4)
 h.box(x-width,y-6,width*2,7,"aa6943",3)
 h.poly([Vector2(x-width-13,y-height+2),Vector2(x,y-height-23),Vector2(x+width+13,y-height+2)],c)
 h.line(x-width-12,y-height+2,x+width+12,y-height+2,"7d4a3f",4)
 h.box(x-10,y-24,20,24,"825038",6)
 h.dot(x+4,y-11,2,GOLD)
 if i==3:
  h.dot(x,y-42,17,"78554c")
  h.dot(x,y-42,14,MILK)
  h.line(x,y-42,x+7,y-48,INK,3)
  h.line(x,y-42,x,y-53,INK,2)
 else:
  for d in [-1,1]:
   h.box(x+d*30-10,y-height+10,20,21,"985c44",4)
   h.box(x+d*30-8,y-height+12,16,16,"75bfca" if level==0 else "ffcd57",2)
   h.line(x+d*30,y-height+12,x+d*30,y-height+30,MILK,2)
 if i==4:
  h.box(x-29,y-height-12,58,24,TEAL,4)
  h.text("Library",x,y-height,14,MILK)

static func draw(h,f):
 sky(h,f.season)
 h.box(0,0,1000,71,INK)
 var tab=0 if f.mode=="map" else (1 if f.mode=="homes" else 2)
 for i in 3:
  h.btn(15+i*162,12,151,48,f.TABS[i],GOLD if tab==i else "34626b",INK if tab==i else PAPER)
 h.text("%s  ·  Day %d"%[f.Climate.SEASONS[f.season],h.s.day],585,36,18,"d3f6df",165)
 h.text("Cash $%d"%h.s.cash,745,36,17,PAPER,140)
 h.box(822,13,162,46,"12343a",16)
 h.text("Shells %d"%h.data.shells,901,36,19,GOLD,141)
 if tab==0:map_view(h,f)
 elif tab==1:residents(h,f)
 else:festival(h,f)

static func map_view(h,f):
 var d=h.data
 h.line(8,243,650,243,"f4dcaa",34)
 for i in 3:h.line(116+i*213,190,116+i*213,359,"f4dcaa",25)
 h.box(185,78,300,31,"1d504bde",14)
 h.text("Pick a project to build with neighbors",335,94,16,PAPER,282)
 for i in 6:
  var r=plot(i)
  var p=r.get_center()
  if f.project==i:
   h.box(r.position.x,r.position.y,202,140,"ffe46ca0",19)
   h.box(r.position.x+5,r.position.y+5,192,130,"fffadc74",17)
  var level=int(d.projects[i])
  model(h,p.x,p.y+15,i,level)
  h.box(p.x-90,p.y+27,180,36,INK if i!=f.project else TEAL,14)
  h.text("%s  %s"%[f.PROJECTS[i][0],["Planned","★","★★"][level]],p.x,p.y+45,17,GOLD if level else MILK,166)
 var what=f.PROJECTS[f.project]
 var rank=int(d.projects[f.project])
 h.box(656,83,336,353,MILK,19)
 h.text(what[0],823,119,24,TEAL)
 h.text(what[1],823,164,17,INK,311)
 h.text(what[2],823,202,16,INK,303)
 h.text("Build in 15 min" if rank<2 else "Max level",824,244,16,"805543")
 var label="Complete" if rank==2 else "Level %d   ·   %d shells   +   $%d"%[rank+1,f.PROJECT_COST[rank],f.CASH_COST[rank]]
 h.btn(678,278,295,55,label,GOLD if rank<2 else "cedcc7",INK,17)
 h.btn(678,347,295,54,"Volunteered today" if d.worked==h.s.day else "Volunteer 40 min   ·   Shells +%d"%(3+d.projects[0]),"c5eddd",INK,17)
 h.text("Earn shells at festivals too",823,418,14,TEAL)
 if f.note!="":
  h.box(91,403,483,43,INK,18)
  h.text(f.note,332,424,17,GOLD,465)

static func newcomer(h,id,x,y,r):
 var hair=["7a4137","574651","8f502c","d7c3a9","45353d","9d5135","835139","474c63"][id]
 h.dot(x,y,r,COLORS[id])
 h.oval(x,y+.73*r,r*.59,r*.22,hair)
 h.dot(x,y-r*.10,r*.69,hair)
 if id%2==0:
  for sign_ in [-1,1]:h.dot(x+sign_*r*.59,y-r*.35,r*.24,hair)
 h.oval(x,y,r*.61,r*.55,"fbd2a2")
 for j in 4:h.oval(x+r*(j-1.5)*.3,y-r*.4,r*.23,r*.16,hair)
 for sign_ in [-1,1]:
  var xx=x+sign_*r*.25
  h.oval(xx,y+2,r*.086,r*.11,"372f3e")
  h.dot(xx-1,y,r*.04,MILK)
  h.oval(x+sign_*r*.4,y+r*.22,r*.10,r*.06,"ed9c78")
 h.oval(x,y+r*.27,r*.09,r*.052,"934338")

static func residents(h,f):
 var d=h.data
 var living=f.occupied(d,h.s.day)
 var ids=living+f.applicants(d,h.s.day)
 h.box(14,78,588,36,INK,14)
 h.text("Crescent Court    %d / %d homes    ·    %d people    ·    +1 customer per home"%[living.size(),f.capacity(d),f.population(d,h.s.day)],310,96,16,PAPER,553)
 for i in ids.size():
  var id=ids[i]
  var r=room(i)
  var p=r.get_center()
  h.box(r.position.x,r.position.y,140,136,GOLD if id==f.focus else MILK,15)
  newcomer(h,id,p.x,p.y-27,33)
  h.text(f.FAMILIES[id][0]+(" ★" if int(d.friends)&(1<<id) else ""),p.x,p.y+19,17,INK)
  h.text("Until day %d"%d.residents[str(id)].until if id in living else "Applying",p.x,p.y+45,15,TEAL)
 h.box(621,85,362,350,MILK,20)
 var family=f.FAMILIES[f.focus]
 var name=family[0]
 var together=f.focus in living
 h.text(name+"   ·   "+family[1],804,126,24,TEAL,332)
 h.text(family[2],804,168,17,INK,326)
 h.text("%d people   ·   Likes %s"%[family[3],f.PROJECTS[family[4]][0]],804,208,17,INK,331)
 if together:
  var a=d.residents[str(f.focus)]
  h.text("Bond %d / 3   ·   Until day %d"%( [a.bond,a.until] ),804,250,18,"8b503c")
  h.text("Each visit adds one day, up to nine days",804,285,16,TEAL,331)
 else:
  h.text("Stay %d days   ·   Leave when up"%(3+d.projects[family[4]]),804,250,18,"8b503c")
  h.text("One extra day per favorite project level",804,285,16,TEAL,331)
 h.btn(659,321,297,67,"Visit  ·  20 min" if together else "Help move  ·  10 min",GOLD)
 h.text(f.note if f.note else "Visit one family a day. Earn a gift after three visits.",804,409,15,TEAL,332)

static func festival(h,f):
 isometric(h,f)
 h.box(612,91,373,344,MILK,21)
 current(h,f)
 for i in 4:
  var x=32+i*142
  h.box(x,337,133,81,INK if i!=f.season else TEAL,16)
  h.text(f.Climate.FESTIVALS[i],x+66,359,17,PAPER,123)
  h.text("★ %d"%h.data.best[i] if h.data.best[i] else "No stamp",x+66,391,16,GOLD)

static func isometric(h,f):
 h.oval(310,292,240,34,"39797351")
 var c=f.season
 h.line(155,229,470,229,"7a453e",15)
 for x in [144,468]:
  h.box(x,115,16,183,"935346",4)
  h.box(x-11,279,40,25,"755b56",6)
 h.box(101,111,424,25,ROOF[c],8)
 h.box(142,155,330,75,"fff3cd",13)
 h.text(f.Climate.FESTIVALS[c],306,193,32,INK)
 for j in 5:
  var x=196+j*55
  var y=266+6*sin(h.time+j*.98)
  h.line(x,229,x,y,"945e34",2)
  h.oval(x,y,19,21,[PAPER,GOLD,PINK,"7dc9df"][c])
  h.text("★",x,y,18,TEAL)
 for x in [117,498]:
  h.oval(x,220,32,42,"db5643")
  h.oval(x,220,21,42,"ff9b3d")
  h.oval(x,220,9,40,GOLD)

static func current(h,f):
 var s=f.season
 var entry=f.Fair.RULES[s]
 h.text(entry[0],798,130,24,TEAL)
 if f.mode=="result":
  h.text("%d points"%f.fair.score,798,186,24,INK)
  h.text("Shells +%d"%f.gift if f.gift>0 else "Free practice  ·  Best saved",798,243,19,"a25a29")
 else:
  h.text(entry[1],798,182,18,INK,330)
  h.text(entry[2],798,220,17,INK,330)
  h.text("Double weekend prize!" if f.Climate.weekend(h.s.day) else "Double weekend shells",798,265,17,TEAL)
 var played=h.data.fairday==h.s.day
 h.btn(645,325,307,67,"Practice again" if played else "Festival  ·  30 min",GOLD)
 h.text("First round pays   ·   Best saved per season",798,409,16,"86503d",341)
const PINK="fca051"
