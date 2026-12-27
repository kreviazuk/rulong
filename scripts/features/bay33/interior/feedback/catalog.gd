extends RefCounted

const Art=preload("res://scripts/features/lights/build_art.gd")

# Match Build a Home's little plan drawings. Its later furniture IDs have
# printed labels instead of pictures, so give those readable silhouettes too.
static func icon(h,id,x,y,scale_value):
 h.ui.draw_set_transform(Vector2(x,y),0.,Vector2.ONE*scale_value)
 if id<=16 or id==26:
  Art.thing(h,id,0,0)
 else:
  h.oval(1,16,24,6,"402f303d")
  match id:
   25:
    h.box(-21,-7,42,24,Art.WOOD,5)
    h.box(-21,-8,42,23,Art.CLAY,4)
    h.box(-20,-8,40,5,Art.COCOA,3)
    h.dot(-11,-9,9,Art.GOLD)
    h.box(-2,-17,12,12,Art.AZURE,3)
    h.dot(12,-8,7,Art.TEAL)
    h.box(-23,-6,46,6,"ff9a5e",2)
    h.box(-6,4,12,5,Art.COCOA,2)
   27:
    h.box(-18,-20,36,40,Art.COCOA,3)
    h.box(-20,-21,40,5,Art.WOOD,2)
    for sign_ in [-1,1]:
     h.box(sign_*8-7,-16,14,31,"ce8656",2)
     h.box(sign_*8-5,-13,10,24,"efa86d",2)
     h.dot(sign_*4,0,2,Art.GOLD)
    h.box(-17,17,6,5,Art.COCOA,1)
    h.box(11,17,6,5,Art.COCOA,1)
   28:
    for dx in [-19,15]:h.box(dx,2,5,17,Art.COCOA,1)
    h.box(3,0,17,16,Art.WOOD,3)
    for j in 2:
     h.box(4,2+7*j,15,6,"edac71",2)
     h.dot(11,5+7*j,1.5,Art.COCOA)
    h.box(-23,-6,46,9,Art.WOOD,2)
    h.box(-23,-8,46,7,"f7b56d",2)
    h.box(-17,-18,4,13,Art.TEAL,1)
    h.box(-20,-21,14,9,Art.GOLD,4)
    h.box(-4,-8,17,6,Art.PAPER,2)
   29:
    h.box(-26,-21,52,40,Art.WOOD,5)
    h.box(-24,-17,48,30,"ffedd5",5)
    for dx in [-21,1]:h.box(dx,-18,20,10,"fffefa",3)
    h.box(-25,-6,50,23,Art.TEAL,4)
    h.box(-25,-8,50,20,"88c6b7",4)
    h.line(-24,-4,24,-4,"c5efe4",3)
    h.box(-24,0,11,16,Art.CLAY,2)
    h.line(-20,1,-20,15,"ffa974",2)
   30:
    h.oval(0,16,20,5,Art.WOOD)
    for dx in [-9,9]:h.box(dx-3,-13+dx*.5,6,28-dx*.5,"d39b64",2)
    h.oval(-9,-17,12,5,Art.TEAL)
    h.oval(9,-6,12,5,"8fbf76")
    h.line(-15,-15,-15,-6,Art.WOOD,1)
    h.dot(-15,-5,3.5,Art.CLAY)
    h.box(-13,4,20,14,"f3b363",5)
    h.dot(-3,12,5,Art.COCOA)
   31:
    h.box(-21,-18,42,38,"456070",5)
    h.box(-21,-20,42,35,"7496a5",5)
    for j in 3:h.dot(j*10-10,-15,2.5,Art.PAPER)
    h.box(-17,-10,34,22,Art.INK,3)
    h.box(-12,-6,24,4,"c5e7de",2)
    for j in 3:h.dot(j*8-8,5,3.5,Art.GOLD)
   32:
    for dx in [-16,12]:h.box(dx,-2,5,17,Art.COCOA,2)
    h.oval(0,1,25,10,Art.WOOD)
    h.oval(0,-2,25,10,"ecad71")
    h.oval(-7,-3,9,4,Art.PAPER)
    h.oval(-1,-8,4,4,Art.PAPER)
    h.oval(-1,-8,2,2,Art.WOOD)
    h.box(-13,-13,12,10,Art.PAPER,3)
    h.oval(-7,-12,5,2,Art.COCOA)
    h.box(6,-6,11,6,Art.TEAL,1)
 h.ui.draw_set_transform(Vector2.ZERO)
