extends RefCounted

# Each prompt has an English line and a short English hint, then the guest's reply.
# Advice also has a follow-up the next time you see them on a later day.
const GUESTS=[
 {
  "name":"Lars","label":"Silver-haired guest","prop":"prop_camera",
  "role":"a retired sailor who takes pictures of the harbor with a film camera",
  "scene":["A man is studying an old photo of the harbor.","A guest with an old harbor photo"],
  "open":[
   ["Did you take that photo?","Ask who took it.",
    "My dad did. I'm Lars. I have one shot left. What should I photograph?","Lars has one shot left on his father's camera. Any ideas?"],
   ["Hi! Is that a film camera?","Ask about the camera.",
    "It is! I'm Lars. One shot left. Should I take a picture of a boat or the sky?","Lars has one shot left. Boats or sky?"]],
  "again":["Hey, good to see you! I still have one shot left. Any ideas?","One shot left. Any ideas?"],
  "pick":[
   ["Wait for a fishing boat.","Wait for a fishing boat.",
    "I'll catch it on the way home, with all the gulls behind it.","A boat coming home with gulls behind it.",
    "I got that boat shot! A gull landed on the captain's hat.","Success! A gull landed on the captain's hat."],
   ["How about the sky at sunset?","Suggest a sunset.",
    "Good idea. I'll get the pink clouds in the water, too.","Include the pink clouds reflected in the water.",
    "You were right about sunset. The whole harbor turned pink!","The whole harbor turned pink!"]],
  "talk":[
   ["Who's in the old photo?","Ask who's in the old photo.",
    "That's me in the big boots. I was six on my first trip out to sea.","Lars at six, in big boots on his first voyage."],
   ["Why do you still use film?","Ask why he likes film.",
    "I love the wait. Opening the envelope feels like a birthday.","Waiting makes opening the envelope feel like a birthday."],
   ["Any tips for taking photos?","Ask for a photo tip.",
    "Get down low. Even a tiny wave can look huge!","Get low to make tiny waves look huge."]]
 },
 {
  "name":"Nina","label":"Runner","prop":"prop_slip",
  "role":"a trail runner planning a charity run for a dog shelter with your dog Pepper",
  "scene":["A runner is drawing two routes on a napkin.","A runner has sketched two routes."],
  "open":[
   ["Hey, are you planning a run?","Ask about the run.",
    "Yes, a charity run for dogs! I'm Nina. Beach or hills?","Nina is planning a dog charity run. Beach or hills?"],
   ["Mind if I take a look at your map?","Ask to see the map.",
    "Sure! I'm Nina. It's for a charity run. Which route looks more fun?","Which charity route looks fun to Nina?"]],
  "again":["Hi again! Help me pick a route for the charity run?","Help choose a route."],
  "pick":[
   ["The beach looks nice and flat.","Suggest the flat beach route.",
    "Perfect for beginners. I'll try it with my dog, Pepper.","Pepper can test the beginner route.",
    "We tried the beach! Pepper stopped to dig at every turn.","Pepper stopped to dig at every turn!"],
   ["I'd go for the hills.","Pick the hills.",
    "I like a challenge. I'll take Pepper up there to check the view.","Pepper can enjoy the view from the top.",
    "That hill was tough, but we could see the whole bay from the top!","Tough climb, amazing view!"]],
  "talk":[
   ["How did you meet Pepper?","Ask how they met.",
    "At the shelter. I bent down to tie my shoe and she sat on my foot.","Pepper sat on Nina's foot at the shelter."],
   ["Can beginners join the run?","Ask if beginners can join.",
    "Of course. Walk, run, bring your dog. It's all for the shelter.","Walk, run or bring a dog to support the shelter."],
   ["How do you keep going?","Ask about motivation.",
    "I pick a tree and run to it. Then I pick another one.","One tree at a time."]]
 },
 {
  "name":"Miles","label":"Guest in purple","prop":"prop_book",
  "role":"a shy pianist who collects everyday sounds for a new piece of music",
  "scene":["A man taps a spoon in time with the coffee machine.","A guest taps a spoon to the café sounds."],
  "open":[
   ["I like that beat. Do you play music?","Ask about instruments.",
    "Piano! I'm Miles. I need a beat for a new piece. Any ideas?","Miles needs a rhythm for his piano piece."],
   ["Are you writing a song?","Ask about composing.",
    "Sort of! I'm Miles. I'm looking for a sound to start a piano piece.","Miles wants an opening sound for his piece."]],
  "again":["Hey, you're back! What sound should I start my piece with?","Suggest an opening sound."],
  "pick":[
   ["Try the clink of a coffee cup.","Try cups clinking.",
    "Yes! A little clink, then a pause, like someone's about to speak.","One clink and a pause, like someone about to speak.",
    "I tried your cup idea. Now the piece sounds like two friends talking!","Now the piece sounds like two friends chatting!"],
   ["How about rain on the window?","Suggest rain on glass.",
    "Soft at first, then faster and louder. I can hear it already.","Start softly, then faster and louder.",
    "Remember your rain idea? My sister heard it and went to shut the window!","His sister went to close the window!"]],
  "talk":[
   ["What will you call the piece?","Ask about the title.",
    "Maybe 'One More Cup'. I never want to leave when I sit down here.","Maybe One More Cup. It's hard to leave this café."],
   ["Do you get nervous on stage?","Ask about stage fright.",
    "Every time. I look for one friendly face and play just for them.","Miles plays for one friendly face in the crowd."],
   ["Who taught you to play?","Ask who taught him.",
    "My grandma. We shared a tiny piano bench until I got too tall.","His grandmother shared her piano bench until he grew too tall."]]
 }
]

static func read(s,index):
 return s.extensions.get("cafe_guests",{}).get(str(index),{})

static func valid(data,day):
 if not data is Dictionary:return false
 for key in data:
  var record=data[key]
  if key not in ["0","1","2"] or not record is Dictionary or record.size()!=2:return false
  for field in ["day","pick"]:
   var n=record.get(field)
   if not (n is int or n is float) or not is_finite(n) or n!=int(n):return false
  if record.day<1 or record.day>day or record.pick< -1 or record.pick>1:return false
 return true
