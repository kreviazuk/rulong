extends RefCounted

# Only an adult player has a build. The six household needs stay authoritative.
# No save is created by reading, posing a rig or granting a legacy reward.
const Num=preload("res://scripts/features/learning_book.gd")
const KEY="vitality"
const AILMENTS=["Feeling well","A cold","Sore muscles","Burnout"]
const ROUTINES=["No routine","Daily cardio","Strength circuit","Daily rest"]

static func initial():
 return {"build":50,"muscle":25,"stress":12,"sick":0,"cause":0,"sessions":0,"meals":0,
  "rests":0,"routine":0,"met":false,"streak":0,"care":0}

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func body(s):return read(s).get("body",{})

static func valid(b,day):
 if not b is Dictionary or b.size()!=initial().size() or not b.get("met") is bool:return false
 for k in ["build","muscle","stress"]:
  if not Num.integer(b.get(k),0,100):return false
 for k in ["sick","cause","routine","sessions"]:
  if not Num.integer(b.get(k),0,3):return false
 if not Num.integer(b.get("meals"),0,8) or not Num.integer(b.get("rests"),0,2):return false
 if not Num.integer(b.get("streak"),0,day) or not Num.integer(b.get("care"),0,day):return false
 if (b.sick==0)!=(b.cause==0) or (b.met and not b.routine):return false
 return true

static func log_entry(sim,text):
 var notes=read(sim.s).notes
 notes.push_front("Day %d   ·   %s"%[sim.s.day,text])
 if notes.size()>24:notes.pop_back()
 sim.dirty=true

static func bump(b,key,n):
 b[key]=clampi(int(b[key])+int(n),0,100)

static func stress(s,amount):
 var b=body(s)
 if not b.is_empty():bump(b,"stress",amount)

static func illness(s):return int(body(s).get("sick",0))

static func sick(sim,cause):
 var b=body(sim.s)
 if b.sick:return false
 b.sick=3 if cause==3 else 2
 b.cause=cause
 sim.s.energy=maxi(int(sim.s.energy)-12,0)
 log_entry(sim,AILMENTS[cause]+". Rest at home or stop by the clinic.")
 sim.event("I needed some time off. "+AILMENTS[cause]+".")
 return true

static func recover(sim,days):
 var b=body(sim.s)
 if not illness(sim.s):return false
 b.sick=maxi(0,int(b.sick)-days)
 if not b.sick:
  b.cause=0
  log_entry(sim,"Back on my feet! I can train again.")
  sim.event("I felt like myself again.")
 return true

static func meet(sim,which):
 var b=body(sim.s)
 if b.met or b.routine!=which:return
 b.met=true
 b.streak+=1
 bump(b,"stress",-6)
 var note="Routine met  ·  %d days in a row"%b.streak
 if int(b.streak)%3==0:
  sim.s.xp+=15
  note+="  ·  +15 XP"
 log_entry(sim,note)

# All real meals and workouts use Daily.benefit, from walks to household tasks.
static func benefit(sim,changes,skill,gain):
 var b=body(sim.s)
 if b.is_empty():return
 var food=int(changes.get("hunger",0))
 if food>=20 and b.meals<8:
  b.meals+=1
  if b.meals>2 or sim.Daily.value(sim.s,"hunger")>=70:bump(b,"build",4)
  bump(b,"stress",-3)
 if skill=="sport" and gain>0 and not b.sick:
  if b.sessions<3:
   b.sessions+=1
   bump(b,"muscle",4)
   bump(b,"build",-3)
   bump(b,"stress",-5)
  else:bump(b,"stress",4)

static func rest(sim):
 var b=body(sim.s)
 if b.rests>=2:return
 b.rests+=1
 bump(b,"stress",-20)
 if b.care!=sim.s.day and recover(sim,1):b.care=sim.s.day
 meet(sim,3)

static func home(sim,k,op,_change):
 var b=body(sim.s)
 if k!="me" or b.is_empty():return
 if op in ["1","rest","21","29"]:rest(sim)
 if op=="train":meet(sim,2)
 if op in ["10","20","dance"]:meet(sim,1)

static func overnight(sim):
 var s=sim.s
 var b=body(s)
 var age=sim.Daily.age(s)
 var fatigue=b.stress
 var hygiene=sim.Daily.value(s,"hygiene")
 var hungry=sim.Daily.value(s,"hunger")<40
 if not b.sessions and b.muscle>15:bump(b,"muscle",-2 if age>=60 else -1)
 if not b.meals and hungry:bump(b,"build",-2)
 if not recover(sim,1):
  if fatigue>=85:sick(sim,3)
  elif b.sessions==3 and fatigue>=60:sick(sim,2)
  elif hygiene<25 and (hungry or fatigue>=50):sick(sim,1)
 if b.sick:s.energy=mini(s.energy,78)
 elif age>=60 and not b.sessions:s.energy=mini(s.energy,94)
 bump(b,"stress",-14 if not hungry else -7)
 if not b.met:b.streak=0
 b.met=false
 b.sessions=0
 b.meals=0
 b.rests=0

# Widen the coat and sleeves on the private skeleton. Counter-scale the head
# and legs so eyes, accessories, foot contacts and the walk cycle stay aligned.
static func fit(actor,b):
 if b.is_empty():return
 var bulk=(float(b.build)-50.)/50.
 var power=(float(b.muscle)-25.)/75.
 var torso=Vector3(1.+bulk*.19+power*.09,1.,1.+bulk*.23)
 var rig=actor.rig
 var bone=actor.bone
 rig.set_bone_pose_scale(bone[0],torso)
 rig.set_bone_pose_scale(bone[1],Vector3.ONE/torso)
 for leg in [2,5]:
  rig.set_bone_pose_scale(bone[leg],Vector3.ONE.lerp(Vector3.ONE/torso,.78))
 for arm in [8,10]:
  var gain=1.+power*.22
  rig.set_bone_pose_scale(bone[arm],Vector3(gain,1.,gain))
  rig.set_bone_pose_scale(bone[arm+1],Vector3(1./gain,1.,1./gain))
