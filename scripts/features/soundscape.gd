extends RefCounted
# Independent of system speech. Silence the street as soon as dialogue opens.
var channels={}
var previous=Vector2.ZERO
var chirp=3.
var stride=0.
var step=0
var rng=RandomNumberGenerator.new()
func register(_v):rng.seed=39
func play(g,id,level,repeat=false,speed=1.):
 if not channels.has(id):
  var player=AudioStreamPlayer.new()
  player.stream=load("res://assets/bay_"+id+".wav").duplicate()
  if repeat:
   player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
   player.stream.loop_end=player.stream.get_length()*player.stream.mix_rate
  g.add_child(player)
  channels[id]=player
 var node=channels[id]
 if repeat and node.playing:return
 node.volume_db=level
 node.pitch_scale=speed
 node.play()
func hush(id):
 if channels.has(id) and channels[id].playing:channels[id].stop()
func tick(g,dt):
 var dist=g.pos.distance_to(previous)
 previous=g.pos
 var setting=int(g.s.get("soundscape",1))
 if g.testing or AudioServer.get_driver_name()=="Dummy":return
 if setting==0 or g.page!="" or not g.get_window().has_focus():
  for id in channels:hush(id)
  return
 var raining=g.sky.weather(g.s)=="Light rain"
 if g.room<0:
  play(g,"breeze",-25.,true)
  if raining:play(g,"rain",-22.,true)
  else:hush("rain")
  chirp-=dt
  if chirp<0 and not raining and not g.sim.night():
   play(g,"bird",-33.,false,rng.randf_range(.8,1.13))
   chirp=rng.randf_range(11.,24.)
 else:
  for id in ["bird","rain","breeze"]:hush(id)
 if setting==2:play(g,"theme",-24.,true)
 else:hush("theme")
 if dist<1. and not g.cycling() and dist>.0001:
  stride+=dist
  if stride>.95:
   step+=1
   stride=0.
   play(g,"step",-22. if g.room>=0 else -25.,false,(.91 if step%2 else 1.09)*rng.randf_range(.94,1.03))
