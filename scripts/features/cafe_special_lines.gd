extends RefCounted

const Lab=preload("res://scripts/features/cafe_lab.gd")
# The same guest, pastry and extra request still count for Mia's first skill.
const ORDERS={
 "Sam":["An %s and a blueberry muffin to go, please.","一杯%s和一个蓝莓松饼，打包带走。","要把%s和松饼打包。"],
 "Lena":["An %s and strawberry cake. Two forks, please.","一杯%s和草莓蛋糕，请给两把叉子。","点了%s和蛋糕，要两把叉子。"],
 "Dev":["An %s and a croissant, please. For here.","一杯%s和一个牛角包，在店里吃。","在店里喝%s、吃牛角包。"]
}
const TASTING=[
 [["That hint of maple tastes like autumn!","淡淡的枫糖味，喝起来像秋天！"],["Thanks for checking. One pump is just right!","谢谢你帮我确认。一泵刚刚好！"]],
 [["That bright orange kick wakes me right up!","这股清新的橙香让我一下就清醒了！"],["Thanks! I like this cold brew with less ice.","谢谢！这款冷萃我喜欢少冰的。"]],
 [["This peach tea tastes just like summer!","这杯蜜桃茶喝起来就像夏天！"],["Thanks! The extra ice makes it so refreshing.","谢谢！多加点冰，喝起来真清爽。"]],
 [["I love how fresh the mint tastes in this mocha!","我喜欢这杯摩卡里清新的薄荷味！"],["Thanks! Now I can really taste the mint.","谢谢！这下能喝出薄荷味了。"]]
]

static func feedback(index,issue):
 return TASTING[int(index)][0 if issue=="" else 1]

static func ticket(original,index):
 var order=original.duplicate(true)
 var text=ORDERS[order.guest]
 order.special=index
 order.en=text[0]%Lab.NAMES[index].to_lower()
 order.zh=text[1]%Lab.TITLES[index]
 order.goal[0]=Lab.BASES[index]
 if order.guest=="Dev":order.say[2]=["Would you like two drinks instead?","换成两杯饮品好吗？"]
 if order.guest=="Lena":order.say[2]=["One fork and two drinks, right?","一把叉子、两杯饮品，对吗？"]
 return order

static func note(guest,index):return ORDERS[guest][2]%Lab.TITLES[index]
