extends RefCounted

const Guard=preload("res://scripts/features/trade_guards.gd")

# The shops share a table outside the diner. Each scene can stand on its own.
const ROWS=[
 {
  "id":"night-rolls","title":"最后一炉","who":5,"place":4,"from_min":1020,
  "activity":"给夜班的人烤餐包",
  "en":"I'm baking rolls for the night shift. What should I put inside?",
  "zh":"我要给上夜班的人烤餐包。里面放点什么好呢？",
  "options":[
   {"en":"How about some cheese?","zh":"放点奶酪怎么样？","hint":"some cheese",
    "reply":"Cheese it is! I'll mark each roll with a little moon.",
    "translation":"那就放奶酪！我给每个餐包印个月亮。",
    "diary":"I suggested cheese rolls for the night shift."},
   {"en":"Let's fill them with jam.","zh":"我们给餐包夹点果酱吧。","hint":"with jam",
    "reply":"Strawberry jam! I'll pack extra napkins for the bus drivers.",
    "translation":"就用草莓酱！我给公交司机们多带点纸巾。",
    "diary":"I picked jam for the night shift rolls."}
  ]
 },
 {
  "id":"night-flowers","title":"夜里的小太阳","who":11,"place":10,"from_min":1140,
  "activity":"为夜班餐桌挑花",
  "en":"Which flowers would cheer up the night shift table outside the diner?",
  "zh":"餐厅外有张给夜班人员留的桌子，放什么花能让大家开心？",
  "options":[
   {"en":"I'd go with sunflowers.","zh":"我会选向日葵。","hint":"go with sunflowers",
    "reply":"A little sunshine at midnight! I'll turn them toward the street.",
    "translation":"给午夜带点阳光！我把花朝着街道摆。",
    "diary":"I chose sunflowers for the night shift table."},
   {"en":"How about a few daisies?","zh":"放几朵雏菊怎么样？","hint":"a few daisies",
    "reply":"Daisies from Daisy. I won't even need to sign the card!",
    "translation":"Daisy 送来的小雏菊。连卡片都不用签名啦！",
    "diary":"I picked daisies for the table outside the diner."}
  ]
 },
 {
  "id":"night-sign","title":"灯下的留言","who":3,"place":2,"from_min":1200,
  "activity":"给夜班餐桌写招牌",
  "en":"The diner has free rolls under a lamp. What should I write on the sign?",
  "zh":"餐厅门外的灯下放了免费餐包。牌子上写什么好？",
  "options":[
   {"en":"Help yourself to a roll!","zh":"自己拿个餐包吧！","hint":"help yourself",
    "reply":"Perfect. Last night a driver left a dollar and ran away!",
    "translation":"正好。昨晚有位司机放下一美元就跑了！",
    "diary":"I helped Kai invite people to help themselves."},
   {"en":"Thanks for working so late.","zh":"谢谢你工作到这么晚。","hint":"working so late",
    "reply":"I'll write that in big letters. They can read it from the bus.",
    "translation":"我用大字写，让他们坐在公交车里也看得见。",
    "diary":"I helped Kai thank the people on the late shift."}
  ]
 },
 {
  "id":"night-lamp","title":"末班车的灯","who":12,"place":11,"from_min":1320,
  "activity":"等末班车司机",
  "en":"The last bus is late. How can we help the driver find the rolls outside?",
  "zh":"末班车晚点了。怎么让司机找到门外的餐包呢？",
  "options":[
   {"en":"Leave the light on for her.","zh":"给她留盏灯吧。","hint":"leave it on",
    "reply":"Look, she flashed her headlights twice! That's her way of saying thanks.",
    "translation":"看，她闪了两下车灯！这是她说谢谢的方式。",
    "diary":"We left a light on for the last bus driver."},
   {"en":"I'll wait here and wave.","zh":"我在这儿等她，向她招手。","hint":"wait and wave",
    "reply":"There she is! She's waving back with a roll in each hand.",
    "translation":"她来了！她一手拿着一个餐包，正朝我们挥手呢。",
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
