extends RefCounted

# Stable subject IDs. A contact learns a specific fact only when the player
# sends it. Never quote arbitrary saved text or use player text as a prompt.
# Scores, trips and property can be inherited by the next generation.
const LINES=[
 ["We finished a round of bowling.","Let's compare our scores at the pier.","I kept thinking about that bowling game. How about a rematch?"],
 ["We raced at Pony Club.","How did the jumps feel?","I want to see your pony clear those fences."],
 ["We landed a fish offshore.","Did it put up a fight?","I brought a spare lure after your fishing story."],
 ["We brought home a travel stamp.","Keep that stamp safe!","Your trip made me want to pack a bag."],
 ["I enrolled at college.","Which class is first?","How's the new term going?"],
 ["I started a business.","That first customer will be special.","How's business since you opened?"],
 ["We bought a cottage.","Have you picked a paint color?","Have you settled on a plan for the cottage?"],
 ["We voted on the park project.","Let's see which project won.","Let's visit the new park project together."],
 ["We tried the pottery wheel.","Did the clay wobble?","I keep picturing your pottery in my window."],
 ["We drove a train at the workshop.","Did you stop right on the mark?","Next time you drive the train, save me a seat."],
 ["We helped restore the power.","The lights are back! Thank you.","I can see the cafe sign again thanks to you."],
 ["I spent time with the kids at school.","What did you learn on the walk?","Tell me more about that walk to school."]]

static func topics(s):
 var l=s.get("extensions",{}).get("lights",{})
 var chapters=l.get("chapters",{})
 var shop=l.get("craft",{})
 var paper=l.get("gazette",{})
 var school=l.get("school",{})
 var known=[
  l.get("lanes",{}).get("plays",[0])[0],l.get("ranch",{}).get("races",0),
  l.get("marina",{}).get("caught",0),l.get("trips",{}).get("tr",0),
  chapters.get("school",{}),chapters.get("firm",{}),
  l.get("parcels",{}).get("homes",[]).any(func(home):return home.own),
  paper.get("vote",{}),shop.get("last",[]),shop.get("rail",0),paper.get("fixed",0),
  school.values().any(func(child):return not child.log.is_empty())]
 var result=[]
 for i in known.size():
  if known[i]:result.append(i)
 return result

static func answer(s,id):
 var shared=s.get("extensions",{}).get("lights",{}).get("phone",{}).get("shared",{}).get(str(id),[])
 if shared.is_empty():return ""
 return LINES[int(shared[1])][1 if s.day==shared[0] else 2]
