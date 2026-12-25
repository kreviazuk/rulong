extends RefCounted

# Stable case keys are saved in the shift record. Shuffle replies only for display.
const CASES={
 "arrival":{
  "ask":"Hi, I have no reservation. Any rooms available tonight?",
  "cn":"你好，我没预订，今晚还有空房吗？",
  "answers":[
   ["Welcome! Let me check tonight's availability for you.","欢迎光临！我马上帮您查今晚的空房。"],
   ["Breakfast is served in the lobby every morning.","每天早上大堂都会供应早餐。"],
   ["No, you must book online before walking in here.","不行，进店前必须先在网上预订。"]
  ],
  "tip":"availability 在这里指今晚还有没有空房。"
 },
 "early":{
  "ask":"I arrived early. Could I store my bags here for now?",
  "cn":"我提前到了，可以先在这里寄存行李吗？",
  "answers":[
   ["Of course! We can hold your bags safely until check-in.","当然可以！入住前我们帮您妥善寄存行李。"],
   ["The Wi-Fi password is printed on your key card sleeve.","无线网密码印在您的房卡套上。"],
   ["Sorry, just leave them outside by the front door.","抱歉，您直接把行李放正门外面吧。"]
  ],
  "tip":"hold your bags 表示暂时替客人保管行李。"
 },
 "checkin":{
  "ask":"I have a reservation. What ID do I need to check in?",
  "cn":"我有预订，办理入住需要什么证件？",
  "answers":[
   ["Just a valid photo ID, like a passport or driver's license.","有效带照证件即可，比如护照或驾照。"],
   ["Check-out time is noon tomorrow at the front desk.","退房时间是明天中午，在前台办理。"],
   ["We don't check IDs here, so you can head straight up.","这里不查证件，您直接上楼就行。"]
  ],
  "tip":"photo ID 指带照片的身份证件，如护照或驾照。"
 },
 "twin":{
  "ask":"Could we switch from a double to twin beds and keep the view?",
  "cn":"我能把大床改成双床，并保留景观吗？",
  "answers":[
   ["Let me check for a twin room with the same view.","我查查有没有景观一样的双床房。"],
   ["The laundry room is right down the hall to your left.","洗衣房就在走廊尽头您的左手边。"],
   ["No problem, I'll switch you to a room without a view.","没问题，我给您换成无景观房。"]
  ],
  "tip":"twin beds 指两张单人床，景观保持不变。"
 },
 "double":{
  "ask":"Can we switch our twin room to a double and keep the view?",
  "cn":"我们能把双床房改成大床，并保留景观吗？",
  "answers":[
   ["I'll look for a double room with the same view.","我帮您找一间景观一样的大床房。"],
   ["Fresh towels are available anytime at the front desk.","前台随时都可以领取干净毛巾。"],
   ["Just push the two twin beds together yourself tonight.","您今晚自己把两张单人床并起来吧。"]
  ],
  "tip":"a double 指一间大床房，景观保持不变。"
 },
 "extend":{
  "ask":"Can I extend my stay one more night in the same room type?",
  "cn":"我可以保留原房型，在原预订上续住一晚吗？",
  "answers":[
   ["I'll check availability for one more night.","我帮您查一下能不能多住一晚。"],
   ["The shared kitchen closes late every evening.","公共厨房每天深夜关闭。"],
   ["Sure, I'll cancel your reservation right away for you.","好的，我马上帮您取消原来的预订。"]
  ],
  "tip":"one more night 是在原来的基础上多住一晚。"
 },
 "noise":{
  "ask":"My street-facing room is too loud. Can I get a quieter one?",
  "cn":"我临街的房间太吵了，能换间安静点的吗？",
  "answers":[
   ["I'm sorry. I'll find a quieter room of the same type.","很抱歉，我来找间安静些的同类房。"],
   ["There is a great coffee shop right around the corner.","拐角处就有一家很棒的咖啡馆。"],
   ["Sorry, we'll upgrade you to a suite and refund tonight.","抱歉，我们给您免费升套房并退今晚房费。"]
  ],
  "tip":"quieter 要更安静。先致歉，再找同类空房。"
 },
 "ac":{
  "ask":"The AC in my room isn't working. Could I change rooms?",
  "cn":"我房间的空调坏了，能换一间房吗？",
  "answers":[
   ["I'm very sorry! I'll help switch you to a similar room.","非常抱歉！我马上帮您换到同类房。"],
   ["There's free parking behind the inn.","旅舍后面可以免费停车。"],
   ["Just open the window. We can't help with that.","您开窗吧，这事我们帮不了忙。"]
  ],
  "tip":"AC 指空调。先致歉，再提出换房方案。"
 },
 "leak":{
  "ask":"There's a leak in the bathroom. Could I change rooms?",
  "cn":"我房间的浴室漏水了，能换一间房吗？",
  "answers":[
   ["So sorry about that! I'll help move you to a similar room.","太抱歉了！我马上帮您换到同类房。"],
   ["The airport shuttle leaves from the main gate every hour.","机场班车每小时从正门发车。"],
   ["Sorry, I'll refund your whole stay and upgrade you for free.","抱歉，我为您全额退款并免费升级房间。"]
  ],
  "tip":"a leak 在这里指漏水。先道歉，再协助换房。"
 },
}
