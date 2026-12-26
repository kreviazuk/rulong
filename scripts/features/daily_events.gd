extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const BIRTHDAY_PICNIC=4
# Ids are stable within a save. The same invitation must survive closing the
# page, changing outfits, meeting a new resident, and reopening the game.
const ROWS=[
 ["Seaside Call","Do you have a minute to catch up?","Got a minute to chat?","Sure! How was your trip?","Ask about the trip","The ferry ride was beautiful. I saved you a postcard!","Your friend saved you a postcard of the bay.",15,0,{"social":26,"fun":8},""],
 ["Moving Day","Could you help me carry a few boxes?","Can you lend a hand with these boxes?","Sure. I'll take this end.","Help with the move","Thanks! The last box was full of books.","You got that box of books upstairs together.",25,0,{"social":18,"hygiene":-6},"sport"],
 ["Potluck","We're bringing dishes to share. Are you coming?","We're sharing dinner. Want to join us?","I'll bring some fresh fruit.","Bring fruit","Here, try my homemade soup!","You swapped recipes and tried some hot soup.",55,6,{"social":26,"fun":21,"hunger":48},"cooking"],
 ["Art Show","Could you paint a sign for our little show?","Could you make a sign for our art show?","I'd love to. How about a blue sailboat?","Paint the sign","Everyone loved your little boat!","Your little sailboat became the show's logo.",35,0,{"social":12,"fun":18},"painting"],
 ["Birthday Picnic","Will you come to my birthday picnic?","Can you make it to my picnic?","Happy birthday! I'll bring a cake.","Bring a cake","I made a wish before we cut the cake.","You had a picnic and blew out the candles together.",45,8,{"social":25,"fun":26,"hunger":25},""],
 ["Computer Trouble","My screen is frozen. Can you take a look?","My computer froze. Can you help?","Let's restart it together.","Fix the computer","It works! I can finish my homework now.","Your friend can get back to homework.",20,0,{"social":16},"coding"],
 ["Rooftop Rehearsal","We're rehearsing tonight. Can you join us?","Want to join our practice tonight?","I'll keep the beat for you.","Join rehearsal","That sounded great. Let's do it again soon!","You kept the beat. Rehearsal went well.",30,0,{"fun":24,"social":14},"music"],
 ["Fresh Bread","I baked too much bread. Would you like some?","I have extra bread. Want a loaf?","Yes, please. It smells amazing!","Take some bread","Here's a warm loaf for tomorrow.","You packed a loaf of bread.",5,0,{"social":10},""],
 ["Your Birthday","Happy birthday! Shall we celebrate together?","It's your big day! Let's celebrate.","Yes! Let's share a slice of cake.","Celebrate together","Here's to another year by the sea!","Friends gathered around the cake as you made a wish.",45,0,{"social":30,"fun":32,"hunger":25},""]]
const PASS=["Thanks for asking. Maybe next time!","I can't make it today. Maybe next time.","No problem. See you soon!","Your friend understands. You'll catch up later."]
const PEOPLE=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const CARE=[
 ["Have a snack","Eat your bread or buy a $6 snack.",8,12,{"hunger":36}],
 ["Take a break","Rest a moment to recover 20 energy.",25,20,{}],
 ["Freshen up","Use a wipe. A shower at home works better.",8,0,{"hygiene":25}],
 ["Use restroom","Use a nearby restroom or the toilet at home.",5,0,{"bladder":100}],
 ["Text a friend","Catch up with a friend about your day.",12,0,{"social":18}],
 ["Read a book","Unwind with a few pages of a seaside adventure.",20,0,{"fun":22}]]

static func today(s):
 var seed_value=int(s.extensions.get("seasons",{}).get("seed",29))
 var day=int(s.day)
 var data=Book.read(s)
 var start=int(data.get("start",day))
 var birthday=day>start and Book.Years.age(s,start)>Book.Years.age(s,start,day-1) and Book.age(s)%5==0 and Book.age(s)<100
 var ticket=posmod(hash("bay:%d:%d"%[seed_value,day]),2147483647)
 var row=8 if birthday else ticket%8
 # Keep yesterday's rescheduled party and a separate letter today. A
 # second birthday on the same date becomes a neighbour sharing bread.
 var picnic=s.extensions.get("picnic",{})
 if row==BIRTHDAY_PICNIC and picnic.get("sent")==day-1 and picnic.get("day")==day:row=7
 # An answered birthday letter stays the same on the day of succession.
 if data.get("response",0)==day:row=int(data.get("letter",row))
 return [row,PEOPLE[(ticket/8)%PEOPLE.size()]]

static func respond(sim,yes):
 var s=sim.s
 if not sim.is_solo() or Book.read(s).get("response",0)==s.day:return "Already replied today."
 var pick=today(s)
 if pick[0]==BIRTHDAY_PICNIC:return "Open the picnic invitation to reply."
 var item=ROWS[pick[0]]
 if yes:
  if s.time+item[7]>=1440:return "No time left today. You can decline."
  if not sim.pay(item[8]):return "Short on cash. You can decline."
  sim.advance(item[7],3 if item[7]>20 else 0)
  Book.benefit(sim,item[9],item[10])
  sim.reward(pick[1],2)
  if pick[0]==7:s.bread+=1
 else:Book.benefit(sim,{"social":2})
 var data=Book.state(sim)
 data.response=s.day
 data.letter=pick[0]
 data.choice=1 if yes else 2
 if yes:
  Learning.lock_in(sim,"town-day-"+str(pick[0]),item[3],item[4])
  sim.event(sim.PEOPLE[pick[1]]+" · "+item[0]+"   "+item[6])
 else:
  Learning.lock_in(sim,"town-day-pass",PASS[0],PASS[1])
  sim.event("I asked "+sim.PEOPLE[pick[1]]+" to meet another day.")
 sim.save()
 return ""

static func care(sim,i):
 if not sim.is_solo() or i not in range(CARE.size()):return "Can't do that now."
 var s=sim.s
 var row=CARE[i]
 if Book.value(s,Book.NEEDS[i])>=100:return "You're all set. Try later."
 if s.time+row[2]>=1440:return "Time for bed. Stay at the inn or head home."
 if i==0:
  if s.bread>0:s.bread-=1
  elif not sim.pay(6):return "Out of bread. A snack costs $6."
 sim.advance(row[2],-row[3])
 Book.benefit(sim,row[4])
 sim.save()
 return ""
