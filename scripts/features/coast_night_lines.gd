extends RefCounted

const Guard=preload("res://scripts/features/trade_guards.gd")

# The shops share a table outside the diner. Each scene can stand on its own.
const ROWS=[
 {
  "id":"night-rolls","title":"One Last Batch","who":5,"place":4,"from_min":1020,
  "activity":"Bake rolls for the night crew",
  "en":"I'm baking rolls for the night shift. What should I put inside?",
  "zh":"What filling should I use for the rolls?",
  "options":[
   {"en":"How about some cheese?","zh":"Try cheese.","hint":"some cheese",
    "reply":"Cheese it is! I'll mark each roll with a little moon.",
    "translation":"I'll draw a moon on every cheese roll.",
    "diary":"I suggested cheese rolls for the night shift."},
   {"en":"Let's fill them with jam.","zh":"Try a sweet filling.","hint":"with jam",
    "reply":"Strawberry jam! I'll pack extra napkins for the bus drivers.",
    "translation":"Strawberry jam! Drivers will need napkins.",
    "diary":"I picked jam for the night shift rolls."}
  ]
 },
 {
  "id":"night-flowers","title":"Midnight Sunshine","who":11,"place":10,"from_min":1140,
  "activity":"Pick flowers for the night crew",
  "en":"Which flowers would cheer up the night shift table outside the diner?",
  "zh":"What flowers would brighten their table?",
  "options":[
   {"en":"I'd go with sunflowers.","zh":"Sunflowers would cheer them up.","hint":"go with sunflowers",
    "reply":"A little sunshine at midnight! I'll turn them toward the street.",
    "translation":"Sunlight at midnight! I'll face them toward the street.",
    "diary":"I chose sunflowers for the night shift table."},
   {"en":"How about a few daisies?","zh":"Maybe a few daisies?","hint":"a few daisies",
    "reply":"Daisies from Daisy. I won't even need to sign the card!",
    "translation":"Daisies from Daisy! No need to sign my card.",
    "diary":"I picked daisies for the table outside the diner."}
  ]
 },
 {
  "id":"night-sign","title":"A Sign by the Light","who":3,"place":2,"from_min":1200,
  "activity":"Write a sign for the night crew",
  "en":"The diner has free rolls under a lamp. What should I write on the sign?",
  "zh":"What should the sign beside the free rolls say?",
  "options":[
   {"en":"Help yourself to a roll!","zh":"Offer everyone a free roll.","hint":"help yourself",
    "reply":"Perfect. Last night a driver left a dollar and ran away!",
    "translation":"Perfect! A driver left a dollar last night and ran.",
    "diary":"I helped Kai invite people to help themselves."},
   {"en":"Thanks for working so late.","zh":"Thank people for working late.","hint":"working so late",
    "reply":"I'll write that in big letters. They can read it from the bus.",
    "translation":"I'll make the letters big enough to read from the bus.",
    "diary":"I helped Kai thank the people on the late shift."}
  ]
 },
 {
  "id":"night-lamp","title":"Lights on the Last Bus","who":12,"place":11,"from_min":1320,
  "activity":"Wait for the driver",
  "en":"The last bus is late. How can we help the driver find the rolls outside?",
  "zh":"How will the late bus driver find the food?",
  "options":[
   {"en":"Leave the light on for her.","zh":"Keep a light on for her.","hint":"leave it on",
    "reply":"Look, she flashed her headlights twice! That's her way of saying thanks.",
    "translation":"She blinked her headlights twice to thank us!",
    "diary":"We left a light on for the last bus driver."},
   {"en":"I'll wait here and wave.","zh":"I'll stay and wave.","hint":"wait and wave",
    "reply":"There she is! She's waving back with a roll in each hand.",
    "translation":"Here she is! She's waving with a roll in each hand.",
    "diary":"I waved to the last bus driver outside the diner."}
  ]
 }
]

# Whole replies only. Do not reward a keyword in a refusal or a mixed answer.
const LEAD="^(?:(?:ok|okay|sure|yes|please|i think|maybe|lets|let us|we can|we could|we should|you can|you could|you should|how about|what about|id choose|id pick|id go with|i would go with|go with|try) )+"
const REPLIES=[
 [
  "(?:(?:put|use|add|adding) )?(?:some |a little )?cheese(?: inside| in them)?|fill (?:them|the rolls) with cheese",
  "(?:(?:put|use|add|adding) )?(?:some |a little )?(?:strawberry )?jam(?: inside| in them)?|fill (?:them|the rolls) with (?:strawberry )?jam"
 ],
 [
  "(?:(?:pick|choose|use|bring) )?(?:a |some |a few )?sun ?flowers?",
  "(?:(?:pick|choose|use|bring) )?(?:a |some |a few )?(?:daisies|daisy)"
 ],
 [
  "(?:write |say )?(?:help yourself(?: to (?:a roll|some rolls|one))?|take (?:one|a roll)(?: for free)?|free rolls)",
  "(?:write |say )?(?:thanks|thank you)(?: for (?:your hard work|working (?:so )?late|working (?:the )?night shift))?"
 ],
 [
  "(?:leave|keep|turn) (?:(?:a |the )?(?:light|lamp|lights)|it) on(?: for (?:her|the driver))?|turn on the (?:light|lamp|lights)",
  "(?:(?:ill|i will|i can|let me) )?(?:wait(?: here)? and )?wave(?: at her| to her| to the driver)?"
 ]
]

static func match_reply(index:int,text:String)->int:
 if index<0 or index>=ROWS.size() or text.length()>120:return -1
 if Guard._has(text,"[^A-Za-z'’‘ .,!?，。！？、…-]"):return -1
 var words=Guard.clean(text).replace("'","")
 words=Guard._sub(words,LEAD,"")
 words=Guard._sub(words," please$","")
 for i in ROWS[index].options.size():
  if Guard._has(words,"^(?:"+REPLIES[index][i]+")$"):return i
 return -1
