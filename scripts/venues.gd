extends RefCounted

# One registry per game. Only the game instance owns save data and live nodes.
signal occurred(game, venue, event, details)
const Builtins=preload("res://scripts/venue_actions.gd")
var keys=[]
var catalog={}
var actions={}
var apps={}
var objects={}
var greetings={}
var screens={}
var voices={}
var previous_hour=-1
var modules=[]
var tickers=[]
var overlays=[]
var inputs=[]
var badges={}
var people
var friend_plans
var friend_stories
var first_date
var bay_games
var midnight
var dawn
var sun
var daily
var picnic
var camp
var stars
var festival
var lights
var dive
var neighborhood
var pastimes
var seasons
var growing
var learning
var cafe
var cafe_guests
var cafe_shift
var cafe_paths
var market
var market_pantry
var donki
var arcade
var pool
var legend
var word_park
var visit
var estate
var journey
var coast
var social33
var first_day
var wardrobe
var passport
var breakwater

func _init(venue_keys):
 keys=venue_keys.duplicate()
 catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/venues.json"))
 for key in keys:
  actions[key]={}
  objects[key]={}
  greetings[key]={}

# Keep feature instances alive for as long as their callbacks are in use.
func install(feature):
 modules.append(feature)
 if feature.has_method("world_draw"):overlays.append(feature)
 if feature.has_method("tick"):tickers.append(feature)
 if feature.has_method("capture_input"):inputs.append(feature)
 feature.register(self)

func add_badge(app_id,count:Callable):
 return _add(badges,app_id,{"run":count})
func unread(game,app_id):
 if badges.has(app_id):return maxi(0,int(badges[app_id].run.call(game)))
 return 0

func key_at(index):
 return keys[index] if index>=0 and index<keys.size() else ""
func kind(index):return catalog[key_at(index)].kind
func model_name(index):return catalog[key_at(index)].model
func emit_event(game,event,details={},index=null):
 var place=key_at(game.room if index==null else index)
 occurred.emit(game,place,event,details)

func update_clock(game):
 var now=(game.s.day-1)*24+int(game.s.time/60)
 if now==previous_hour:return
 var was=previous_hour
 previous_hour=now
 emit_event(game,"clock_changed",{"from":was,"to":now,"day":game.s.day,"hour":now%24})

func add_voice(id,run:Callable):
 return _add(voices,id,{"run":run})
func try_speech(game,text):
 for entry in voices.values():
  if entry.run.is_valid() and entry.run.call(game,text)==true:return true
 return false

func _add(table,id,entry):
 if not id is String or id.is_empty() or "/" in id or ":" in id or table.has(id):return false
 if not entry.run.is_valid():return false
 table[id]=entry
 return true
func add_action(place,id,label,run:Callable,enabled:Callable=Callable(),primary=false):
 if not actions.has(place) or label.is_empty():return false
 return _add(actions[place],id,{"label":label,"run":run,"enabled":enabled,"primary":primary})
static func icon_path(icon):
 var stem="res://assets/"+icon
 return stem+".svg" if ResourceLoader.exists(stem+".svg") else stem+".png"
func add_app(id,label,icon,run:Callable,enabled:Callable=Callable()):
 if label.is_empty() or not ResourceLoader.exists(icon_path(icon)):return false
 return _add(apps,id,{"label":label,"icon":icon,"run":run,"enabled":enabled})
func add_greeting(place,id,provider:Callable):
 if not greetings.has(place):return false
 return _add(greetings[place],id,{"run":provider})
func add_object(place,id,en,zh,point:Vector3,run:Callable,enabled:Callable=Callable()):
 if not objects.has(place) or not point.is_finite() or en.is_empty() or zh.is_empty():return false
 return _add(objects[place],id,{"point":[en,zh,point,id],"run":run,"enabled":enabled})
func add_screen(id,paint:Callable,close:Callable,command:Callable):
 if not close.is_valid() or not command.is_valid():return false
 return _add(screens,id,{"run":paint,"close":close,"command":command})

func _available(item,game):
 var test=item.enabled
 return item.run.is_valid() and (test.is_null() or (test.is_valid() and test.call(game)))
func _invoke(table,id,game):
 if not table.has(id) or not _available(table[id],game):return false
 table[id].run.call(game)
 return true
func choices(game,index):
 var key=key_at(index)
 var list=Builtins.choices(game,index,key,catalog[key].actions)
 for id in actions[key]:
  var item=actions[key][id]
  if not _available(item,game):continue
  var entry=[item.label,"ext/"+key+"/"+id]
  if item.primary:list.push_front(entry)
  else:list.append(entry)
 return list
func launch(game,id):
 if game.page in ["","phone","map"]:return _invoke(apps,id,game)
 return false
func phone_apps(game):
 var list=Builtins.PHONE.duplicate(true)
 for id in apps:
  var item=apps[id]
  if _available(item,game):list.append([item.icon,item.label,"app/"+id])
 return list
func greeting(game,index):
 for item in greetings[key_at(index)].values():
  if not item.run.is_valid():continue
  var pair=item.run.call(game)
  if pair is Array and pair.size()==2 and pair[0] is String and pair[1] is String:return pair
 return []
func extra_objects(game):
 var points=[]
 for item in objects[key_at(game.room)].values():
  if _available(item,game):points.append(item.point)
 return points
func use_object(game,id):
 if game.page!="explore" or game.room<0:return false
 return _invoke(objects[key_at(game.room)],id,game)

# Extension commands are scoped to the current room/page. Stale buttons are inert.
func dispatch(game,command):
 var parts=command.split("/",true,2)
 match parts[0]:
  "ext":
   if parts.size()==3 and game.page=="site" and game.room>=0 and key_at(game.room)==parts[1]:
    _invoke(actions[parts[1]],parts[2],game)
  "app":
   if parts.size()==2 and game.page=="phone":launch(game,parts[1])
  "screen":
   if parts.size()==3 and game.page=="screen/"+parts[1] and screens.has(parts[1]):
    screens[parts[1]].command.call(game,parts[2])
  _:return false
 return true
func screen_for(page):
 if not page.begins_with("screen/"):return {}
 return screens.get(page.trim_prefix("screen/"),{})
