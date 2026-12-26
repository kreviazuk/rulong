extends RefCounted

const SEA="185769"
const MILK="fff9e9"
const CORAL="df6849"
const GOLD="ffcd68"
const MINT="bce6cc"
const INK="193d49"

static func stamp(h,x,y,n):
 h.dot(x,y,34,MILK)
 h.dot(x,y,30,CORAL)
 h.dot(x,y,27,MILK)
 h.dot(x,y,22,CORAL)
 h.text("%02d"%(n+1),x,y,19,MILK)
 for i in 3:
  for j in 9:
   h.line(x-58+4*j,y+i*6-6+2*sin(j*.85),x-54+4*j,y+i*6-6+2*sin((j+1)*.85),CORAL,1.4)

static func vignette(h,x,y,w,t,site):
 # Letterhead: lighthouse, sailing boat and seaside roofs.
 h.box(x,y,w,151,"8bd4cf",10)
 h.dot(x+w*.68,y+42,26,"ffdb87")
 for i in 4:
  var cx=x+33+i*(w-99)/4.+9*sin(t*.4+i)
  var cy=y+24+i%2*24
  for j in 4:h.dot(cx+j*8,cy-4*sin(j),6+j%2*3,"fff9e9da")
 for i in 10:
  var left=x+(w-10)*i/10.
  var height=42+sin(i*.8+site)*14
  h.box(left+6,y+129-height,w/10.,height,"4c9b91",14)
 h.box(x,y+107,w,47,"339da8",6)
 for i in 20:
  var cx=x+17+fposmod(i*79+t*8,w-41)
  h.oval(cx,y+115+(i*19)%35,6+i%6,1.35,"8edbcd")
 var ax=x+w*.75
 var ay=y+110
 h.oval(ax,ay+3,44,7,"5c7161")
 h.box(ax-12,ay-65,24,64,MILK,4)
 for k in 2:h.box(ax-12,ay-16-26*k,24,12,CORAL)
 h.box(ax-15,ay-73,30,17,INK,2)
 h.box(ax-8,ay-71,16,10,"ffe485",2)
 h.poly([Vector2(ax-20,ay-74),Vector2(ax,ay-89),Vector2(ax+20,ay-74)],CORAL)
 var bx=x+w*.51+sin(t*.6)*7
 var by=y+123+sin(t*2)*2
 h.line(bx,by,bx,by-50,INK,3.)
 h.poly([Vector2(bx-3,by-48),Vector2(bx-3,by-4),Vector2(bx-26,by-4)],MILK)
 h.poly([Vector2(bx+3,by-40),Vector2(bx+3,by-4),Vector2(bx+24,by-4)],GOLD)
 h.poly([Vector2(bx-29,by),Vector2(bx+29,by),Vector2(bx+19,by+9),Vector2(bx-16,by+9)],"80483e")
 for i in 3:
  var left=x+12+34*i
  var top=y+94-8*(i%2)
  h.box(left,top,34,30,[MILK,"ffd589","faac7b"][i])
  h.poly([Vector2(left-4,top+1),Vector2(left+17,top-16),Vector2(left+38,top+1)],CORAL if i!=1 else SEA)
  for j in 2:h.box(left+6+j*14,top+7,8,11,SEA,1)
 h.box(x+7,y+123,123,8,"427a66",4)

static func cover(h,tex,rect):
 if not tex or tex.get_width()<=1:return
 var size=tex.get_size()
 var visible=rect.size/maxf(rect.size.x/size.x,rect.size.y/size.y)
 h.ui.draw_texture_rect_region(tex,rect,Rect2((size-visible)*.5,visible))

static func lines(h,txt,x,y,maxchars=14,size=20,color="193d49"):
 var cut=mini(txt.length(),maxchars)
 if cut<txt.length():
  for i in range(cut-1,maxi(txt.length()-maxchars-2,3),-1):
   if txt[i] in "，。！？、」：":
    cut=i+1
    break
  while cut>2 and txt[cut] in "，。！？、」：":cut-=1
 if cut==txt.length():
  h.text(txt,x,y,size,color,maxchars*size)
  return
 h.text(txt.left(cut),x,y-15,size,color,maxchars*size)
 h.text(txt.substr(cut),x,y+15,size,color,maxchars*size)
