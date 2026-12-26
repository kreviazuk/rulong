extends RefCounted

# The same miniature residents sit behind the scenery and chase the gull on the pier.
const PEOPLE=preload("res://scripts/life.gd").PEOPLE
const SHIRTS=["ffc43c","e66351","27a796","3789ce","b96790","91b94c","eb8151","9573cf"]
const HAIR=["513544","803d32","433441","332c41","bb693e","604345","974450"]
const SKIN=["ffdbab","ffc396","e6a374","ffcd9e","c78a67"]

static func doll(h,x,y,id,s=1.,run=0.,arms=0.):
 var shirt=SHIRTS[id%SHIRTS.size()]
 var hair=HAIR[id%HAIR.size()]
 var skin=SKIN[id%SKIN.size()]
 h.oval(x,y,17*s,3*s,"23374347")
 for d in [-1,1]:
  var foot=x+d*s*(5+run*5)
  h.line(x+d*s*4,y-15*s,foot,y-5*s,"3c4562",6*s)
  h.oval(foot,y-3*s,5*s,3*s,"352c39")
  h.line(x+d*s*7,y-25*s,x+d*14*s,y-(16+20*arms)*s,shirt,6*s)
  h.dot(x+d*14*s,y-(16+20*arms)*s,3.5*s,skin)
 h.box(x-10*s,y-31*s,20*s,21*s,shirt,6*s)
 h.line(x-7*s,y-16*s,x+7*s,y-16*s,"fff1be",2*s)
 h.dot(x,y-41*s,16*s,hair)
 if id%3==1:
  h.dot(x-13*s,y-50*s,7*s,hair)
  h.dot(x+13*s,y-50*s,7*s,hair)
 h.oval(x,y-37*s,14.4*s,12.4*s,skin)
 for d in [-1,1]:
  h.dot(x+d*15*s,y-36*s,2.4*s,skin)
  h.oval(x+d*9*s,y-33*s,2.5*s,1.4*s,"ed937b")
  h.oval(x+d*6*s,y-37*s,2*s,2.9*s,"30253b")
  h.dot(x+d*6*s-.5*s,y-38*s,.9*s,"ffffff")
 h.oval(x,y-31*s,2*s,1.4*s,"8e4943")
 for i in 4:
  h.oval(x+(i*6-9)*s,y-(47+sin(i+id)*2)*s,5*s,4.6*s,hair)
 h.oval(x-5*s,y-53*s,4*s,1.2*s,"ffdcac5a")

static func bay(h,offset=0.):
 h.box(0,0,1000,450,"ffe4b7")
 for i in 16:
  h.box(0,i*13,1000,14,Color("72c9e5").lerp(Color("fff2c9"),i/15.))
 var sun=765-offset*.05
 h.dot(sun,102,53,"fff5c73d")
 h.dot(sun,102,38,"fff7ce")
 for i in 5:
  var x=fposmod(i*265+68-offset*.16+3*h.time,1320)-120
  var y=64+sin(i*9)*21
  h.oval(x,y,65,6,"fffdf1")
  h.oval(x+13,y-8,24,13,"fffdf1")
  h.oval(x-15,y-14,24,20,"fffdf1")
 for i in 14:
  var x=i*99-95-offset*.12
  h.oval(x,208,111,50+sin(i*5.1)*26,"7fb7bc")
  h.oval(x-10,211,91,27+cos(i*6.8)*12,"5e9d9d")
  h.box(x,168+sin(i)*14,25,56,"ffdda5")
  h.box(x+30,182+sin(i)*7,34,45,"f7a27c")
  h.box(x+5,175+sin(i)*14,13,9,"688fa1")
 h.box(0,202,1000,248,"3ab4c1")
 h.box(0,202,1000,6,"c0ecdf")
 for i in 70:
  var x=fposmod(311*i+sin(h.time*1.6+i)*8-offset*.35,1000)
  var y=210+(i*61)%230
  h.oval(x,y,7+i%17,1.7,"a5f5e8")
 for i in 10:
  h.oval(sun+sin(i*17+h.time)*20,210+i*6,9+7*sin(i*3.6),2,"ffeab3")
 var boat=fposmod(371+h.time*12-offset*.32,1160)-80
 var bob=214+sin(h.time*2.5)*2
 h.poly([Vector2(boat-34,bob),Vector2(boat+31,bob),Vector2(boat+21,bob+11),Vector2(boat-22,bob+11)],"c16149")
 h.line(boat,bob,boat,bob-59,"925437")
 h.poly([Vector2(boat+3,bob-57),Vector2(boat+3,bob-6),Vector2(boat+30,bob-6)],"fff4d8")
 h.poly([Vector2(boat-5,bob-45),Vector2(boat-5,bob-6),Vector2(boat-26,bob-6)],"ffcb56")
 h.oval(boat,bob+12,37,2,"d9f4e8")

static func tower(h,x,y):
 h.oval(x,y,98,10,"578882")
 h.oval(x-43,y-9,39,12,"5b736e")
 h.oval(x+43,y-7,29,11,"699967")
 h.poly([Vector2(x-32,y-3),Vector2(x-17,y-113),Vector2(x+17,y-113),Vector2(x+32,y-3)],"fff6da")
 for i in 2:
  var w=29-6*i
  var a=y-23-43*i
  h.poly([Vector2(x-w,a),Vector2(x-w+3,a-21),Vector2(x+w-3,a-21),Vector2(x+w,a)],"dc554d")
 h.box(x-23,y-112,46,9,"364464",3)
 h.box(x-16,y-133,32,21,"ffba4a")
 h.box(x-10,y-132,18,16,"fffad6")
 h.poly([Vector2(x-23,y-134),Vector2(x,y-148),Vector2(x+23,y-134)],"cb4645")
 h.line(x,y-145,x,y-161,"425873",3)
 h.box(x-8,y-21,16,19,"3f5562",6)
 h.dot(x,y-54,7,"3f5562")
 h.dot(x,y-54,4,"8ad7dd")

static func cafe(h,x,y,w,title,accent):
 h.box(x,y-160,w,161,"ffd9a1",7)
 h.box(x-5,y-165,w+10,12,"8d4a43",4)
 h.box(x+8,y-148,w-16,42,"fff4d8",8)
 h.text(title,x+w*.5,y-127,21,"6f3933",w-18)
 for d in [16,w-72]:
  h.box(x+d,y-90,56,77,"814841",4)
  h.box(x+d+4,y-86,48,67,"527b82",2)
  h.line(x+d+27,y-86,x+d+27,y-20,"ffebbf",4)
  h.line(x+d,y-51,x+d+54,y-51,"ffebbf",4)
 h.box(x+w*.5-29,y-92,58,92,"844737",4)
 h.box(x+w*.5-24,y-84,48,58,"507583")
 h.dot(x+w*.5+18,y-35,3,"f9ce68")
 var step=(w+14)/10.
 for i in 10:
  h.box(x-7+i*step,y-106,step+.5,25,accent if i%2 else "fff1d9",6)
  h.box(x-7+i*step,y-106,step+.5,10,"ffffff32")
 h.box(x-6,y-6,w+12,7,"914f36",3)

static func tree(h,x,y):
 h.line(x,y,x,y-67,"83523d",13)
 h.dot(x,y-102,38,"489765")
 for i in 3:
  h.dot(x-32+i*32,y-74,29,"43875a")
  h.dot(x-35+i*32,y-85,26,"7eb94e")
 h.dot(x-4,y-108,37,"86c350")
 h.oval(x-17,y-128,17,6,"c1de65")
 for i in 7:
  h.dot(x+sin(i*7)*39,y-95+cos(i*11)*20,4,"f3674b")

static func deck(h,start,stop,y):
 h.box(start,y,stop-start,450-y,"c88155")
 for i in 8:
  h.box(start,y+i*28,stop-start,24,"efb877")
  h.box(start,y+i*28,stop-start,3,"ffd896")
  for j in 7:
   var x=start+j*177+(i%2)*83
   if x+12>=stop:break
   h.box(x,y+i*28,3,24,"ca8859")
   h.dot(x+10,y+i*28+12,2,"aa6946")
