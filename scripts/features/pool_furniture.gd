extends RefCounted

# Room coordinates for walking and picking. Mesh coordinates are local to the table.
const CENTER=Vector3(3.93,1.15,3.48)
const FOOTPRINT=Rect2(2.11,2.47,3.64,2.02)
const PICK=AABB(Vector3(2.11,.08,2.47),Vector3(3.64,1.25,2.02))
const IVORY="fff3cc"
const GOLD="ffbd57"
const WOOD="a14938"
const DARK="532d3a"
const INK="192238"
const GREEN="147957"
const COLORS=["fff9ec","ffca29","3585e8","ec4346","9454c7","ff8730","20be83","a63153",INK]
const RACK=preload("res://scripts/features/pool_table.gd").ORDER

static func ball(p,x,z,n):
 var color=COLORS[n-8 if n>8 else n]
 p.oval(x,1.153,z,.06,.004,.06,"156b54")
 p.oval(x,1.207,z,.058,.058,.058,color)
 if n>8:
  for k in [-1,1]:p.oval(x,1.207+k*.037,z,.048,.024,.048,IVORY)
 p.oval(x-.015,1.252,z+.025,.014,.009,.014,"ffffff")

static func pocket(p,x,k):
 var z=k*.84
 p.tube(x,1.213,z,.144,.049,GOLD)
 p.tube(x,1.232,z,.124,.031,DARK)
 p.tube(x,1.247,z,.103,.013,INK)
 # Crossed strands hang from the lip, over the apron.
 p.oval(x,.925,k*.936,.119,.214,.103,DARK)
 for i in [-1,0,1]:
  for direction in [-1,1]:
   p.b(x+i*.055,.955,k*1.036,.013,.279,.013,IVORY,22*direction)
 p.tube(x,.81,.965*k,.08,.036,GOLD)

static func build(p):
 # Turned legs and a brass-trimmed cherry apron.
 for k in [-1,1]:
  for s in [-1,1]:
   var x=k*1.39
   var z=s*.67
   p.tube(x,.142,z,.16,.135,DARK)
   p.tapered(x,.383,z,.139,.41,WOOD)
   p.oval(x,.603,z,.165,.151,.165,DARK)
   for y in [.224,.528,.712]:p.tube(x,y,z,.149,.054,GOLD)
 p.b(0,.895,0,3.48,.39,1.84,DARK)
 p.b(0,.904,0,3.52,.266,1.89,WOOD)
 p.b(0,1.03,0,3.62,.058,2.,GOLD)
 p.b(0,1.085,0,3.64,.074,2.02,DARK)
 p.b(0,1.13,0,3.4,.04,1.8,"23ac77")
 for k in [-1,1]:
  p.b(1.735*k,1.163,0,.17,.126,2.02,WOOD)
  p.b(1.614*k,1.177,0,.086,.079,1.38,GREEN)
  p.b(0,1.163,.93*k,3.3,.126,.16,WOOD)
  for i in [-1,0,1]:
   p.b(1.739*k,1.228,i*.392,.053,.007,.053,IVORY,0,45)
   pocket(p,i*1.622,k)
  for s in [-1,1]:
   p.b(1.745*s,1.179,.936*k,.154,.105,.15,GOLD)
   p.b(.813*s,1.177,.807*k,1.355,.079,.09,GREEN)
   for i in [1,2,3]:p.b(i*.405*s,1.228,.93*k,.053,.007,.053,IVORY,0,45)
   p.b(.81*s,.903,k*.946,.116,.116,.017,GOLD,45)
   p.b(.81*s,.903,k*.958,.066,.066,.017,DARK,45)
 # Set the eight in the middle, with a solid and stripe at the back corners.
 ball(p,-.8,0,0)
 var index=0
 for row in 5:
  for j in row+1:
   ball(p,.5+.106*row,(j-.5*row)*.122,RACK[index])
   index+=1
 # A two-tone cue and chalk on the rails.
 p.tube(-1.06,1.265,-.924,.036,.76,INK,90)
 for x in [-1.42,-.82,-.76]:p.tube(x,1.265,-.924,.037,.029,GOLD,90)
 p.tube(.354,1.265,-.924,.024,2.07,IVORY,90)
 p.tube(1.414,1.265,-.924,.024,.05,"3099bb",90)
 p.b(-1.352,1.274,.939,.103,.096,.103,"327acc")
 p.tube(-1.352,1.323,.939,.029,.006,"1a4667")
