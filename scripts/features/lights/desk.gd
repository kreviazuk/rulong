extends "res://scripts/features/festival/stage.gd"

const FACES=preload("res://assets/coast/friend_portraits.png")
var sim
var s
var key=""
var message=""
var until=0.
var action=Callable()

func in_quay():return key=="quay"

func open(life,id,script):
 sim=life
 s=life.s
 key=id
 time=0.
 until=0.
 data=life.extension_state("lights").get_or_add(key,{})
 game=script.new()
 game.start(self)

func save():
 if not sim.is_solo():return
 sim.dirty=true
 sim.save()

func toast(value):
 message=str(value)
 until=time+3.

func face(id,x,y,size=80):
 var n=int(id) # IDs stored in JSON can be floats.
 var i=19 if n==0 else (n-1 if n<16 else n-2)
 var w=FACES.get_width()/5
 ui.draw_texture_rect_region(FACES,Rect2(x-size*.5,y-size*.5,size,size),Rect2(i%5*w,i/5*w,w,w))
