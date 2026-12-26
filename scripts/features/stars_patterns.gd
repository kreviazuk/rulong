extends RefCounted

# Local shapes imagined by the campers. IDs are shared by the journal and
# the two island charts. The last star closes the smaller outlines in LINKS.
const NAMES=[["Kite","Kite"],["Teacup","Teacup"],["Tulip","Tulip"],
 ["Sailboat","Sailboat"],["Whale","Whale"],["Lighthouse","Lighthouse"]]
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
const DIRECTIONS=[["right","Right"],["down and right","Down-right"],["down","Down"],["down and left","Down-left"],
 ["left","Left"],["up and left","Up-left"],["up","Up"],["up and right","Up-right"]]
const COLORS=[["gold","gold"],["blue","blue"],["pink","pink"],["white","white"],["green","green"]]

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
 if step==0:return ["Start with the gold star.","Find the gold star first."]
 var path=PATHS[id]
 var d=DIRECTIONS[direction(path[step]-path[step-1])]
 var color=COLORS[tones[step]]
 return ["Go %s to the %s star."%[d[0],color[0]],"%s → %s star"%[d[1],color[1]]]

# Each friend tells their own short memory under either sky.
const TALES={
 1:["I drew stars in Dad's coffee. He drank the moon first.","I drew stars in Dad's coffee. He drank the moon first."],
 2:["We used to race home before the first star came out.","As kids, we raced home before the first star came out."],
 3:["I sold my last peach for a lesson in stargazing.","I traded my last peach for a lesson in stargazing."],
 4:["A guest once booked a room just to watch the moon.","A guest booked a room just to see the moon."],
 5:["I shared warm bread with the night watchman.","I shared a warm loaf with the night guard."],
 6:["On night shifts, one star kept me company till dawn.","One star kept me company all night at work."],
 7:["My class cheered for a shooting star. It was a plane!","My class cheered for a shooting star. It was a plane!"],
 8:["We fixed a flat tire by moonlight and rode home.","We fixed a tire by moonlight and rode home."],
 9:["I saved up for a telescope in a little glass jar.","I kept coins in a little jar to buy a telescope."],
 10:["My cat used to chase moonlight across the rug.","My cat chased patches of moonlight across the rug."],
 11:["One summer night I sorted lilies by scent alone.","One summer night I sorted lilies by scent alone."],
 12:["We ate on the roof when the lights went out.","The power went out, so we ate on the roof."],
 13:["I mailed my first star map to a friend far away.","I sent my first star chart to a faraway friend."],
 14:["I once painted a whole night sky with a toothbrush.","I painted the whole night sky with a toothbrush."],
 15:["I took the last train just to see these lights.","I took the last bus just to see these lights."],
 17:["That lighthouse felt like someone waving me home.","That lighthouse felt like a wave calling me home."],
 18:["My first night run ended with a meteor shower.","My first night run ended in a meteor shower."],
 19:["I recorded the night sky. All I got was crickets!","I recorded the night sky. All I got was crickets!"],
 20:["I spilled silver paint, and suddenly I had stars.","I spilled silver paint and suddenly I had stars."]}
