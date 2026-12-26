extends RefCounted

# Friend IDs and path order are part of the story record. In both paths the
# friend has a way forward. Path 0 offers support, path 1 suggests a new idea.
const STORIES={
 1:{ # Mia
  "title":"A Tiny Gift Tag","place":10,
  "ask":["I drew a whole garden on this tiny gift tag. Is it too crowded?","Drew · whole · crowded"],
  "paths":[
   {"say":["I like the little daisies. Can I watch you draw?","Little · daisies · draw"],
    "reply":["Pull up a chair. I draw each petal with a single stroke.","Pull · chair · stroke"],
    "after":["A shopper found the daisy I hid on the back and asked for six more tags!","Shopper · found · tags"],
    "token":["Daisy gift tag","Daisy gift tag"]},
   {"say":["How about a single leaf stamp in the corner?","Single · leaf · corner"],
    "reply":["That would leave room for a message. I'll try a mint leaf.","Leave · room · leaf"],
    "after":["A shopper borrowed my leaf stamp to make a trail all the way across the tag!","Shopper · borrowed · tag"],
    "token":["Leaf stamp","Leaf stamp"]}
  ]},
 2:{ # Arthur
  "title":"Crowded Sill","place":10,
  "ask":["My mint has taken over the windowsill. I hate to throw any of it away.","Mint · taken · away"],
  "paths":[
   {"say":["I'd be happy to give one a home.","Happy · give · home"],
    "reply":["Pick a pot! That little one already has two new leaves.","Pick · pot · leaves"],
    "after":["My neighbors saw the pot I set aside for you. Three more plants found homes!","Neighbors · saw · homes"],
    "token":["Mint pot","Mint pot"]},
   {"say":["Why not bag the spare leaves for the market?","Why · not · market"],
    "reply":["I have some paper bags. I'll draw a green leaf on each one.","Paper · bags · each"],
    "after":["I traded two bags of mint for basil seeds. Now I need another windowsill!","Traded · bags · windowsill"],
    "token":["Leaf-print bag","Leaf-print bag"]}
  ]},
 3:{ # Kai
  "title":"Who Does That Pear Look Like?","place":2,
  "ask":["I made a duck out of a pear for my stall. Everyone thinks it's a potato!","Made · duck · potato"],
  "paths":[
   {"say":["I can see the duck! I'll help you show it off.","See · duck · off"],
    "reply":["You'll have to do the quacking. I'll be laughing too hard.","You'll · quacking · hard"],
    "after":["We got a whole row of pear ducks. People kept bringing me pears with long necks!","Got · whole · necks"],
    "token":["Pear duck","Pear duck"]},
   {"say":["Try giving an apple long ears to make a rabbit.","Try · giving · rabbit"],
    "reply":["I could leave the red peel on the ears so they stand out.","Leave · red · out"],
    "after":["My apple rabbit got a name! The other stall owners voted for Pip.","Apple · rabbit · pip"],
    "token":["Apple rabbit","Apple rabbit"]}
  ]},
 4:{ # Olivia
  "title":"A Blank Back","place":3,
  "ask":["My favorite postcard has a blank back. I'm starting to forget that trip.","Favorite · postcard · trip"],
  "paths":[
   {"say":["Tell me what you remember. I'm all ears.","Tell · remember · ears"],
    "reply":["There's a lighthouse on the front. Oh, I remember the foghorn!","There's · lighthouse · foghorn"],
    "after":["I wrote down the sound of that foghorn. A guest knew the harbor from that alone!","Wrote · down · alone"],
    "token":["Lighthouse postcard","Lighthouse postcard"]},
   {"say":["Could you mail it to someone who was there?","Mail · someone · who"],
    "reply":["I still write to the innkeeper. I'll use my best blue envelope.","Still · write · envelope"],
    "after":["The card came back with a sketch of the view from my old room!","Card · came · room"],
    "token":["Blue envelope","Blue envelope"]}
  ]},
 5:{ # Louis
  "title":"Missing Turtle Feet","place":4,
  "ask":["My turtle buns puff up so much that their feet disappear. Should I give up?","Turtle · buns · give"],
  "paths":[
   {"say":["Keep going. I'll try the next batch with you.","Keep · going · batch"],
    "reply":["Deal. Let's see if we can catch the moment the feet vanish.","Deal · see · vanish"],
    "after":["I made the legs longer. All four feet stuck out, and the buns sold out!","Made · legs · sold"],
    "token":["Turtle bun","Turtle bun"]},
   {"say":["What if you curled the dough into a snail shell?","Curled · dough · shell"],
    "reply":["A snail! That's one little creature that won't need any feet.","Snail · that's · feet"],
    "after":["My snail buns were a hit. People unrolled the shells to eat them!","Snail · buns · them"],
    "token":["Snail bun","Snail bun"]}
  ]},
 6:{ # Chloe
  "title":"One Missing Piece","place":9,
  "ask":["The library's old puzzle is missing a corner. It was my favorite part of the sky.","Library's · old · sky"],
  "paths":[
   {"say":["I'll stay and look for the missing piece with you.","Stay · look · piece"],
    "reply":["Thank you. I was about to give up on that little moon.","Give · little · moon"],
    "after":["I found the moon tucked inside a book. Someone had used it as a bookmark!","Found · moon · bookmark"],
    "token":["Moon puzzle piece","Moon puzzle piece"]},
   {"say":["How about filling the gap with a star sticker?","Filling · gap · sticker"],
    "reply":["A star would fit nicely. I could put one on a piece of card.","Star · fit · card"],
    "after":["Readers added more stars around the edge. The puzzle has its own Milky Way!","Readers · added · way"],
    "token":["Star sticker","Star sticker"]}
  ]},
 7:{ # Emma
  "title":"The Forgetful Puppet","place":6,
  "ask":["I know every line, but I freeze as soon as my sock puppet goes onstage.","Know · every · onstage"],
  "paths":[
   {"say":["I'll be your audience while you practice.","Audience · while · practice"],
    "reply":["Just one friendly face? I think I can manage that.","Friendly · face · manage"],
    "after":["My striped puppet told the whole story. The class even asked for an encore!","Striped · puppet · encore"],
    "token":["Striped sock puppet","Striped sock puppet"]},
   {"say":["Could your puppet tell the story without words?","Puppet · tell · words"],
    "reply":["I could make its red bow wiggle whenever it's excited!","Red · bow · excited"],
    "after":["The bow got a laugh every time it moved. Now the class wants to try mime.","Bow · got · mime"],
    "token":["Red bow","Red bow"]}
  ]},
 8:{ # Hugo
  "title":"The Silent Bell","place":7,
  "ask":["My old bike bell won't ring. I know it's worn out, but I miss that sound.","Old · bike · sound"],
  "paths":[
   {"say":["Let's take it apart together and have a look.","Apart · together · look"],
    "reply":["You hold the little screws. I always lose one under the bench.","Hold · little · bench"],
    "after":["One drop of oil did it! A friend heard my bell and knew it was me around the bend.","Drop · oil · bend"],
    "token":["Brass bike bell","Brass bike bell"]},
   {"say":["Why not turn the bell into a wind chime?","Why · not · chime"],
    "reply":["I could hang a few silver spoons under the bell.","Hang · few · bell"],
    "after":["The wind chime rings by the garage door. People stop to hear the spoons sing.","Wind · chime · sing"],
    "token":["Silver wind chime","Silver wind chime"]}
  ]},
 9:{ # Leo
  "title":"A Tail on a Coin","place":8,
  "ask":["The animal on this coin is almost worn away. All I can see is a tail.","Animal · coin · tail"],
  "paths":[
   {"say":["Let's go through your collection together.","Through · collection · together"],
    "reply":["Good idea. I might have another coin from the same year.","Good · idea · year"],
    "after":["I found a match! It's a flying fish. Those tiny wings were fins all along.","Found · match · along"],
    "token":["Fish coin","Fish coin"]},
   {"say":["Try making a pencil rubbing of the tail.","Try · making · tail"],
    "reply":["I'll put thin paper over it. Maybe there's a pattern I missed.","Put · thin · missed"],
    "after":["The rubbing showed a fish tail with three stripes. I drew it on my coin album!","Rubbing · showed · album"],
    "token":["Fish tail rubbing","Fish tail rubbing"]}
  ]},
 10:{ # Rosa
  "title":"Solved Too Soon","place":9,
  "ask":["My book club guessed the thief on page one. Is the key in my story too big a clue?","Book · club · clue"],
  "paths":[
   {"say":["I like the key. Read me the rest of the story.","Key · read · story"],
    "reply":["Wait till you hear what it opens. That's my favorite bit.","Wait · till · bit"],
    "after":["I kept the brass key. Nobody guessed it opened a music box full of buttons!","Kept · brass · buttons"],
    "token":["Brass key","Brass key"]},
   {"say":["What if you left a footprint instead of a key?","Left · footprint · key"],
    "reply":["A muddy print on a bookmark! Who'd put a shoe on a book?","Muddy · print · book"],
    "after":["Everyone compared shoes until the last page. The thief wore a borrowed pair!","Everyone · compared · pair"],
    "token":["Footprint bookmark","Footprint bookmark"]}
  ]},
 11:{ # Daisy
  "title":"Short Stems","place":10,
  "ask":["I cut my sunflowers too short for the tall vases. They're still so bright!","Cut · sunflowers · bright"],
  "paths":[
   {"say":["I'll help you find jars that fit them.","Help · find · them"],
    "reply":["I saved a few jam jars. Let's see how the flowers look in those.","Saved · few · those"],
    "after":["Each jar held one sunflower. Now every shop on the block has a bit of sunshine!","Each · jar · sunshine"],
    "token":["Sunflower in a jar","Sunflower in a jar"]},
   {"say":["Would those short stems work in a wreath?","Those · short · wreath"],
    "reply":["They're just long enough to tuck into a ring of leaves.","They're · long · leaves"],
    "after":["I hung the wreath in the doorway. People keep posing inside it for photos!","Hung · wreath · photos"],
    "token":["Yellow wreath","Yellow wreath"]}
  ]},
 12:{ # Oscar
  "title":"A Quiet Table","place":11,
  "ask":["People share a table at my diner, but nobody talks. I wish they'd get to know each other.","People · share · other"],
  "paths":[
   {"say":["I'll sit with them and get the conversation going.","Sit · them · going"],
    "reply":["I'll bring the soup over. You can tell them about my giant spoon.","Bring · soup · spoon"],
    "after":["Your story about my wooden spoon got two strangers swapping soup recipes!","Story · wooden · recipes"],
    "token":["Wooden soup spoon","Wooden soup spoon"]},
   {"say":["Try putting a fun question on each table.","Try · putting · table"],
    "reply":["I'll start with this one. What would you name a soup?","Start · name · soup"],
    "after":["One table voted for Foggy Bay Soup. They drew a little boat on the question card!","Table · voted · card"],
    "token":["Question card","Question card"]}
  ]},
 13:{ # June
  "title":"A Map Too Big","place":12,
  "ask":["I drew a map on an envelope for a new neighbor. There's no room for the address!","Drew · map · address"],
  "paths":[
   {"say":["Let's walk the route and pick out the landmarks.","Walk · route · landmarks"],
    "reply":["Bring a pencil. I'll let you mark the turns that stand out.","Bring · pencil · out"],
    "after":["Our neighbor found the post office just by following the two signs we drew!","Neighbor · found · drew"],
    "token":["Signpost envelope","Signpost envelope"]},
   {"say":["How about folding the map and putting it inside?","Folding · map · inside"],
    "reply":["Then I could draw the whole town, even the little side streets!","Draw · whole · streets"],
    "after":["My map came back with a shortcut drawn in. The new neighbor taught me a new route!","Map · came · route"],
    "token":["Folded map","Folded map"]}
  ]},
 14:{ # Eli
  "title":"No Hands Up","place":13,
  "ask":["I ask visitors what they see in the harbor painting, but nobody raises a hand.","Ask · visitors · hand"],
  "paths":[
   {"say":["I'll join your tour and be the first to speak.","Join · tour · speak"],
    "reply":["Tell me about the gull in the corner. I bet others missed it.","Tell · gull · missed"],
    "after":["After you pointed out the gull, a visitor spotted its shadow on a sail!","After · pointed · sail"],
    "token":["Seagull art card","Seagull art card"]},
   {"say":["Try giving everyone a paper tube to look through.","Try · giving · through"],
    "reply":["Like little telescopes! Each person could explore one small patch.","Little · telescopes · patch"],
    "after":["A visitor found a tiny flag through the tube. We spent ages guessing whose it was.","Visitor · found · whose"],
    "token":["Paper telescope","Paper telescope"]}
  ]},
 15:{ # Ben
  "title":"A Faded Ticket","place":14,
  "ask":["The first train ticket in my scrapbook is fading. Soon I won't be able to read it.","First · train · read"],
  "paths":[
   {"say":["I'll sketch the ticket while you tell me about the trip.","Sketch · ticket · trip"],
    "reply":["I had a window seat. I can still count the tunnels in my head.","Had · window · head"],
    "after":["I slipped your handwritten ticket beside mine. I can almost hear that train again.","Slipped · handwritten · again"],
    "token":["Handwritten ticket","Handwritten ticket"]},
   {"say":["Why not stamp the date beside each ticket?","Why · not · ticket"],
    "reply":["There's an old date stamp in my desk. I hope the wheels still turn.","There's · old · turn"],
    "after":["I stamped every page and found two trips exactly a year apart, right down to the day!","Stamped · every · day"],
    "token":["Date stamp","Date stamp"]}
  ]},
 17:{ # Frank
  "title":"Broken Shells","place":13,
  "ask":["My favorite shell broke into pieces. I used to hold it to my ear to hear the sea.","Favorite · shell · sea"],
  "paths":[
   {"say":["I'll sit with you while you gather the pieces.","Sit · while · pieces"],
    "reply":["I have a little glass bottle. Will you hold it for me?","Little · glass · hold"],
    "after":["When I tilt our little bottle, the pieces sound like waves on the beach.","Tilt · little · beach"],
    "token":["Shell bottle","Shell bottle"]},
   {"say":["You could use the pieces to decorate a frame.","Use · pieces · frame"],
    "reply":["I've got a photo of the beach where I found that shell.","I've · got · shell"],
    "after":["The shell pieces catch the light around my photo. It looks like the tide is coming in!","Shell · pieces · coming"],
    "token":["Shell frame","Shell frame"]}
  ]},
 18:{ # Ivy
  "title":"Last Place","place":11,
  "ask":["A new runner got left behind on our last run. I'm worried she won't come back.","New · runner · back"],
  "paths":[
   {"say":["I'll run with her so she has some company.","Run · company"],
    "reply":["I'll be at the finish line with a flag for you both!","Finish · line · both"],
    "after":["You two crossed the line laughing. She asked to wave the flag on our next run!","Crossed · line · run"],
    "token":["Finish flag","Finish flag"]},
   {"say":["How about matching wristbands for running pairs?","Matching · wristbands · pairs"],
    "reply":["Each pair can pick two colors. That'll make partners easy to spot.","Each · pair · spot"],
    "after":["She picked blue and gold. When the route split, her partner waited at the fork.","Picked · blue · fork"],
    "token":["Two-tone wristband","Two-tone wristband"]}
  ]},
 19:{ # Noah
  "title":"Off the Beat","place":6,
  "ask":["It's my first time leading a band. I keep losing the beat when everyone joins in.","First · time · joins"],
  "paths":[
   {"say":["I'll tap out a steady beat for you.","Tap · out · beat"],
    "reply":["Here, try these wooden spoons. I can hear them over the whole band.","Here · try · band"],
    "after":["Your spoons kept us together right to the end. The band wants to keep that sound!","Spoons · kept · sound"],
    "token":["Rhythm spoon","Rhythm spoon"]},
   {"say":["Try starting with a shaker and adding one part at a time.","Try · starting · time"],
    "reply":["That gives me time to hear each new sound before the next one starts.","Gives · time · starts"],
    "after":["The shaker got us started, and each player came in on cue. We even stopped together!","Shaker · got · together"],
    "token":["Shaker","Shaker"]}
  ]},
 20:{ # Lily
  "title":"Beyond the Studio","place":13,
  "ask":["I've never shown my paintings in public. What if nobody stops to look?","I've · never · look"],
  "paths":[
   {"say":["You can start small. I'd love to see one with a friend.","Start · small · friend"],
    "reply":["Just the two of you? I could show you my little landscape.","Show · little · landscape"],
    "after":["You both noticed the path I almost painted over. I'm glad I let you see it.","Both · noticed · see"],
    "token":["Small landscape","Small landscape"]},
   {"say":["Why not ask the museum for a small exhibit?","Why · not · exhibit"],
    "reply":["There's a free wall by the door. I'll ask if I can hang three pictures.","There's · free · pictures"],
    "after":["My first show is up! A visitor stayed to sketch the view on my poster.","First · show · poster"],
    "token":["Exhibit poster","Exhibit poster"]}
  ]}
}

static func get_story(who)->Dictionary:
 if not (who is int or who is float) or not is_finite(who):return {}
 if who<1 or who>20 or who!=int(who):return {}
 return STORIES.get(int(who),{})
