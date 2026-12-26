extends RefCounted

const SEA="225762"
const INK="243f42"
const PAPER="fff9ea"
const MINT="bce8d6"
const GOLD="ffcf70"
const PEACH="ffc1a7"
const BLUE="c4e3ee"
const TEAL="24786e"
const RUST="a54c33"
const SKY="91d6d9"

static func card(h,x,y,w,height,c=PAPER):
 h.box(x,y+4,w,height,"63452732",19)
 h.box(x,y,w,height,c,19)

static func mug(h,x,y,t):
 h.dot(x+10,y+4,7,PAPER)
 h.dot(x+10,y+4,4,"a4654e")
 h.box(x-10,y-3,21,16,PAPER,6)
 h.oval(x+.5,y-3,10.5,4,PAPER)
 h.oval(x+.5,y-3,8,2.8,"884b30")
 for i in 3:
  var f=fposmod(t*12.+i*6.,18.)
  h.dot(x+2.*sin(f*.25),y-8.-f,1.6+f/12.,"fffffdaa")

static func letter(h,x,y):
 h.box(x-24,y-16,48,32,"e7a856",4)
 h.poly([Vector2(x-22,y+14),Vector2(x,y-4),Vector2(x+22,y+14)],"ffe6a7")
 h.poly([Vector2(x-23,y-15),Vector2(x,y+3),Vector2(x+23,y-15)],PAPER)
 h.dot(x,y+1,5,"c35e3e")
 h.dot(x,y+1,2.6,"ff9e73")

static func potted(h,x,y,c="3d9080"):
 for i in 3:
  var a=x+(i-1)*16
  var b=y-24-(1-i%2)*-7
  h.line(x,y,a,b,c,4.)
  h.oval(a,b,8,12,c)
  h.oval(a-2,b-5,5,5,"8fbc78")
 h.poly([Vector2(x-16,y),Vector2(x+16,y),Vector2(x+12,y+20),Vector2(x-12,y+20)],"c65f43")
 h.box(x-19,y,38,6,"f38c5b",3)
 h.line(x-8,y+14,x+8,y+14,"ffd78a",3)

static func gift(h,x,y,i):
 match i:
  0:
   for k in 3:
    var dx=x-21+k%2*5
    h.box(dx,y+9-k*12,38,11,[SEA,"df7e50","eabe61"][k],3)
    h.box(dx+7,y+11-k*12,31,6,PAPER,2)
  1:potted(h,x,y+4)
  2:
   h.box(x-25,y-5,50,19,"c74433",6)
   h.box(x-13,y-17,27,17,"ed7042",5)
   h.box(x-8,y-15,17,9,"d6f4f1",3)
   for k in [-1,1]:
    h.dot(x+14*k,y+12,8,INK)
    h.dot(x+14*k,y+12,4,"b6d1d0")
  3:
   for n in 2:
    var cx=x-8+n*14
    var cy=y-7+n*12
    h.dot(cx,cy,17,"c78048")
    h.dot(cx,cy-2,16,"ffd081")
    for j in 5:h.dot(cx+9*cos(j*2.),cy-2+9*sin(j*2.),2.4,"91492c")
  4:
   h.line(x,y-26,x,y-12,SEA,2)
   h.oval(x,y-12,11,9,"e78b45")
   h.box(x-17,y-12,34,5,GOLD,2)
   for j in 3:
    var cy=y+8+j%2*9
    var cx=x-12+j*12
    h.line(cx,y-8,cx,cy,SEA,2)
    h.oval(cx,cy,5,7,"4c9b97")

static func person(h,id,x,y,coat,t):
 var lift=sin(t*2.5+id)*1.8
 h.oval(x,y+30,43,8,"9a62419c")
 for k in [-1,1]:
  h.box(x+k*12-7,y+8,14,20,"314559",5)
  h.box(x+k*12-10,y+22,20,9,"794332",4)
  h.box(x+k*25-6,y-12+lift,12,28,coat,6)
  h.dot(x+k*25,y+14+lift,6,"f7bc84")
 h.box(x-21,y-23+lift,42,39,coat,12)
 h.box(x-13,y-14+lift,26,8,PAPER,4)
 h.dot(x,y+5+lift,2.4,GOLD)
 h.face(id,x,y-49+lift,107)

# A seaside porch at three times of day, with the same portrait sheets used
# by the resident picker. Keep the buttons outside the scene's bounds.
static func porch(h,id,shared=false,mail=false):
 var t=h.time
 var night=h.s.time>=1080
 var sky="455783" if night else SKY
 h.box(28,84,393,187,sky,14)
 h.dot(321,116,21,"ffd88a" if not night else "ffebbd")
 if night:
  h.dot(330,111,18,sky)
  for i in 12:h.dot(145+i*21,98+(i*191)%45,1.5+.35*sin(t*3+i),PAPER)
 else:
  for i in 3:
   var x=167+i*78+6*sin(i+t*.3)
   var y=120-i%2*17
   for j in 4:h.dot(x+9*j,y-6*sin(j),7+j%2*3,"fffaf3cf")
 for i in 6:
  var m=110+47*i
  var top=158-10*sin(i*2.37)
  h.oval(m,top+32,43,36,"2d686b" if night else "61af93")
 h.box(32,166,385,66,"2c6179" if night else "42a8b8")
 for i in 18:
  var mx=130+fposmod(i*78+t*6,261.)
  h.oval(mx,173+(i*73)%36,5+i%5,1.4,"cdf4d582")
 h.box(29,216,392,55,"d4a16c",9)
 for i in 4:h.line(31,225+i*12,416,225+i*12,"b88254",1.7)
 for i in 8:h.box(116+i*39,187,8,32,PAPER,2)
 h.box(97,183,321,8,PAPER,3)
 h.box(34,88,106,136,"ffdc9c",5)
 h.box(45,97,76,127,"a15c3a",5)
 h.box(48,100,70,124,"357e79",5)
 for i in 4:h.box(55+28*(i%2),107+27*(i/2),26,25,"ffe393" if night else "a4dde0",1)
 h.box(55,164,54,47,"286861",4)
 h.dot(103,169,5,GOLD)
 h.box(28,85,125,16,"bb5741",7)
 for i in 7:
  h.box(31+17*i,86,17,18,"f78c63" if i%2==0 else PAPER,5)
 h.oval(83,227,48,6,"ad6952")
 potted(h,53,231)
 potted(h,391,224)
 person(h,id,248 if not shared else 178,210,["dc7149","236255","d75648","2287a2","9269af"][id%5],t)
 if shared:
  person(h,0,316,210,"d69429",t+.5)
  h.oval(247,233,47,11,"9d5c3f")
  h.box(241,200,12,34,"743c32",3)
  h.oval(247,203,53,13,"894e3c")
  h.oval(247,199,53,13,"b86948")
  mug(h,223,189,t)
  mug(h,266,189,t+1.)
 elif mail:
  h.dot(328,191,32,PAPER)
  letter(h,328,191+sin(2*t)*2.)
 else:
  for i in 3:
   var a=i*.62-.36
   h.line(119+19*cos(a),151+19*sin(a),119+31*cos(a),151+31*sin(a),GOLD,4.)
 h.box(28,259,393,11,"ae754e",5)
 h.line(38,260,412,260,"fedda3",2.)

static func keepsake(h,x,y,t):
 if t==0:
  h.box(x-12,y-20,24,44,"367564",3)
  h.line(x,y-21,x,y-27,"b65a42",3)
  h.dot(x,y-26,4,"b65a42")
  h.line(x,y+16,x,y-6,"fff2ca",2)
  for i in 6:h.dot(x+7*cos(i*PI/3.),y-5+7*sin(i*PI/3.),3.7,"ffb8a2")
  h.dot(x,y-5,5,GOLD)
 elif t==3:
  h.oval(x,y+7,27,18,"bfd6dd")
  h.oval(x,y+4,27,18,PAPER)
  h.oval(x,y+2,23,16,"ac542e")
  h.oval(x,y-3,23,17,"ffbc69")
  h.oval(x,y-4,19,13,"ce7436")
  for j in [-1,1]:
   for i in [-1,0,1]:h.line(x+j*(-10+i*7),y-13,x+j*(10+i*7),y+5,"ffce88",3)
 else:gift(h,x,y,t)
