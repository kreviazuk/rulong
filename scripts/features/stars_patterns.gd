extends RefCounted

# Local shapes imagined by the campers. IDs are shared by the journal and
# the two island charts. The last star closes the smaller outlines in LINKS.
const NAMES=[["Kite","风筝"],["Teacup","茶杯"],["Tulip","郁金香"],
 ["Sailboat","帆船"],["Whale","鲸鱼"],["Lighthouse","灯塔"]]
const PATHS=[
 [Vector2(125,322),Vector2(200,272),Vector2(294,288),Vector2(306,146),Vector2(456,83),Vector2(502,219)],
 [Vector2(157,126),Vector2(210,292),Vector2(385,292),Vector2(440,126),Vector2(534,147),Vector2(505,231),Vector2(409,221)],
 [Vector2(338,337),Vector2(338,259),Vector2(224,204),Vector2(209,87),Vector2(286,149),Vector2(338,78),Vector2(392,149),Vector2(472,87),Vector2(451,204)],
 [Vector2(136,258),Vector2(212,329),Vector2(453,329),Vector2(540,258),Vector2(336,258),Vector2(336,79),Vector2(165,202)],
 [Vector2(109,149),Vector2(186,211),Vector2(285,141),Vector2(441,141),Vector2(539,221),Vector2(457,297),Vector2(291,304),Vector2(188,271),Vector2(109,321)],
 [Vector2(239,327),Vector2(430,327),Vector2(393,200),Vector2(455,200),Vector2(455,139),Vector2(333,76),Vector2(211,139),Vector2(211,200),Vector2(276,200)]]
const LINKS=[[[5,2]],[[0,3]],[[8,1]],[[4,0]],[],[[8,0],[4,6],[2,8]]]
const OTHER=[
 [Vector2(157,132),Vector2(381,340),Vector2(564,107)],
 [Vector2(309,192),Vector2(110,233),Vector2(562,319)],
 [Vector2(116,234),Vector2(528,282),Vector2(553,150)],
 [Vector2(118,107),Vector2(486,134),Vector2(592,190)],
 [Vector2(238,78),Vector2(561,122),Vector2(394,224)],
 [Vector2(107,280),Vector2(560,139),Vector2(489,296)]]
const DIRECTIONS=[["right","向右"],["down and right","向右下"],["down","向下"],["down and left","向左下"],
 ["left","向左"],["up and left","向左上"],["up","向上"],["up and right","向右上"]]
const COLORS=[["gold","金色"],["blue","蓝色"],["pink","粉色"],["white","白色"],["green","绿色"]]

static func sentence(id):
 return "I can see a %s in the stars."%NAMES[id][0].to_lower()

static func direction(delta):
 return posmod(roundi(delta.angle()*4./PI),8)

# Avoid ambiguous clues, including the three bright stars outside each path.
# Stars already connected are no longer candidates.
static func palette(id):
 var path=PATHS[id]
 var all=path+OTHER[id]
 var tones=[0]
 for j in range(1,all.size()):
  var allowed=[1,2,3]
  for i in range(1,mini(path.size(),j)):
   var at=path[i-1]
   if direction(all[j]-at)==direction(path[i]-at):allowed.erase(tones[i])
  tones.append(allowed[(id+j)%allowed.size()] if not allowed.is_empty() else 4)
 return tones

static func clue(id,step,tones):
 if step==0:return ["Start with the gold star.","从金色的星星开始。"]
 var path=PATHS[id]
 var d=DIRECTIONS[direction(path[step]-path[step-1])]
 var color=COLORS[tones[step]]
 return ["Go %s to the %s star."%[d[0],color[0]],"%s连到%s的星星。"%[d[1],color[1]]]

# Each friend tells their own short memory under either sky.
const TALES={
 1:["I drew stars in Dad's coffee. He drank the moon first.","我在爸爸的咖啡上画了星星。他先把月亮喝掉了。"],
 2:["We used to race home before the first star came out.","小时候，我们总抢在第一颗星出现前跑回家。"],
 3:["I sold my last peach for a lesson in stargazing.","我用最后一颗桃子，换来了一堂观星课。"],
 4:["A guest once booked a room just to watch the moon.","有位客人订了房间，就为了看月亮。"],
 5:["I shared warm bread with the night watchman.","那晚，我和守夜人分了一块热面包。"],
 6:["On night shifts, one star kept me company till dawn.","值夜班时，有一颗星总陪着我到天亮。"],
 7:["My class cheered for a shooting star. It was a plane!","全班都为一颗流星欢呼。结果是架飞机！"],
 8:["We fixed a flat tire by moonlight and rode home.","我们借着月光补好车胎，骑车回家了。"],
 9:["I saved up for a telescope in a little glass jar.","为了买望远镜，我把零钱攒在一个小玻璃罐里。"],
 10:["My cat used to chase moonlight across the rug.","我家猫以前总追着地毯上的月光跑。"],
 11:["One summer night I sorted lilies by scent alone.","一个夏夜，我只靠花香就分好了百合。"],
 12:["We ate on the roof when the lights went out.","那次停电，我们就到屋顶上吃晚饭。"],
 13:["I mailed my first star map to a friend far away.","我把第一张星图寄给了远方的朋友。"],
 14:["I once painted a whole night sky with a toothbrush.","我曾用一把牙刷画出整片夜空。"],
 15:["I took the last train just to see these lights.","那天我坐上末班车，只为来看这片灯火。"],
 17:["That lighthouse felt like someone waving me home.","那座灯塔像是有人在朝我招手，唤我回家。"],
 18:["My first night run ended with a meteor shower.","第一次夜跑结束时，我看到了一场流星雨。"],
 19:["I recorded the night sky. All I got was crickets!","我给夜空录了音，录到的全是蟋蟀声！"],
 20:["I spilled silver paint, and suddenly I had stars.","我打翻了银色颜料，画里一下就有了星星。"]}
