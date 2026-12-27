extends Node

# Trial observer only. The production Lights dispatcher owns the lift.
const Host = preload("res://scripts/features/bay34/outings.gd")
const Ski = Host.Ski
const Terminal = Host.Terminal
const ENTER = Host.ENTER
var lights
var ski:
	get: return lights.outings.ski
var automated = false
var injecting = false

func attach(g):
	lights = g.venues.lights
	g.add_child(self)

func destination():
	return lights.outings.destination(get_parent())

func offered(g):
	return lights.outings.offered(g)

func back(g):
	lights.back(g)

func _notification(what):
	if automated and not injecting and what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		get_parent().notification.call_deferred(NOTIFICATION_WM_WINDOW_FOCUS_IN)

func _exit_tree():
	lights = null
