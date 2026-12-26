extends RefCounted

# Permanent CoastGuide destination ID -> title, invitation, scene, two
# choices and their two matching endings. The album saves the choice index.
const ROWS={
 0:["Foam at Sea","Claim an island with me at Maple Café!",
  "The foam island in our cocoa slowly splits in two.",
  "Chocolate bridge","Sail on one half",
  "A marshmallow rolls over the new bridge to visit.","The island drifts to the rim. Our captain gets a white mustache."],
 1:["Up on the Line","Strange flags on an apartment balcony. Shall we look?",
  "Colorful socks flutter. Someone calls, “Guess which pair is mine!”",
  "Watermelon pair","Smallest pair",
  "Watermelon slippers peek over the rail to a round of applause.","Four paws pop up on the sill. We had to guess two pairs!"],
 2:["Who's on Duty?","Meet the market's round new manager!",
  "The watermelon wears a paper tie. The name tag is blank.",
  "Boss Melon","Summer",
  "The cucumber gets a badge too. Meet our assistant manager.","The freezer opens. “Summer, don't catch cold!”"],
 3:["Whose Suitcase?","There's a snoring suitcase at the inn!",
  "A striped tail sticks out of a wicker case marked “Wake me up.”",
  "Announce a stop","Tickle the case",
  "At “Dried Fish Station,” the cat pops its head out.","A paw pins your hand. The purring gets louder."],
 4:["Bakery Eclipse","Come see the moon fresh from the oven.",
  "A worried baker holds a round loaf. The poster shows a crescent.",
  "Cover it with a roll","Each take a bite",
  "Two loaves overlap in the window. Neighbors line up for the eclipse.","Tiny teeth marks! The baker calls it a smiling moon."],
 5:["Clinic in Bloom","The paper tree by the clinic window needs your help.",
  "A child with the last sticker can't reach the highest branch.",
  "Help stick it up","Draw a lower branch",
  "A whale blooms on top. “Now it can spout all the way to the clouds!”","The branch dips low enough for Grandpa to add a bird from his chair."],
 6:["Playground Strait","There's a sea in the hopscotch court at school!",
  "Two chalk islands sit far apart. A boat waits in square one.",
  "Add stepping stones","Draw a big whale",
  "The bell rings. The first islander hops all the way across.","We stand on the whale and take turns ducking so it can breathe."],
 7:["Bell Auditions","The bike shop hung up bells. Pick a sound!",
  "One bell won't ring. Trouble is, they all wear the same smile.",
  "Try each bell","Be a bicycle",
  "The last bell gives half a ring. A puppy barks the other half.","You steer around an imaginary bend. Behind you, “Ding-a-ling!”"],
 8:["A Piggy's Tummy","The pig outside the bank has hiccups.",
  "The piggy bank keeps making noises. There's no money inside.",
  "Listen closely","Check the back",
  "Its empty belly gives even a whisper an echo.","The wind keeps tapping a tag against its tail. Hic!"],
 9:["Who's in the Book?","Book swap at the library! Help me choose?",
  "An old picture book holds a missing poster for a duck in a hat.",
  "Find the pond page","Check the back",
  "Only a hat afloat. Next page, the duck dives for its glasses.","A tiny mirror puts the duck's hat right on your head."],
 10:["Bouquet for a Breeze","An odd order at the florist. It's for the sea breeze.",
  "Paper and ribbons everywhere, but where does a breeze live?",
  "Tie a long ribbon","Pick fragrant flowers",
  "The ribbon streams seaward. “Signed for in person!” says the florist.","People stop to sniff. The breeze is sharing its flowers."],
 11:["The Last Chair","An extra place at the restaurant. Guess who's coming?",
  "A crown and half a carrot sit on the smallest patio chair.",
  "Straighten the crown","Ask about the menu",
  "A plush bunny is seated with great ceremony. It's turning three.","The guest of honor eats cotton. We share carrot cake."],
 12:["Snail Mail","Let's post a letter to the future.",
  "The souvenir mailbox takes just one line on palm-sized paper.",
  "Draw our footprints","Make a tiny promise",
  "The stamp lands ahead of our steps, a sun waiting to be caught.","“Meet at the usual place.” We both know exactly where."],
 13:["Out of Frame","A painting outside the gallery follows you!",
  "An empty frame on a stand catches a sliver of the sea.",
  "Crouch down","Raise both hands",
  "A snail fills the frame, carrying the bay on its back.","Your fingers turn into a giant crab. The crowd steps back."],
 14:["A Blank Ticket","Souvenir tickets at the station. We fill in the destination.",
  "A dotted line runs right off the edge of the ticket.",
  "World's end","Our home",
  "Join our tickets end to end. The world ends where we started.","The conductor punches a heart. “Let me know you get home safe.”"],
 15:["Pine Cone Bowling","Ten pine cones are lined up in the park. Want a turn?",
  "Before we roll, a squirrel makes off with the front pin.",
  "Make it the referee","Try a leaf race",
  "The ref takes the other nine. Our first no-throw strike!","A gust sends ten leaves rushing back. Now we're the pins."],
 16:["A Crab's Deed","A tiny landlord awaits at White Beach.",
  "Sideways tracks lead to the sandcastle. The gate is too narrow.",
  "Widen the gate","Dig a channel",
  "It shuffles in and backs out like it's testing a new garage.","A wave carries it into the yard. Two eyes pop up in the pool."],
 17:["A Kite's Letter","Sky mail under the pavilion at Flower Island Park!",
  "The kite's tail reads, “What's on the other side of the bridge?”",
  "Draw distant peaks","Write our route",
  "The owner adds a little rope to the red flag on your peak.","At “Maple Bridge,” the child giggles. “That's home!”"],
 18:["Lighthouse Watch","Off to Lighthouse Island! It's our turn on watch.",
  "Through the little telescope, two white sails sit very close.",
  "Wave at them","Zoom in",
  "The sails flap. Two gulls wave back.","Two gulls share a buoy. One naps, one keeps watch."],
 19:["Paper Plane Tower","Let's play air traffic control outside the airport.",
  "A paper plane waits on a tiny runway painted on a bench.",
  "Count down softly","Draw a maple leaf",
  "At one, the plane skims along the bench and lands in a hat.","Fold the wings back. Two halves make one perfect maple leaf."],
 20:["The Red Flag Echo","Will the valley echo us at Cloud Peak?",
  "Under the flag someone yells, “Who ate the last cookie?”",
  "Whisper “Me”","Ask if it was good",
  "The valley answers “Me” three times. Three more suspects!","“A bit salty,” says a voice behind us. Everyone turns."],
 21:["Two Stone Guards","Which guard at the Sun Pyramid is taller?",
  "Two obelisks. Whichever you approach seems to grow.",
  "Stand halfway","Step back and measure",
  "From the middle a golden peak appears. A third guard!","Your fingertips touch both tips, giving each a little scratch."],
 22:["Runaway Baskets","A race on wheels outside Donki. Come on!",
  "Two rolling baskets on trial. One goes straight, one spins.",
  "Call the race","Check the wheels",
  "Straight wins the sprint. Spinner takes gold in figure skating.","We untangle a ribbon from a wheel and use it as the finish line."],
 23:["Ferris Wheel Code","Meet me at the fairground. Let's spot the cabins.",
  "A child waves each time the red cabin swings past.",
  "Wave along","Ask who's coming",
  "The riders wave back. One turn and the whole wheel wakes up.","“I just rode in that one. Now I'm waving goodbye to my seat.”"],
 24:["A Fox's Stand-in","A little fox needs a friend outside the arcade.",
  "A poster fox holds out a paw. There's room for half a face.",
  "High five","Make scarf ears",
  "Another paw in the glass. A child behind you joins in.","Next to your floppy ears the little fox looks very dignified."]
}

# Same indices as Life.PEOPLE. The player and Ruby do not send invitations.
const NOTES=[
 "", # Alex
 "My crooked milk foam looks like us laughing.", # Mia
 "Two mint leaves in my pocket. You'll smell me coming.", # Arthur
 "This orange has tiny wings. Looks like a gull, right?", # Kai
 "Let's write the back of this postcard together.", # Olivia
 "I shaped dough like us. We both came out plumper.", # Louis
 "My puzzle's reached the sea. Guess where the last piece is?", # Chloe
 "My sock puppet raised a hand. It wants to come too.", # Emma
 "One long ring and two short ones. That's me!", # Hugo
 "I brought a whale coin. Flip it and the whale dives.", # Leo
 "No answers yet. Three clues on the way.", # Rosa
 "This tiny sunflower would look perfect on your hat.", # Daisy
 "Triangle sandwiches. A mountain for each of us.", # Oscar
 "I drew a path on the envelope. It ends in a smile.", # June
 "Look closely. There's a surprise in the scenery.", # Eli
 "I want this ticket on page one of my scrapbook.", # Ben
 "", # Ruby
 "I found a whispering shell. You listen first.", # Frank
 "No timer today. Let's stop wherever it's pretty.", # Ivy
 "Tap the stones twice and I'll hum along.", # Noah
 "I want to mix a color called “Going Out with You.”" # Lily
]
