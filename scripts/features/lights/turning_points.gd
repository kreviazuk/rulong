extends RefCounted

# A saved scene stores only its ID, cast and due day. Text and choices stay
# here so even a long-running town has a small, bounded save.
# Choice = action, minutes, cash change, sentiment, effect, tomorrow, result.
const CASES={
 "smoke":["Smoke in the kitchen","A pan caught fire. Everyone is safe.",
  "{name} stayed until the fire crew left.",
  ["Ask for a hand",25,0,5,"damage","supper","We swept up together. The cooker needs fixing."],
  ["Hire a repair crew",10,-38,1,"repair","inspect","The cooker works again. An inspection is due."]],
 "supper":["An empty chair","{name} found your old recipe in the ashes.",
  "The last line says to share it with someone.",
  ["Cook together",45,-8,6,"repair","recipe","We fixed the cooker and ate under the stars."],
  ["Share a picnic",25,0,4,"social","duet","We sat on the pier and made plans to meet again."]],
 "inspect":["A second opinion","{name} knows the inspector. The wiring is fine.",
  "The club could still use a safety workshop.",
  ["Teach the workshop",45,25,3,"coding","","We held a safety drill at the community hall."],
  ["Donate a detector",10,-12,5,"fund","","The new alarm is already on the wall."]],
 "recipe":["The Sunday special","{name} slipped a copy to the cafe.",
  "They want the recipe for this weekend.",
  ["Sell the recipe",15,55,1,"cooking","","The cafe named a dish after us."],
  ["Run a soup kitchen",60,0,7,"fund","","We fed a whole street on one old recipe."]],
 "cuts":["Shorter shifts","{name} heard your team might be downsized.",
  "The manager needs a plan before the next roster.",
  ["Take on the pitch",55,0,3,"pitch","review","We stayed late to show what the team could do."],
  ["Accept a layoff",15,68,-2,"layoff","offer","I took severance. A new lead is on its way."]],
 "review":["The deciding vote","The team kept its hours. {name} did the sums.",
  "The manager wants to know who led the pitch.",
  ["Share the credit",15,18,6,"bonus","stall","We both got a thank-you note and a new idea."],
  ["Claim the bonus",5,60,-7,"stress","feud","I took the credit. My phone went quiet."]],
 "offer":["A fresh start","{name} has a contact at Fresh Market.",
  "There is a job interview or a one-off delivery.",
  ["Interview for cashier",35,0,4,"rehire","","I took a new job at the market."],
  ["Deliver the order",45,37,2,"sport","stall","A one-off job led to a weekend market invite."]],
 "storm":["After the squall","A wave washed half the pier away.",
  "{name} needs help before the next high tide.",
  ["Join the cleanup",45,0,5,"tired","crate","We pulled a sealed box out of the sand."],
  ["Fund repairs",10,-22,4,"fund","festival","The boardwalk reopened in time for a party."]],
 "crate":["A box of letters","The postmark is thirty years old.",
  "{name} recognizes the writing on the lid.",
  ["Track down the owner",40,0,6,"social","gift","An old sailor recognized the letters."],
  ["Give it to the museum",15,28,2,"painting","","The museum paid us to frame the maps."]],
 "gift":["An unexpected gift","The sailor sent {name} a parcel for you.",
  "There are savings bonds and a sketch of the bay.",
  ["Redeem the bonds",15,86,2,"bank","","The sailor's gift is in my bank account."],
  ["Open a public exhibit",40,0,7,"fund","festival","The letters brought a family back together."]],
 "inherit":["A distant relative","A solicitor found your name in an old will.",
  "{name} remembers the little stall your aunt ran.",
  ["Keep the inheritance",20,150,1,"bank","","I put my aunt's savings in the bank."],
  ["Reopen her stall",50,40,5,"cooking","stall","We found her apron and a book of regulars."]],
 "stall":["One busy Saturday","The line bends around the market.",
  "{name} can run the till if you take the grill.",
  ["Sell breakfast",50,46,4,"cooking","recipe","We sold out before the kettle boiled twice."],
  ["Hire a local teen",20,18,6,"fund","","The new cook earned the first tip of the day."]],
 "collision":["A bend in the road","Your delivery cart tipped at the crossing.",
  "{name} is fine, but the wheel is bent.",
  ["Fix the wheel",35,0,4,"coding","race","The cart rolls even faster now."],
  ["Call a mechanic",10,-18,1,"rest","","We shared a bench while the shop fixed it."]],
 "race":["Downhill derby","{name} entered the repaired cart in a race.",
  "A bolt is loose and the starter is waving.",
  ["Check the brakes",30,24,4,"sport","","We finished second and kept the cart."],
  ["Watch from the stalls",15,0,3,"social","duet","We cheered for the smallest driver on the hill."]],
 "feud":["Thin walls","{name} thinks the music went on too late.",
  "The whole street is starting to take sides.",
  ["Talk it through",30,0,5,"peace","duet","We agreed on quiet hours and a daytime jam."],
  ["Stand your ground",5,0,-6,"fight","truce","Nobody said goodbye. Even the cat left."]],
 "truce":["A note under the door","{name} left a note asking for a fresh start.",
  "There is space for one line on the back.",
  ["Invite them over",30,-5,8,"peace","","We laughed at our matching apology notes."],
  ["Ask for space",10,0,-1,"rest","","We agreed to give each other some time."]],
 "duet":["An unlikely duet","You run into {name} at the open mic.",
  "There is room for one last act.",
  ["Take the stage",35,14,5,"music","festival","We missed the high notes. The crowd joined in."],
  ["Sketch the crowd",20,0,3,"painting","portrait","I caught a familiar face in my sketch."]],
 "portrait":["A face in the crowd","{name} recognized the stranger in your drawing.",
  "An old friend is waiting at the station.",
  ["Go along",35,0,7,"social","gift","We heard stories of the old mail boat."],
  ["Send the portrait",10,22,3,"painting","","The sitter paid for a second print."]],
 "festival":["Lanterns over the bay","{name} saved two places at the waterfront.",
  "The parade still needs a drummer.",
  ["Lead the parade",35,18,5,"music","","We set the pace for a hundred lanterns."],
  ["Stay for the lights",20,0,4,"rest","","We counted the lights reflected in the bay."]],
 "bills":["One bill too many","The last few dollars will not cover the bills.",
  "{name} knows a lender and a bankruptcy adviser.",
  ["Borrow $80",20,80,1,"loan","terms","I owe $96. I can pay it down in Life Stories."],
  ["File for bankruptcy",45,0,3,"relief","offer","My debts were cleared. A trustee takes my next three story payouts."]],
 "terms":["The first installment","{name} came to check on your loan.",
  "Work off some debt or seek formal relief.",
  ["Work off up to $48",60,0,4,"work","","A shift at the docks reduced the balance."],
  ["File for bankruptcy",45,0,2,"relief","offer","A trustee takes my next three story payouts. My home stays mine."]],
 "sick":["A knock at noon","{name} brought soup after hearing you were ill.",
  "Your inbox is full, but the house is quiet.",
  ["Rest with a friend",45,0,5,"rest","recipe","We swapped soup recipes while the rain fell."],
  ["Finish a commission",40,31,-2,"stress","","I got paid but missed a visit."]],
 "backer":["A room for everyone","The local fund can finally open its doors.",
  "{name} hands you the keys to a tiny workshop.",
  ["Run an art class",45,38,6,"painting","portrait","The first class paid the rent."],
  ["Build a repair club",35,30,6,"repair","inspect","Volunteers fixed the appliances at home."]]
}

# Skills, friends and a cooperative team give a third, earned way out.
# The gate is checked again on confirmation, including after a reload.
const EXTRA={
 "smoke":["coding",2,["Rewire the cooker",25,0,5,"repair","inspect","We replaced the failed switch and tested the alarm."]],
 "supper":["cooking",2,["Serve a tasting menu",50,27,8,"repair","recipe","The cooker is ready. Our guests paid for a second helping."]],
 "cuts":["team",60,["Move to a new shift",30,0,8,"transfer","review","Our team moved to a new shift. Our jobs are safe."]],
 "review":["bond",10,["Negotiate a team bonus",25,55,7,"bonus","stall","Everyone shared the bonus. We made weekend plans."]],
 "offer":["coding",2,["Take a freelance job",50,63,5,"coding","backer","I fixed the accounts and found a workshop sponsor."]],
 "storm":["sport",2,["Lead the rowing crew",40,21,7,"sport","crate","We brought a lost crate ashore in a borrowed skiff."]],
 "crate":["bond",8,["Follow a family lead",20,35,6,"social","gift","An old friend helped us track down the family."]],
 "inherit":["cooking",3,["Launch a family bakery",55,115,7,"bank","stall","I banked the opening profits and saved the old stall."]],
 "collision":["coding",1,["Fit a spare motor",25,15,5,"coding","race","A quiet electric motor gave the cart a new life."]],
 "race":["sport",2,["Enter the relay",40,47,6,"sport","festival","We won in a photo finish! The town wants to celebrate."]],
 "feud":["bond",10,["Find a compromise",15,0,8,"peace","festival","We moved the concert outdoors and invited the neighbors."]],
 "truce":["music",2,["Play an apology",20,0,9,"peace","duet","A familiar tune brought a smile back."]],
 "duet":["music",2,["Perform an original",45,48,6,"music","festival","The audience asked us to play at the festival."]],
 "portrait":["painting",2,["Paint a double portrait",35,43,6,"painting","gift","A portrait of two friends brought back an old story."]],
 "festival":["painting",2,["Design the lanterns",45,38,6,"fund","","Our lanterns lit the pier. We set some money aside."]],
 "bills":["bond",12,["Take a friend's odd job",60,52,6,"social","offer","We sorted crates together. No loan needed."]],
 "terms":["bond",12,["Work with a friend",55,0,5,"settle","","We finished the whole order. The loan is paid in full."]],
 "sick":["bond",8,["Arrange cover at work",25,0,6,"rest","supper","My friend took my shift and left a note for tomorrow."]]
}

static func choice(key,option):
 return EXTRA[key][2] if option==2 else CASES[key][3+option]

static func requirement(sim,c):
 var gate=EXTRA[c.key]
 match gate[0]:
  "bond":return "Bond %d"%gate[1]
  "team":return "Team trust %d"%gate[1]
 return sim.Daily.TITLES[sim.Daily.SKILLS.find(gate[0])]+" Lv %d"%gate[1]

static func unlocked(sim,c):
 if not EXTRA.has(c.key):return false
 var gate=EXTRA[c.key]
 var s=sim.s
 match gate[0]:
  "bond":return sim.greet(int(c.who))>=gate[1] and not sim.Lights.Bonds.unresolved(s,int(c.who))
  "team":
   var job=sim.Lights.Vitality.job(s)
   return job!="" and c.job==job and sim.Lights.Vitality.Work.read(s,job).get("team",0)>=gate[1]
 return sim.Daily.level(s,gate[0])>=gate[1]

static func format_line(value,sim,id):
 return value.replace("{name}",sim.PEOPLE[int(id)])

static func ready(d,day):
 var found=[]
 for c in d.events:
  if c.due<=day:found.append(c)
 return found

static func schedule(sim,d,key,id,delay=0):
 if not CASES.has(key) or d.events.size()>=6 or not sim.Lights.Residents.Date._adult(id):return false
 if key=="cuts" and sim.Lights.Vitality.job(sim.s)=="":return false
 for event in d.events:
  if event.key==key and event.who==id:return false
 var scene={"key":key,"who":int(id),"due":int(sim.s.day)+delay}
 if key=="cuts":scene.job=sim.Lights.Vitality.job(sim.s)
 d.events.append(scene)
 sim.dirty=true
 return true

static func restrict(sim,d,c,option):
 var s=sim.s
 if not d.events.has(c) or c.due>s.day:return "This story isn't ready"
 if option==2 and not unlocked(sim,c):return "Build the required skill or relationship first"
 var a=choice(c.key,option)
 if s.time+a[1]>1439:return "Too late today. This can wait until tomorrow."
 if s.cash+a[2]<0:return "You need $%d in cash"%(-a[2])
 if a[4]=="layoff" and (sim.Lights.Vitality.job(s)=="" or c.get("job","")!=sim.Lights.Vitality.job(s)):return "Your job changed. Help the team instead."
 if a[4]=="rehire" and sim.careers.hired("cashier"):return "Already hired. Try the delivery."
 return ""

static func receive(sim,d,cash,bank=false,earned=true):
 if cash>0 and d.trustee>0:
  d.trustee-=1
  return "Trustee collected $%d"%cash
 if bank:sim.s.bank+=cash
 else:sim.s.cash+=cash
 if cash>0 and earned:sim.s.pay+=cash
 return ("+$%d"%cash+(" saved" if bank else "")) if cash>0 else ("-$%d"%-cash if cash<0 else "")

static func decide(sim,d,c,option):
 if option not in [0,1,2]:return "Pick one outcome"
 var reason=restrict(sim,d,c,option)
 if reason!="":return reason
 var s=sim.s
 var id=int(c.who)
 var row=CASES[c.key]
 var a=choice(c.key,option)
 var effect=a[4]
 var home=s.extensions.lights.get("build",{})
 var actor=sim.Lights.Town.person(d,id)
 var next=a[5]
 if effect=="layoff" and not sim.Lights.Vitality.trigger(sim,"layoff"):return "Your job changed. Help the team instead."
 if effect=="rehire" and not sim.careers.hire(sim,"cashier",false):return "The job has been filled"
 d.events.erase(c)
 if c.key=="inherit":d.inherited=true
 var result=a[6]
 var money=receive(sim,d,a[2],effect=="bank",effect!="loan")
 if money!="":result=money+"  ·  "+result
 var skill=effect if effect in sim.Daily.SKILLS else ""
 var change={"social":8,"fun":5}
 var cost=0
 match effect:
  "pitch","stress","bonus":
   if effect!="pitch":sim.Lights.Vitality.trigger(sim,effect)
   cost=10 if effect!="bonus" else 0
  "transfer":
   var work=sim.Lights.Vitality.Work
   work.support(sim,c.job)
   var office=work.state(sim,c.job)
   if office.due:sim.Lights.Vitality.Body.bump(office,"score",10)
   sim.Lights.Vitality.trigger(sim,"bonus")
   sim.Lights.Vitality.Body.log_entry(sim,"Moved to a new shift with my team. My job is safe.")
  "settle":d.debt=0
  "tired":
   cost=16
   change.hygiene=-15
  "rest":
   if sim.Lights.Vitality.illness(s):sim.Lights.Vitality.trigger(sim,"rest")
   cost=-24
   change.fun=16
  "social":change.social=24
  "peace","fight":
   actor.social=95 if effect=="peace" else 16
   actor.energy=80 if effect=="peace" else 37
   change.fun=16 if effect=="peace" else -15
  "fund":d.fund=mini(3,int(d.fund)+1)
  "damage","repair":
   if home.get("owned",false):
    if effect=="damage":home.wear[1]=4
    else:home.wear.fill(0)
   skill="coding"
  "loan":d.debt=96
  "work":d.debt=maxi(0,int(d.debt)-48)
  "relief":
   d.trustee=3
   d.debt=0
 if next!="":schedule(sim,d,next,id,1)
 sim.Lights.Bonds.remember(sim,id,"gratitude" if a[3]>0 else "grudge",row[0]+" · "+a[0],a[3])
 if a[3]>0:sim.reward(id,1)
 sim.Daily.benefit(sim,change,skill)
 sim.Lights.Town.note(sim,d,id,row[0]+"  ·  "+result)
 sim.event(row[0]+" with "+sim.PEOPLE[id]+"  ·  "+a[0])
 if effect!="rehire":sim.advance(a[1],cost)
 return result
