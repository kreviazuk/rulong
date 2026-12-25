extends RefCounted

# Stable furniture ID -> example, translation, first-person clue.
const LINES={
 "pot":["Put the lid on the soup pot.","把炖锅的盖子盖上。","I hold a big batch of stew under my lid."],
 "pan":["Crack an egg into the frying pan.","往煎锅里打个鸡蛋。","I have a long handle and a sizzling egg."],
 "kettle":["I'll put the kettle on for tea.","我来烧壶水泡茶。","I boil water and pour it through my spout."],
 "toaster":["Pop two slices of bread in the toaster.","把两片面包放进烤面包机。","I pop your bread up when it's golden."],
 "coffee":["Fill the coffee maker with water.","给咖啡机加水。","I brew a hot drink from ground beans."],
 "blender":["Let's make a smoothie in the blender.","我们用搅拌机做杯果昔吧。","I use spinning blades to mix fruit and milk."],
 "rice":["The rice cooker is keeping dinner warm.","电饭锅正给晚饭保温。","I steam grains and keep them warm."],
 "oven":["Take the muffins out of the oven.","把松饼从烤箱里拿出来。","I bake cakes behind a glass door."],
 "board":["Chop the tomatoes on the cutting board.","在砧板上把番茄切碎。","I protect the counter when you chop food."],

 "sofa":["There's room for all three of us on the sofa.","沙发上坐得下我们三个人。","I have three soft seats in a row."],
 "armchair":["I love to curl up in this armchair.","我喜欢蜷在这把扶手椅里。","I'm a cozy padded seat for just one."],
 "table":["Set your mug on the coffee table.","把你的杯子放在茶几上。","I'm low and hold a mug and a magazine."],
 "rug":["Let's roll out the rug.","我们把地毯铺开吧。","I lie flat and keep your feet warm."],
 "lamp":["Could you switch on the floor lamp?","能把落地灯打开吗？","I stand tall and light up a dark corner."],
 "tv":["What's on TV tonight?","今晚电视上有什么节目？","I show you cartoons and the evening news."],
 "tank":["The fish tank needs fresh water.","鱼缸该换水了。","I have glass walls and tiny swimmers."],
 "kitty":["Hug the cat cushion while we read.","我们读书时，你抱着猫咪抱枕吧。","I'm soft with whiskers, but I can't meow."],
 "plant":["Does this houseplant need more sun?","这盆绿植需要多晒点太阳吗？","I grow new leaves when you care for me."],

 "bed":["Let's put clean sheets on the bed.","我们给床换上干净的床单吧。","I have pillows and a blanket for sleeping."],
 "stand":["Leave my glasses on the nightstand.","把我的眼镜放在床头柜上。","I hold a little light beside your bed."],
 "wardrobe":["Hang your coat in the wardrobe.","把外套挂进衣柜。","I keep coats on hangers behind two doors."],
 "dresser":["I brush my hair at the dresser.","我在梳妆台前梳头。","I have a mirror and drawers for your comb."],
 "bear":["My teddy bear needs a hug.","我的玩具熊需要一个拥抱。","I'm a furry toy with two round ears."],
 "chair":["Pull up a chair and sit with me.","搬把椅子过来，和我一起坐吧。","I have a back and slide under a desk."],
 "desk":["I do my homework at this desk.","我在这张书桌上写作业。","I hold an open notebook and a study light."],
 "bookshelf":["Put the storybook back on the bookshelf.","把故事书放回书架上。","I keep four rows of novels in order."],
 "cart":["Roll the book cart over here, please.","请把小书车推过来。","I carry your favorite stories on wheels."],

 "canvas":["Set the canvas on the easel.","把画布放到画架上。","I hold your painting up as you work."],
 "globe":["Can you find Japan on the globe?","你能在地球仪上找到日本吗？","I'm a round map you can spin."],
 "piano":["I practice the piano after school.","我放学后练钢琴。","I make music with black and white keys."],
 "computer":["I write code at my computer desk.","我在电脑桌前写代码。","I hold a monitor and a keyboard."],
 "runner":["I walk on the treadmill on rainy days.","下雨天我在跑步机上走路。","I let you run indoors without moving ahead."],
 "bath":["Fill the bathtub with warm water.","往浴缸里放满温水。","I let you soak in warm water and bubbles."],
 "toilet":["Please flush the toilet when you're done.","用完马桶后请冲水。","I have a seat and a bowl that you flush."],
 "maple_fox":["I won this Maple fox plush at the arcade.","我在游戏厅赢了这只枫叶小狐。","I'm a cuddly prize with two pointy ears."]}
