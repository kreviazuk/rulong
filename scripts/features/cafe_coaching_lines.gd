extends RefCounted

# The note recalls the actual ticket. Mia plays a new customer in the drill.
# Index zero is the best response before the choices are shuffled.
const LESSONS={
 "Sam":{
  "note":"想把拿铁和蓝莓松饼都打包。",
  "ask":"Could I get a mocha and a croissant to go?",
  "cn":"可以给我打包一杯摩卡和一个牛角包吗？",
  "answers":[
   ["Sure. I'll pack both for you.","好的，两样都给您打包。"],
   ["I'll bring both to your table.","两样我都给您送到桌上。"],
   ["Just the croissant to go, then?","那就只打包牛角包，对吗？"]
  ],
  "tip":"to go 指外带，这里饮品和点心都要打包。"
 },
 "Lena":{
  "note":"点了一块草莓蛋糕，要了两把叉子。",
  "ask":"We're sharing a muffin. Could we get two plates?",
  "cn":"我们分着吃一个松饼，能给我们两个盘子吗？",
  "answers":[
   ["Of course. I'll get you two plates.","当然，我给您拿两个盘子。"],
   ["Sure. Two muffins on one plate.","好的，两个松饼放一个盘子里。"],
   ["One plate and two forks, coming right up.","一个盘子和两把叉子，马上来。"]
  ],
  "tip":"two 修饰的是 plates，松饼只要一个。"
 },
 "Dev":{
  "note":"想在店里喝冷萃、吃牛角包。",
  "ask":"The tea is for here, but can I take the cookie to go?",
  "cn":"茶在这儿喝，曲奇能打包带走吗？",
  "answers":[
   ["Sure. I'll put just the cookie in a bag.","好的，我只把曲奇装袋。"],
   ["I'll pack the tea and the cookie together.","我把茶和曲奇一起打包。"],
   ["Tea to go and the cookie for here, right?","茶外带，曲奇在这儿吃，对吗？"]
  ],
  "tip":"for here 指堂食，只有曲奇要外带。"
 },
 "Kim":{
  "note":"把咖啡换成了摩卡，曲奇照旧。",
  "ask":"Can I switch my tea to a latte and keep the muffin?",
  "cn":"茶能换成拿铁吗？松饼还要。",
  "answers":[
   ["A latte and the same muffin. Got it.","一杯拿铁，松饼照旧。明白了。"],
   ["I'll add a latte to your tea and muffin.","除了茶和松饼，我再加杯拿铁。"],
   ["I'll swap the muffin for a latte.","我把松饼换成拿铁。"]
  ],
  "tip":"switch 是换，keep 表示松饼不变。"
 },
 "Robin":{
  "note":"把牛角包换成了肉桂卷，茶没变。",
  "ask":"A cookie instead of the cake, please. Same coffee.",
  "cn":"请把蛋糕换成曲奇，咖啡照旧。",
  "answers":[
   ["Coffee and a cookie, then.","那就咖啡配曲奇。"],
   ["Coffee and cake. No cookie.","咖啡配蛋糕，不要曲奇。"],
   ["I'll add a cookie to the coffee and cake.","咖啡和蛋糕之外，再加块曲奇。"]
  ],
  "tip":"instead of 后面是被换掉的蛋糕。"
 },
 "Ava":{
  "note":"改喝卡布奇诺，草莓蛋糕还要。",
  "ask":"Make that a tea, not a mocha. I'd still like the roll.",
  "cn":"摩卡改成茶吧，肉桂卷还要。",
  "answers":[
   ["One tea and a cinnamon roll. Got it.","一杯茶和一个肉桂卷。明白了。"],
   ["One tea. I'll take the roll off.","一杯茶，我把肉桂卷取消。"],
   ["I'll add a tea to your mocha and roll.","摩卡和肉桂卷之外，再加杯茶。"]
  ],
  "tip":"Make that 引出新选择，still 表示仍然要。"
 },
 "Iris":{
  "note":"拿到了美式，还缺一个蓝莓松饼。",
  "ask":"I got my cake, but the tea I paid for is missing.",
  "cn":"蛋糕拿到了，可我付过钱的茶还没拿到。",
  "answers":[
   ["Sorry about that. I'll get your tea now.","抱歉，我这就给您补上茶。"],
   ["Sorry. I'll bring another slice of cake.","抱歉，我再给您送一块蛋糕。"],
   ["Would you like to buy a tea, too?","您还想再买一杯茶吗？"]
  ],
  "tip":"paid for 表示已付款，补上漏掉的茶就好。"
 },
 "Jules":{
  "note":"点了冷萃却拿到拿铁，肉桂卷没错。",
  "ask":"The cake is right, but I ordered a latte, not tea.",
  "cn":"蛋糕没错，可我点的是拿铁，怎么拿到了茶？",
  "answers":[
   ["I'm sorry. I'll replace the tea with a latte.","抱歉，我把茶换成拿铁。"],
   ["Sorry. I'll get you a fresh cup of tea.","抱歉，我给您重新泡杯茶。"],
   ["I'll swap the cake for a latte.","我给您把蛋糕换成拿铁。"]
  ],
  "tip":"顾客点的是拿铁，只换饮品，蛋糕保留。"
 },
 "Max":{
  "note":"点了牛角包却拿到蛋糕，饮品没错。",
  "ask":"I got a muffin instead of a cookie. The latte is fine.",
  "cn":"我点的是曲奇，拿到的却是松饼。拿铁没问题。",
  "answers":[
   ["Sorry. I'll bring the cookie right over.","抱歉，马上给您送来曲奇。"],
   ["Sorry. I'll make you another latte.","抱歉，我给您再做一杯拿铁。"],
   ["I'll bring a fresh muffin right away.","我马上给您换个新松饼。"]
  ],
  "tip":"got 说的是拿到的松饼，顾客原本要曲奇。"
 }
}
