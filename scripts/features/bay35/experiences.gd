extends RefCounted

var indoor=preload("indoor.gd").new()
var outdoor=preload("outdoor.gd").new()

func attach(g):
 indoor.attach(g)

func busy()->bool:
 return indoor.busy() or outdoor.busy()

func back(g)->bool:
 return indoor.back(g) or outdoor.back(g)

func capture_input(g,e)->bool:
 return indoor.capture_input(g,e) or outdoor.capture_input(g,e)

func draw(g)->bool:
 return indoor.draw(g) or outdoor.draw(g)

func tick(g,dt)->bool:
 return indoor.tick(g,dt) or outdoor.tick(g,dt)

func suspend(what):
 indoor.suspend(what)
 outdoor.suspend(what)

func resume(what):
 indoor.resume(what)
 outdoor.resume(what)

func release(g):
 indoor.release(g)
 outdoor.release(g)
