extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
# Each project is a practical ordering task. Only the last step spends time.
# Advanced work is limited to a single paid request across all disciplines per day.
const PROJECTS=[
 [["Tomato Soup","Wash the tomatoes.","Chop them.","Simmer the soup."],["Garden Salad","Rinse the lettuce.","Tear the leaves.","Toss with dressing."],["Picnic Sandwich","Slice the bread.","Add the filling.","Wrap it up."]],
 [["Piano Practice","Open the lid.","Find middle C.","Play a scale."],["Town Choir","Warm up your voice.","Sing the verse.","Take a bow."],["Street Show","Set up the stage.","Perform the song.","Pack up the gear."]],
 [["Bay Watercolor","Sketch the coast.","Paint the sea.","Let it dry."],["Still Life","Arrange the fruit.","Draw the outline.","Add shadows."],["Gallery Poster","Plan the layout.","Paint the letters.","Hang the poster."]],
 [["Morning Jog","Warm up.","Run a lap.","Cool down."],["Seaside Ride","Put on your helmet.","Ride along the coast.","Park the bike."],["Lead a Hike","Check the route.","Lead the hike.","Count everyone on return."]],
 [["First Program","Open the editor.","Write the code.","Run the program."],["Fix a Bug","Reproduce the bug.","Fix the code.","Test the fix."],["Release a Game","Build the game.","Test the controls.","Release the game."]]]
const SOURCES=["Home, shared kitchen, market recipes","Piano and singing","Paint at an easel","Run, cycle or use the treadmill","Computer practice and coding shifts"]
const WORDS=[
 ["Wash tomatoes / Chop / Simmer","Rinse lettuce / Tear / Toss with dressing","Slice bread / Fill / Wrap"],
 ["Open lid / Find middle C / Play scales","Warm up / Sing verse / Bow","Set up / Perform / Pack up"],
 ["Sketch coast / Paint sea / Dry","Arrange fruit / Outline / Shade","Plan layout / Add title / Hang"],
 ["Warm up / Run a lap / Cool down","Helmet on / Ride the coast / Park","Check route / Lead / Count on return"],
 ["Open editor / Code / Run","Reproduce / Fix / Verify","Build / Test / Release"]]
const FEES=[0,0,12,18,25,36]
static func available(sim,id,job):
 if not sim.is_solo() or id not in range(5):return "Can't practice right now."
 if job:
  if Book.level(sim.s,Book.SKILLS[id])<2:return "Reach level 2 to take jobs."
  if Book.read(sim.s).get("gig",0)==sim.s.day:return "Job complete for today."
 if sim.s.time+(45 if job else 20)>=1440:return "No time left today. Try tomorrow."
 if sim.s.energy<(8 if job else 4):return "Have a snack or rest first."
 return ""

static func finish(sim,id,task):
 if task not in [0,1,2] or not available(sim,id,task==2).is_empty():return ""
 var skill=Book.SKILLS[id]
 var before=Book.points(sim.s,skill)
 var rank=Book.level(sim.s,skill)
 var job=task==2
 sim.advance(45 if job else 20,8 if job else 4)
 if job:
  var pay=FEES[rank]
  Book.state(sim).gig=sim.s.day
  sim.s.cash+=pay
  sim.s.pay+=pay
 var changes={"fun":12}
 if id==3:changes.hygiene=-9
 Book.benefit(sim,changes,skill,2)
 var title=PROJECTS[id][task][0]
 sim.event(("Job done" if job else "Practice")+ " · "+title)
 sim.save()
 var amount=Book.points(sim.s,skill)-before
 var text=Book.TITLES[id]+(" +%d"%amount if amount>0 else "Max level")
 if rank!=Book.level(sim.s,skill):text+="   Level %d"%Book.level(sim.s,skill)
 if job:text+="   Earned $%d"%FEES[rank]
 return text
