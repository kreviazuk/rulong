extends RefCounted

# Keep kind and variant indices stable for in-game replay.
const CASES={
 "change":[
  {
   "ask":"Change of plans. Take me to {stop} instead of {old}.",
   "cn":"改计划了，不去{old}，改去{stop}。",
   "answers":[
    ["Got it. I'll switch to the new destination.","明白，我改去新地点。"],
    ["Sure, we'll make a quick stop there, then keep going.","好，我们先去那停一下，再继续去原终点。"],
    ["I'll take you to the original stop first.","我先送您去原定的地点。"]
   ],
   "tip":"instead of 表示新地点替换原终点。"
  },
  {
   "ask":"Actually, skip {old} and drop me off at {stop}.",
   "cn":"其实不用去{old}了，送我到{stop}吧。",
   "answers":[
    ["Of course. We'll skip the first stop.","没问题，原来的地点就不去了。"],
    ["Okay, one quick stop first, then on to our destination.","行，先临时停一下，然后再去原目的地。"],
    ["No worries, I'll stick to our original destination.","别担心，我还是按原定终点继续开。"]
   ],
   "tip":"skip 是跳过，原来那站不用去了。"
  },
 ],
 "via":[
  {
   "ask":"Can we stop by {stop} quickly before heading to {old}?",
   "cn":"去{old}前能先在{stop}停一下吗？",
   "answers":[
    ["Sure, I'll add a quick stop, then finish the trip.","好的，我先加一站停一下，再去原终点。"],
    ["Got it, I'll cancel the original stop and end there.","明白，我取消原目的地，到那儿就结束。"],
    ["Let's go straight to the original destination.","我们直接去原定终点吧。"]
   ],
   "tip":"stop by 是顺路停一下，终点不变。"
  },
  {
   "ask":"Let's swing by {stop} first, then continue to {old}.",
   "cn":"我们先顺路去{stop}，再继续去{old}。",
   "answers":[
    ["Sure. One quick stop, then on to your destination.","好的，先停一站，再去原定终点。"],
    ["Okay, I'll skip the final stop and drop you there.","行，我取消最后那站，直接把你放那儿。"],
    ["No stops, I'll take the fastest route straight there.","中途不停，我走最快路线直接开到终点。"]
   ],
   "tip":"swing by 是顺路去一趟，保留原定终点。"
  },
 ],
 "train":[
  {
   "ask":"I've got a train to catch. Can we go straight to Bay Station?",
   "cn":"我赶火车，能直接去海滨车站吗？",
   "answers":[
    ["I'll take the most direct route I can.","我会尽量走最直接的路线。"],
    ["I guarantee we'll be there in ten minutes.","我保证十分钟就到。"],
    ["Sure, let's make a quick stop along the way first.","好，我们先顺路在途中临时停一下。"]
   ],
   "tip":"go straight to 指直接前往，中途不停。"
  },
  {
   "ask":"My train leaves soon. What's the quickest way to Bay Station?",
   "cn":"我的火车快开了，怎么去海滨车站最快？",
   "answers":[
    ["I'll follow the shortest route to the station.","我会沿最短路线去车站。"],
    ["I'll take the scenic route along the coast.","我会绕去海边走风景好的那条路。"],
    ["Let's stop for coffee on the way.","我们途中停下来喝杯咖啡吧。"]
   ],
   "tip":"leaves soon 表示火车快要发车了。"
  },
 ],
}
