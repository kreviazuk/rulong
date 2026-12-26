extends RefCounted

const Lines=preload("res://scripts/features/friend_lines.gd")
const Cases=preload("res://scripts/features/friend_cases.gd")

# When the last activity was a favorite, each friend has their own follow-up.
# The placeholder recalls the last outing, never the new choice on the table.
const PERSONAL={
 1:[2, # Mia
  ["I drew our %s in miniature. Want to see tiny paintings at the museum?","I drew our %s in miniature. Want to see tiny paintings at the museum?"],
  ["I liked leaning in together to spot all those tiny details.","Liked · leaning · details"]],
 2:[0, # Arthur
  ["Our %s look great next to my mint. Want to catch up at the diner?","Our %s look great next to my mint. Want to catch up at the diner?"],
  ["It felt like sharing a meal at home. I'll save you some mint!","Felt · sharing · mint"]],
 3:[0, # Kai
  ["A duck in the painting of the %s? Can we settle this at the diner?","A duck in the painting of the %s? Can we settle this at the diner?"],
  ["Thanks for playing along. Even my pears look like ducks to me!","Playing · along · ducks"]],
 4:[1, # Olivia
  ["I put the %s on a postcard. Shall we arrange flowers for the inn?","I put the %s on a postcard. Shall we arrange flowers for the inn?"],
  ["I'll tell our guests the story of how we picked these colors.","Tell · guests · colors"]],
 5:[1, # Louis
  ["That %s inspired my turtle buns. Shall we try flower arranging for new ideas?","That %s inspired my turtle buns. Shall we try flower arranging for new ideas?"],
  ["I can already picture those petals in dough. Thanks for the idea!","Already · picture · idea"]],
 6:[2, # Chloe
  ["Our %s fit like puzzle pieces. Want to look for patterns at the museum?","Our %s fit like puzzle pieces. Want to look for patterns at the museum?"],
  ["I forgot all about the busy waiting room. Thanks for the quiet break.","Forgot · busy · break"]],
 7:[2, # Emma
  ["My sock puppets miss our %s! Help me find a backdrop at the museum?","My sock puppets miss our %s! Help me find a backdrop at the museum?"],
  ["I can hear my class cheering already. Thanks for helping with the show!","Hear · class · show"]],
 8:[1, # Hugo
  ["That %s gave me an idea. Want to arrange flowers for my bike basket?","That %s gave me an idea. Want to arrange flowers for my bike basket?"],
  ["My old bike's going to turn heads. We make a pretty good team!","Old · bike's · team"]],
 9:[1, # Leo
  ["I drew the %s on a coin. Want to arrange flowers for the other side?","I drew the %s on a coin. Want to arrange flowers for the other side?"],
  ["I'd keep a coin with our flowers on it forever.","Keep · coin · forever"]],
 10:[0, # Rosa
  ["I found a clue in the painting of the %s. Can we talk it over at the diner?","I found a clue in the painting of the %s. Can we talk it over at the diner?"],
  ["Every mystery needs a good team. I'm glad you're on mine.","Every · mystery · mine"]],
 11:[2, # Daisy
  ["I miss the colors of our %s. Want to look for them at the museum?","I miss the colors of our %s. Want to look for them at the museum?"],
  ["You found colors I would have walked right past. Thanks for showing me!","Found · colors · showing"]],
 12:[1, # Oscar
  ["Remember that %s? Want to make a bouquet for the diner's big table?","Remember that %s? Want to make a bouquet for the diner's big table?"],
  ["Our flowers will give everyone at the table something to talk about!","Flowers · give · talk"]],
 13:[0, # June
  ["I drew the %s on an envelope. Want to see my little map over a meal?","I drew the %s on an envelope. Want to see my little map over a meal?"],
  ["I put our table on the map, right where we sat!","Put · table · sat"]],
 14:[0, # Eli
  ["What's beyond the %s? Want to make up a story about it at the diner?","What's beyond the %s? Want to make up a story about it at the diner?"],
  ["I'm keeping our ending for my next museum tour. It made me smile.","Keeping · ending · smile"]],
 15:[2, # Ben
  ["I drew our %s beside my train tickets. Up for a trip to the museum?","I drew our %s beside my train tickets. Up for a trip to the museum?"],
  ["That's another page for my scrapbook. Thanks for coming along!","That's · another · along"]],
 17:[0, # Frank
  ["I found a shell to match our %s. Can I show you over a meal?","I found a shell to match our %s. Can I show you over a meal?"],
  ["Even in a busy diner, we could hear the sea in that shell.","Even · busy · shell"]],
 18:[1, # Ivy
  ["I ran past the diner where we had that %s. Want to make a bouquet together?","I ran past the diner where we had that %s. Want to make a bouquet together?"],
  ["It's fun slowing down with a friend for a change. Thanks for joining me!","Fun · slowing · joining"]],
 19:[2, # Noah
  ["I tapped out a beat over that %s. Want to find rhythms in art at the museum?","I tapped out a beat over that %s. Want to find rhythms in art at the museum?"],
  ["I never knew a quiet room could sound like music. Thanks for listening!","Never · knew · listening"]],
 20:[2, # Lily
  ["Our %s inspired my painting. Come see it at the museum?","Our %s inspired my painting. Come see it at the museum?"],
  ["I'm glad you recognized our bouquet's %s in my painting!","I'm glad you recognized our bouquet's %s in my painting!"]]
}

# The colors belong to the petals and bow of the previous bouquet.
const LILY=[
 [["white daisies and blue bow","white daisies and blue bow"],["white and blue","white and blue"]],
 [["yellow sunflowers and gold bow","yellow sunflowers and gold bow"],["yellow and gold","yellow and gold"]],
 [["pink tulips and red bow","pink tulips and red bow"],["pink and red","pink and red"]]
]

# Otherwise the friend suggests their favorite. Rows are the previous activity,
# keys are the destination, and each pair holds an invitation and a thank-you.
const GENERAL=[
 {
  1:[["I enjoyed our chat over that %s. Want to make a bouquet together?","I enjoyed our chat over that %s. Want to make a bouquet together?"],
     ["Thanks for helping me pick the colors. We did well together!","Helping · pick · together"]],
  2:[["That %s was good, but the stories were even better. Museum trip?","That %s was good, but the stories were even better. Museum trip?"],
     ["I liked finding stories in the paintings with you.","Liked · finding · paintings"]]
 },
 {
  0:[["Remember our %s? I'd like to catch up over a meal. Join me?","Remember our %s? I'd like to catch up over a meal. Join me?"],
     ["A good meal and a good friend. Thanks for coming!","Good · meal · coming"]],
  2:[["Our %s had such lovely colors. Want to see some art at the museum?","Our %s had such lovely colors. Want to see some art at the museum?"],
     ["I enjoyed seeing which colors caught your eye.","Enjoyed · seeing · eye"]]
 },
 {
  0:[["I keep thinking about the %s we framed. Want to chat at the diner?","I keep thinking about the %s we framed. Want to chat at the diner?"],
     ["I could talk about art with you for hours. Thanks for the company!","Talk · art · company"]],
  1:[["Remember the painting of the %s? Shall we try arranging flowers?","Remember the painting of the %s? Shall we try arranging flowers?"],
     ["Picking flowers with you was like painting with real petals.","Picking · flowers · petals"]]
 }
]

static func _id(value)->bool:
 return (value is int or value is float) and is_finite(value) and value>=0 and value<=20 and value==int(value)

static func next_kind(who,previous)->int:
 if not _id(who) or not PERSONAL.has(int(who)) or not _id(previous) or previous>2:return -1
 var favorite=Lines.favorite(who)
 return PERSONAL[int(who)][0] if favorite==previous else favorite

static func _line(who,previous,index,part)->Array:
 var dest=next_kind(who,previous)
 if dest<0 or not _id(index) or index>2:return []
 var id=int(who)
 var kind=int(previous)
 var personal=kind==Lines.favorite(id)
 var lines=PERSONAL[id][part+1] if personal else GENERAL[kind][dest][part]
 var detail
 if id==20 and personal:detail=LILY[int(index)][part]
 elif part==0:
  var scene=Cases.get_case(kind,int(index))
  detail=Cases.OPTIONS[kind][0][scene.goal[0]]
 else:return lines
 return [lines[0]%detail[0].to_lower(),lines[1]%detail[1]]

static func invite(who,previous,index)->Array:
 return _line(who,previous,index,0)

static func reply(who,previous,index)->Array:
 return _line(who,previous,index,1)
