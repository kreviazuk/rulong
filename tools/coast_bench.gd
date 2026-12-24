extends SceneTree

# Render a short repeatable camera orbit with live traffic. Measure wall time,
# including presentation. Do not use --fixed-fps or read back the framebuffer.
func _init():run.call_deferred()
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts or "--coast" not in opts or DisplayServer.get_name()=="headless":
  quit(2)
  return
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.s.pace=false
 var f=g.venues.coast
 f.open(g)
 for level in [1,0,2]:
  if f.quality!=level:
   f.quality=level
   f.rebuild(g)
  f.jump(g,0)
  for i in 2:
   f.preview=i*2
   f.sync_light(g)
   for w in 12:await process_frame
   var start=Time.get_ticks_usec()
   var samples=[]
   var t=start
   while t-start<2600000 or samples.size()<8:
    f.stage.orbit=-.245+.32*sin((t-start)*.0000024)
    await process_frame
    var now=Time.get_ticks_usec()
    samples.append((now-t)/1000.)
    t=now
   samples.sort()
   var rate=1000000.*samples.size()/(t-start)
   print("COAST level=",level," sky=",f.preview," size=",f.stage.viewport.size," frames=",samples.size()," avg=%.2f fps  p95=%.1f ms"%[rate,samples[floori(samples.size()*.95)]])
 f.close(g)
 g.queue_free()
 for i in 4:await process_frame
 quit()
