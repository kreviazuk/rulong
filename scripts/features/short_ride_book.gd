extends RefCounted

# Each choice is permanent. Only the two option indices and game days are
# needed to reconstruct the trip, the next-day conversation and Ben's ticket.
const KEY="short_ride"
const STATION=14
const FLOWERS=10
const BEN=15
const Lines=preload("res://scripts/features/short_ride_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

static func read(s):
 return s.extensions.get(KEY,{})

static func valid(r,day):
 if not r is Dictionary:return false
 if r.is_empty():return true
 if not Learning.integer(r.get("branch"),0,2):return false
 if not Learning.integer(r.get("solo"),0,2 if r.has("detail") else 1):return false
 if r.has("detail") and not Learning.integer(r.detail,0,1):return false
 if r.has("arrived") and (not r.has("detail") or not Learning.integer(r.arrived,1,day)):return false
 if r.has("reunited") and (not r.has("arrived") or not Learning.integer(r.reunited,r.arrived+1,day)):return false
 return true

static func target(s):
 var r=read(s)
 if r.has("reunited") or r.get("arrived",0)==s.day:return -1
 return FLOWERS if r.has("detail") and not r.has("arrived") else STATION

static func label(s):
 var r=read(s)
 if r.has("reunited"):return "View Ben's ticket"
 if r.get("arrived",0)==s.day:return "See Ben at the station tomorrow"
 if r.has("arrived"):return "Hear Ben's news at the station"
 if r.has("detail"):return "Find Ben at the florist"
 if r.has("branch"):return "Keep talking at the station"
 return "Find Ben at Seaside Station"

static func choose(g,branch,index,solo):
 var r=read(g.s)
 if r.has("detail") or int(r.get("branch",-1))!=branch:return false
 var options=Lines.turn(branch).options
 if index<0 or index>=options.size():return false
 r=g.sim.extension_state(KEY)
 r["branch" if branch<0 else "detail"]=index
 r.solo=int(r.get("solo",0))+int(solo)
 g.sim.dirty=true
 g.sim.save()
 return true

static func arrive(g):
 var r=read(g.s)
 if target(g.s)!=FLOWERS or g.nearest()!=FLOWERS:return
 r.arrived=g.s.day
 g.sim.event(["I helped Ben practice asking someone out.","I walked to the flower shop with Ben.","I gave Ben a ride to the flower shop."][int(r.branch)])
 # Add model answers to the regular review queue, without overwriting
 # the schedule of any expression already in the player's collection.
 var branch=int(r.branch)
 for pair in [[-1,branch],[branch,int(r.detail)]]:
  var option=Lines.turn(pair[0]).options[pair[1]]
  var id="short-ride-%d-%d"%[pair[0]+1,pair[1]]
  if Learning.lock_in(g.sim,id,option.en,option.zh) and Learning.has(g.s,id):
   Learning.review(g.sim,id,true)
 if g.venues.estate.has_method("sync"):g.venues.estate.sync(g)
 g.sim.save()

static func reunite(g):
 var r=read(g.s)
 if g.nearest()!=STATION or not r.has("arrived") or r.arrived>=g.s.day or r.has("reunited"):return false
 r.reunited=g.s.day
 g.sim.reward(BEN,3)
 g.sim.event("Ben gave me a ticket to remember our little trip.")
 g.sim.save()
 return true
