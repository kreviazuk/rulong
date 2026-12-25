extends RefCounted

# Each prompt has an English line and a Chinese gloss, then the guest's reply.
# Advice also has a follow-up the next time you see them on a later day.
const GUESTS=[
 {
  "name":"Lars","label":"白发客人","prop":"prop_camera",
  "role":"a retired sailor who takes pictures of the harbor with a film camera",
  "scene":["A man is studying an old photo of the harbor.","白发客人正在看一张港口的老照片。"],
  "open":[
   ["Did you take that photo?","这张照片是你拍的吗？",
    "My dad did. I'm Lars. I have one shot left. What should I photograph?","我爸爸拍的。我叫 Lars。还剩一张底片，拍什么好？"],
   ["Hi! Is that a film camera?","嗨！那是胶片相机吗？",
    "It is! I'm Lars. One shot left. Should I take a picture of a boat or the sky?","是啊！我叫 Lars。还剩一张，拍船还是天空？"]],
  "again":["Hey, good to see you! I still have one shot left. Any ideas?","又见面了！我还剩一张底片，有主意吗？"],
  "pick":[
   ["Wait for a fishing boat.","等一艘渔船吧。",
    "I'll catch it on the way home, with all the gulls behind it.","我要拍它返航的时候，后面跟着一群海鸥。",
    "I got that boat shot! A gull landed on the captain's hat.","那艘船拍到了！一只海鸥落在船长的帽子上。"],
   ["How about the sky at sunset?","拍日落时的天空怎么样？",
    "Good idea. I'll get the pink clouds in the water, too.","好主意。我把水里粉色的云影也拍进去。",
    "You were right about sunset. The whole harbor turned pink!","听你的去拍日落，整个港口都变成粉色了！"]],
  "talk":[
   ["Who's in the old photo?","老照片里的人是谁？",
    "That's me in the big boots. I was six on my first trip out to sea.","那个穿大靴子的就是我。第一次出海时我才六岁。"],
   ["Why do you still use film?","你为什么还在用胶片？",
    "I love the wait. Opening the envelope feels like a birthday.","我喜欢等待。打开照片信封时像过生日一样。"],
   ["Any tips for taking photos?","拍照有什么诀窍吗？",
    "Get down low. Even a tiny wave can look huge!","蹲低一点。小小的浪花也能拍得很壮观！"]]
 },
 {
  "name":"Nina","label":"跑者","prop":"prop_slip",
  "role":"a trail runner planning a charity run for a dog shelter with your dog Pepper",
  "scene":["A runner is drawing two routes on a napkin.","一位跑者在餐巾纸上画了两条路线。"],
  "open":[
   ["Hey, are you planning a run?","嗨，在计划跑步路线吗？",
    "Yes, a charity run for dogs! I'm Nina. Beach or hills?","对，给狗狗筹款的义跑！我叫 Nina。海滩还是山路？"],
   ["Mind if I take a look at your map?","可以看看你画的地图吗？",
    "Sure! I'm Nina. It's for a charity run. Which route looks more fun?","当然！我叫 Nina。这是义跑路线，哪条看起来更好玩？"]],
  "again":["Hi again! Help me pick a route for the charity run?","又见面了！帮我选条义跑路线吧？"],
  "pick":[
   ["The beach looks nice and flat.","海边看起来平坦又舒服。",
    "Perfect for beginners. I'll try it with my dog, Pepper.","很适合新手。我要带我的狗狗 Pepper 去试试。",
    "We tried the beach! Pepper stopped to dig at every turn.","我们去海滩试跑了！每拐一个弯，Pepper 都要停下挖沙子。"],
   ["I'd go for the hills.","我会选山路。",
    "I like a challenge. I'll take Pepper up there to check the view.","我喜欢挑战。我要带 Pepper 上山看风景。",
    "That hill was tough, but we could see the whole bay from the top!","那段山路真难跑，不过山顶能看到整个海湾！"]],
  "talk":[
   ["How did you meet Pepper?","你是怎么遇见 Pepper 的？",
    "At the shelter. I bent down to tie my shoe and she sat on my foot.","在收容所。我弯腰系鞋带，她就坐到了我脚上。"],
   ["Can beginners join the run?","新手也能参加义跑吗？",
    "Of course. Walk, run, bring your dog. It's all for the shelter.","当然。走路、跑步、带狗都行，都是为了帮收容所。"],
   ["How do you keep going?","你是怎么坚持跑下去的？",
    "I pick a tree and run to it. Then I pick another one.","我挑一棵树，跑到树下。然后再挑一棵。"]]
 },
 {
  "name":"Miles","label":"紫衣客人","prop":"prop_book",
  "role":"a shy pianist who collects everyday sounds for a new piece of music",
  "scene":["A man taps a spoon in time with the coffee machine.","紫衣客人用勺子跟着咖啡机的声音打拍子。"],
  "open":[
   ["I like that beat. Do you play music?","节奏真好听。你会乐器吗？",
    "Piano! I'm Miles. I need a beat for a new piece. Any ideas?","会钢琴！我叫 Miles。新曲子还差个节奏，有想法吗？"],
   ["Are you writing a song?","你在写歌吗？",
    "Sort of! I'm Miles. I'm looking for a sound to start a piano piece.","算是吧！我叫 Miles。想找个声音给钢琴曲开头。"]],
  "again":["Hey, you're back! What sound should I start my piece with?","你回来啦！我该用什么声音给新曲子开头？"],
  "pick":[
   ["Try the clink of a coffee cup.","试试咖啡杯的叮当声。",
    "Yes! A little clink, then a pause, like someone's about to speak.","好啊！轻轻一响，停一下，像有人正要开口。",
    "I tried your cup idea. Now the piece sounds like two friends talking!","我试了你说的杯子声。现在曲子听起来像两个朋友在聊天！"],
   ["How about rain on the window?","雨打窗户的声音怎么样？",
    "Soft at first, then faster and louder. I can hear it already.","先轻轻的，再越来越快、越来越响。我已经能想象出来了。",
    "Remember your rain idea? My sister heard it and went to shut the window!","记得你提的雨声吗？我妹妹听着听着就去关窗了！"]],
  "talk":[
   ["What will you call the piece?","你要给曲子取什么名字？",
    "Maybe 'One More Cup'. I never want to leave when I sit down here.","也许叫《再来一杯》。一在这里坐下，我就舍不得走。"],
   ["Do you get nervous on stage?","你上台会紧张吗？",
    "Every time. I look for one friendly face and play just for them.","每次都紧张。我会找一张和善的面孔，只弹给那个人听。"],
   ["Who taught you to play?","谁教你弹琴的？",
    "My grandma. We shared a tiny piano bench until I got too tall.","我奶奶。以前我们挤在一张小琴凳上，后来我就长得太高了。"]]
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
