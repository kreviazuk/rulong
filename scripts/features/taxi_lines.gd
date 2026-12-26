extends RefCounted

# Keep kind and variant indices stable for in-game replay.
const CASES={
 "change":[
  {
   "ask":"Change of plans. Take me to {stop} instead of {old}.",
   "cn":"Skip {old}. Go to {stop}.",
   "answers":[
    ["Got it. I'll switch to the new destination.","Switch destination."],
    ["Sure, we'll make a quick stop there, then keep going.","Add a stop."],
    ["I'll take you to the original stop first.","Keep old stop first."]
   ],
   "tip":"Instead of replaces the old destination."
  },
  {
   "ask":"Actually, skip {old} and drop me off at {stop}.",
   "cn":"Cancel {old}. Go to {stop}.",
   "answers":[
    ["Of course. We'll skip the first stop.","Skip old stop."],
    ["Okay, one quick stop first, then on to our destination.","Make a brief stop first."],
    ["No worries, I'll stick to our original destination.","Keep old route."]
   ],
   "tip":"Skip means leave out the old stop."
  },
 ],
 "via":[
  {
   "ask":"Can we stop by {stop} quickly before heading to {old}?",
   "cn":"Before {old}, stop at {stop}.",
   "answers":[
    ["Sure, I'll add a quick stop, then finish the trip.","Add a stop first."],
    ["Got it, I'll cancel the original stop and end there.","Cancel final stop."],
    ["Let's go straight to the original destination.","Go straight there."]
   ],
   "tip":"Stop by means visit briefly on the way."
  },
  {
   "ask":"Let's swing by {stop} first, then continue to {old}.",
   "cn":"Visit {stop} before {old}.",
   "answers":[
    ["Sure. One quick stop, then on to your destination.","Stop first. Keep destination."],
    ["Okay, I'll skip the final stop and drop you there.","Drop off at new stop only."],
    ["No stops, I'll take the fastest route straight there.","Skip all stops."]
   ],
   "tip":"Swing by means make a brief visit."
  },
 ],
 "train":[
  {
   "ask":"I've got a train to catch. Can we go straight to Bay Station?",
   "cn":"Direct to {stop}.",
   "answers":[
    ["I'll take the most direct route I can.","Most direct route."],
    ["I guarantee we'll be there in ten minutes.","Promise ten minutes."],
    ["Sure, let's make a quick stop along the way first.","Add a stop."]
   ],
   "tip":"Go straight to means no stops."
  },
  {
   "ask":"My train leaves soon. What's the quickest way to Bay Station?",
   "cn":"Fastest way to {stop}?",
   "answers":[
    ["I'll follow the shortest route to the station.","Shortest route."],
    ["I'll take the scenic route along the coast.","Scenic detour."],
    ["Let's stop for coffee on the way.","Stop for coffee."]
   ],
   "tip":"Leaves soon means little time remains."
  },
 ],
}
