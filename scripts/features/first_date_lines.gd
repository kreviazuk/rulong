extends RefCounted

# Each answer is an invitation to share an activity on the beach. The separate
# decision about the relationship happens after the scene, outside this data.
const DATES={
 1:{ # Mia
  "yes":["I'd love a date at White Sand Beach. I can draw tiny pictures in the sand!","Love · date · pictures"],
  "ask":["I've drawn a tiny circle in the sand. What should we put inside?","I've · drawn · inside"],
  "paths":[
   {"say":["Let's draw a sailboat small enough to fit.","Draw · sailboat · fit"],
    "reply":["Your little boat even has a flag! I nearly missed it.","Little · boat · missed"],
    "title":"Tiny sailboat"},
   {"say":["How about a flower with shells for petals?","Flower · shells · petals"],
    "reply":["You found five shells the same size. I've never made such a tiny flower!","Found · five · flower"],
    "title":"Palm-sized shell bloom"}
  ]},
 2:{ # Arthur
  "yes":["A date at White Sand Beach? Yes! Even a gardener needs a break from weeding.","Date · white · weeding"],
  "ask":["What would you put in a little garden made of sand?","Put · little · sand"],
  "paths":[
   {"say":["Let's make a winding path out of shells.","Winding · path · shells"],
    "reply":["I like how our path winds all the way down to the water.","Path · winds · water"],
    "title":"Shell path"},
   {"say":["Let's dig a little pond to catch the sunset.","Dig · little · sunset"],
    "reply":["The tide filled our pond. Now we've got a whole sunset in a tiny garden!","Tide · filled · garden"],
    "title":"Garden sunset"}
  ]},
 3:{ # Kai
  "yes":["A date at White Sand Beach? Yes! I have a funny-looking pear to show you.","Date · white · show"],
  "ask":["Doesn't this pear look like a seal? How should we pose it for a photo?","Doesn't · pear · photo"],
  "paths":[
   {"say":["Let's give it a pair of little shell flippers.","Give · pair · flippers"],
    "reply":["You got the flippers just right. It looks ready to dive in!","Got · flippers · dive"],
    "title":"A seal takes a dip"},
   {"say":["Hold it up so it looks like it's balancing the sun.","Hold · looks · sun"],
    "reply":["We got the sun right on its nose! That's going on my stall sign.","Got · sun · sign"],
    "title":"Sun on your nose"}
  ]},
 4:{ # Olivia
  "yes":["I'd love to go on a date at White Sand Beach. I'll bring a blank postcard.","Love · date · postcard"],
  "ask":["What part of our time here should we put on this postcard?","Part · time · postcard"],
  "paths":[
   {"say":["Let's sketch the view from where we're sitting.","Sketch · view · sitting"],
    "reply":["You drew our shoes in the corner! That's how I'll remember this view.","Drew · shoes · view"],
    "title":"Sea at your toes"},
   {"say":["Let's each write down one sound we'll remember.","Each · write · remember"],
    "reply":["I wrote about the waves. You picked the gull that made us laugh!","Wrote · waves · laugh"],
    "title":"A talking postcard"}
  ]},
 5:{ # Louis
  "yes":["Yes, let's have our first date at White Sand Beach. I'll bake us some rolls!","Yes · first · rolls"],
  "ask":["These rolls look like little boats on the plate. What else does our fleet need?","These · rolls · fleet"],
  "paths":[
   {"say":["Let's fold paper napkins into sails.","Fold · paper · sails"],
    "reply":["A breeze caught your sail. For a second, I thought we'd lose a boat!","Breeze · caught · boat"],
    "title":"Bread boat sets sail"},
   {"say":["How about a little harbor around the plate?","Little · harbor · plate"],
    "reply":["That sandy harbor even has a lighthouse. You thought of everything!","Sandy · harbor · everything"],
    "title":"Little bread harbor"}
  ]},
 6:{ # Chloe
  "yes":["I'd love a date at White Sand Beach. We could make a puzzle out of shells!","Love · date · shells"],
  "ask":["We have six different shells. What kind of puzzle could we make?","Six · different · puzzle"],
  "paths":[
   {"say":["Close your eyes and guess which shell I hide.","Close · eyes · hide"],
    "reply":["I remembered the stripes but forgot the spots. You had me fooled!","Remembered · stripes · fooled"],
    "title":"Missing shell"},
   {"say":["I'll start a pattern and you can finish it.","Start · pattern · finish"],
    "reply":["Big, small, small. It took me a minute to spot your pattern!","Big · small · pattern"],
    "title":"Shell patterns"}
  ]},
 7:{ # Emma
  "yes":["Yes! For our date at White Sand Beach, can my sock puppet make a guest appearance?","Yes · date · appearance"],
  "ask":["My puppet's never seen the sea. How should we introduce them?","Puppet's · never · them"],
  "paths":[
   {"say":["You play the puppet. I'll be the voice of the sea.","Play · puppet · sea"],
    "reply":["I nearly dropped the puppet when the sea asked for a pair of socks!","Nearly · dropped · socks"],
    "title":"Socks for the sea"},
   {"say":["Let's make a tiny stage and put on a silent show.","Tiny · stage · show"],
    "reply":["I loved the way you made a wave with your sleeve. My puppet waved back!","Loved · way · back"],
    "title":"Wave theater"}
  ]},
 8:{ # Hugo
  "yes":["I'd love a date at White Sand Beach. I'll leave my toolbox at the garage for once!","Love · date · once"],
  "ask":["Think we could build a tiny bike here without any tools?","Think · build · tools"],
  "paths":[
   {"say":["Let's use two round shells for the wheels.","Use · round · wheels"],
    "reply":["One wheel's bigger than the other. We made an old-fashioned bike!","Wheel's · bigger · bike"],
    "title":"Two wheels, two sizes"},
   {"say":["I'll draw a bike in the sand. You add a sail.","Draw · bike · sail"],
    "reply":["A bike that runs on wind! I'd never have thought of that in the garage.","Bike · runs · garage"],
    "title":"A bike with sails"}
  ]},
 9:{ # Leo
  "yes":["A date at White Sand Beach? I'd love that. I'll show you my smallest coin.","Date · white · coin"],
  "ask":["If this beach had its own coin, what would you put on it?","Beach · had · put"],
  "paths":[
   {"say":["Let's draw a gull with a fish in its beak.","Draw · gull · beak"],
    "reply":["You even gave the fish a little grin. That's my favorite detail!","Even · gave · detail"],
    "title":"Gull and smiling fish"},
   {"say":["Let's press a shell into the sand to make a coin.","Press · shell · coin"],
    "reply":["Look at the ridges on our sand coin! They caught the light just like silver.","Look · ridges · silver"],
    "title":"Silver sand dollar"}
  ]},
 10:{ # Rosa
  "yes":["Yes, I'd love a date at White Sand Beach. I wonder what clues we'll find there!","Yes · love · find"],
  "ask":["Those footprints stop halfway down the beach. How do we solve this mystery?","Those · footprints · mystery"],
  "paths":[
   {"say":["Let's follow the footprints back to the start.","Follow · footprints · start"],
    "reply":["You spotted the second set of prints. Someone walked back in their own tracks!","Spotted · second · tracks"],
    "title":"Overlapping footprints"},
   {"say":["Let's each make up a wild explanation.","Each · wild · explanation"],
    "reply":["I had a flying carpet. Your giant gull was even better!","Had · flying · better"],
    "title":"Beach mystery"}
  ]},
 11:{ # Daisy
  "yes":["Yes! Let's go on a date at White Sand Beach. I'll bring a few sunflowers.","Yes · date · sunflowers"],
  "ask":["What would make a good photo with these three sunflowers?","Good · photo · sunflowers"],
  "paths":[
   {"say":["Let's line them up like steps down to the sea.","Line · them · sea"],
    "reply":["The smallest flower just brushed the water. You caught it at the perfect moment!","Smallest · flower · moment"],
    "title":"Golden steps"},
   {"say":["Let's frame that little boat with the petals.","Frame · little · petals"],
    "reply":["That white sail looks so bright between the petals. I'm keeping this picture!","White · sail · picture"],
    "title":"White sails in bloom"}
  ]},
 12:{ # Oscar
  "yes":["I'd love to go on a date at White Sand Beach. Leave the picnic to me!","Love · date · picnic"],
  "ask":["One sandwich has cheese and one has roasted peppers. How should we share them?","Sandwich · cheese · them"],
  "paths":[
   {"say":["Let's trade halves so we can try both.","Trade · halves · both"],
    "reply":["You saved me the crispy end. How did you know that's my favorite part?","Saved · crispy · part"],
    "title":"Half each"},
   {"say":["Let's put both fillings in one big sandwich.","Put · both · sandwich"],
    "reply":["Cheese and peppers taste even better together. We just invented a special!","Cheese · peppers · special"],
    "title":"Beach sandwich"}
  ]},
 13:{ # June
  "yes":["Yes, a date at White Sand Beach sounds perfect. I'll pack a pencil for my maps.","Yes · date · maps"],
  "ask":["I've got a spare envelope. What kind of map should we draw on the back?","I've · got · back"],
  "paths":[
   {"say":["Let's map our walk along the water's edge.","Map · walk · edge"],
    "reply":["Our route has so many little loops. We stopped for every shiny stone!","Route · many · stone"],
    "title":"Coastal trail map"},
   {"say":["Hide a shell and draw me a treasure map.","Hide · shell · map"],
    "reply":["You found it in three steps! I guess my treasure map was a little too good.","Found · three · good"],
    "title":"Three steps to treasure"}
  ]},
 14:{ # Eli
  "yes":["I'd love a first date at White Sand Beach. It's like stepping into a painting.","Love · first · painting"],
  "ask":["Imagine this beach is a painting. Would you like a little tour?","Imagine · beach · tour"],
  "paths":[
   {"say":["Show me something I'd miss at first glance.","Show · something · glance"],
    "reply":["I showed you the shadow of a sail, and you found a second one!","Showed · shadow · second"],
    "title":"Reflected sails"},
   {"say":["Let's switch roles. I'll be your guide.","Switch · roles · guide"],
    "reply":["You called the waves the artist's last brushstrokes. I'll remember that.","Called · waves · remember"],
    "title":"A final stroke of surf"}
  ]},
 15:{ # Ben
  "yes":["A first date at White Sand Beach? Yes! No train schedules, just us and the waves.","First · date · waves"],
  "ask":["I made two pretend tickets for my scrapbook. What's missing from them?","Made · pretend · them"],
  "paths":[
   {"say":["Let's name the last stop after the sunset.","Name · last · sunset"],
    "reply":["Sunset Bay is on both tickets now. I like the little sun you drew beside it.","Sunset · bay · beside"],
    "title":"Last stop, Sunset Bay"},
   {"say":["Let's stamp the tickets with tiny shells.","Stamp · tickets · shells"],
    "reply":["Those little ridges came out so clearly. My tickets have never looked this good!","Those · little · good"],
    "title":"Shell ticket gate"}
  ]},
 17:{ # Frank
  "yes":["Yes, I'd love a date at White Sand Beach. I know a great spot for shells.","Yes · love · shells"],
  "ask":["I found two empty shells. Want to find out which one sounds more like the sea?","Found · empty · sea"],
  "paths":[
   {"say":["Let's swap shells and see if we agree.","Swap · shells · agree"],
    "reply":["We both picked the tiny one. Who knew so much sea could fit in there?","Both · picked · fit"],
    "title":"Small shell, big sea"},
   {"say":["I'll close my eyes. You pick one for me to hear.","Close · eyes · hear"],
    "reply":["You knew it was the spiral shell right away. You've got a good ear!","Knew · spiral · ear"],
    "title":"Listen with eyes closed"}
  ]},
 18:{ # Ivy
  "yes":["Yes! A date at White Sand Beach sounds fun. I promise we can go at your pace.","Yes · date · pace"],
  "ask":["Look how long our shadows are! What should we do with this stretch of sand?","Look · long · sand"],
  "paths":[
   {"say":["Let's race our shadows to that line of shells.","Race · shadows · shells"],
    "reply":["My shadow won by a mile. I was laughing too hard to run straight!","Shadow · won · straight"],
    "title":"Chasing shadows"},
   {"say":["Let's walk in step and leave matching footprints.","Walk · step · footprints"],
    "reply":["We matched every step until that wave came along. Then we both jumped!","Matched · every · jumped"],
    "title":"Two rows of footprints"}
  ]},
 19:{ # Noah
  "yes":["I'd love a date at White Sand Beach. The waves can be our rhythm section!","Love · date · section"],
  "ask":["The waves have a pretty good beat. What should we add to it?","Waves · pretty · add"],
  "paths":[
   {"say":["I'll clap along. You make up a tune.","Clap · along · tune"],
    "reply":["You caught every change in the waves. I could have kept humming for hours!","Caught · every · hours"],
    "title":"Rhythm of waves"},
   {"say":["Let's take turns copying the gulls.","Turns · copying · gulls"],
    "reply":["A real gull answered you! I think our little band just gained a member.","Real · gull · member"],
    "title":"A gull joins in"}
  ]},
 20:{ # Lily
  "yes":["Yes, I'd love a date at White Sand Beach. Let's paint the sea together.","Yes · love · together"],
  "ask":["Here's the sea we promised to paint. Where should we start?","Sea · promised · start"],
  "paths":[
   {"say":["I'll mix the colors while you paint the water.","Mix · colors · water"],
    "reply":["That touch of peach you mixed into the blue caught the light just right.","Touch · peach · right"],
    "title":"Mixing ocean colors"},
   {"say":["Let's start with that little sail against the light.","Start · little · light"],
    "reply":["You left the sail white. Now it looks as if the whole sea is glowing!","Left · sail · glowing"],
    "title":"Sails at sunset"}
  ]}
}

static func get_date(who)->Dictionary:
 if not (who is int or who is float) or not is_finite(who):return {}
 if who<1 or who>20 or who!=int(who):return {}
 return DATES.get(int(who),{})
