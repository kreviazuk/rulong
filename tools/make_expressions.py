#!/usr/bin/env python3
"""Build the English practice packs from speech patterns and short hints.

Each location has forty phrases, each used with five different patterns.
The reply hint pairs the intent with a concrete topic to distinguish similar
answers. Saves identify entries by location and row, so preserve their order.
Edit SOURCE and PATTERNS together, then rerun this script and the checker.
"""
import json
from pathlib import Path

# Cue | cue hint | reply template | reply intent
PATTERNS = [
# 1. Visitor or customer wants to do something personally.
"""What would you like to do?|Your plans|I'd like to #, please.|Request
Is there anything else you need?|One more need|Could I also #?|Also ask
Are you waiting for something?|Waiting for something|I'm hoping to #.|Hope
Did you have a question?|Your question|Is it all right if I #?|Permission
What brings you here today?|Reason for visiting|I came to #.|Purpose
You're next. Go ahead.|Your turn|Is it possible to #?|Is it OK
Have you made up your mind?|A decision|I think I'd like to #.|Decision
We've got a little time.|Free time|That gives me time to #.|Time for""",
# 2. Ask a helper or member of staff to do something.
"""How can I help you?|Offer of help|Could you # for me?|Ask a favor
Did you need a hand?|A helping hand|Yes, please #.|Accept help
I have a minute. What's up?|A minute to help|Would you be able to #?|Could you
Is there one more thing I can do?|One more favor|It would help if you could #.|Helpful step
Can I get back to work now?|Leaving soon|Before you go, could you #?|Before going
What should I do first?|Top priority|Please # first.|First task
Was that all?|Anything else|Actually, could you # as well?|Another ask
I'm new here. What do you need?|New helper|All I need you to do is #.|Only task""",
# 3. Joint activity.
"""Any ideas for the two of us?|An idea for two|Let's # together.|Together
What should we do next?|Next step|How about we #?|Suggest
Is there time for one more thing?|One more activity|We still have time to #.|Still time
Do you want to head back?|Time to leave|Let's # before we go.|Before going
I can't think of anything.|Looking for ideas|Why don't we #?|Propose
Do we have to hurry?|Need to hurry|No, we have plenty of time to #.|No rush
Are we sticking to the plan?|Original plan|I'd rather #.|Prefer
What were we going to do?|Recall the plan|We were going to #.|Recall plan""",
# 4. A task during a shift.
"""Can you take a break now?|Break time|I need to # first.|Before break
What's left on your list?|Unfinished work|I still have to #.|Still to do
How can we split the work?|Dividing tasks|I'll # if you do the rest.|Split chores
Who can take on another task?|Taking on work|I can #.|Volunteer
Did you forget something?|Forgotten task|I nearly forgot to #.|Nearly forgot
Are you done for the day?|End of shift|Not yet. I'm about to #.|About to
What do you normally do on a shift?|Usual routine|I usually #.|Usually
Anything I should remind you about?|A reminder|Please remind me to #.|Remind me""",
# 5. A concrete, visible problem, reported in a complete clause.
"""Is something wrong?|Something wrong|I'm afraid #.|Concern
Why did you stop?|Why stop|I just noticed #.|Just noticed
Why are you waving at me?|Getting attention|Come and see. #.|Come and see
What happened over there?|What happened|It looks like #.|Looks like
Should I ask someone for help?|Ask for help|Yes, #.|Yes, help
What's holding us up?|A delay|Here's the problem. #.|Problem
Can I do anything for you?|Offer to help|Could you take a look? #.|Take a look
Did you see anything unusual?|Something unusual|I think #.|Suspect""",
# 6. A movable item with a definite determiner.
"""What are you looking for?|A missing item|I can't find # anywhere.|Cannot find
You seem distracted.|Distracted|Have you seen #?|Seen it
What should I bring along?|Packing list|Don't forget to bring #.|Bring along
Do I need to carry anything?|Need a hand|Could you hold # for a minute?|Hold briefly
Are we missing anything?|Anything missing|I think we left # behind.|Left behind
Why are you going back?|Reason to return|I'm going back for #.|Go back for
What did you need from me?|A request|Could you pass me #?|Pass me
All set?|Ready to go|Almost. I just need to grab #.|Grab first""",
# 7. An accessible meeting point, including its preposition.
"""Where should we meet?|Meeting point|Meet me #.|Meet here
I might be a few minutes late.|Running late|No problem. I'll wait #.|Wait here
Where did you last see them?|Last sighting|They were standing #.|Spotted
Where can we take a group picture?|Photo spot|Let's take one #.|Group photo
Where did you put your bag?|Bag location|I put it #.|Bag here
I can't see you. Where are you?|Finding someone|I'm right here #.|Here I am
Where should the line start?|Start of a line|We can start the line #.|Line starts
Is there a spot where we can talk?|A place to talk|We could talk #.|Talk here""",
# 8. Embedded question in statement order.
"""Can I answer a question for you?|A question|Could you tell me #?|Please tell
Was anything unclear?|Still unclear|I'm still not sure #.|Unsure
What's on your mind?|A thought|I've been wondering #.|Wondering
Are you ready to decide?|Before deciding|First, I'd like to know #.|Know first
Why don't you ask at the desk?|Ask the staff|Good idea. I'll ask #.|Ask staff
What did I forget to explain?|Missing detail|You didn't mention #.|Left out
You look puzzled.|Confusion|Do you happen to know #?|Do you know
What are you checking?|Checking something|I'm trying to find out #.|Find out""",
# 9. A parent reminds a child.
"""Dad, what should I do?|What to do|Please #.|Please
Can you say that again, Dad?|Repeat the advice|Sure. Remember to #.|Remember
Is there anything I need to do?|Anything needed|Just make sure you #.|Make sure
What did we agree on, Dad?|An agreement|You promised to #.|Promise
Am I forgetting something?|Forgotten detail|Yes, you need to #.|You need to
Can I do it on my own?|On my own|Sure, as long as you #.|Condition
Can I help, Dad?|Offer to help|Yes, I'd like you to #.|Yes, help
Any tips for next time?|Next time|Next time, try to #.|Next time""",
# 10. Something to notice or discuss, including a determiner.
"""What caught your eye?|Caught your eye|I noticed #.|Noticed
What did you want to show me?|Show me|Come take a look at #.|Show this
Why did you bring a sketchbook?|Reason to sketch|I want to draw #.|Sketch
Can you see anything interesting?|Interesting sight|Look at #!|Look
What do you remember best?|Best memory|I remember # best.|Best memory
Do you want to know more?|Learn more|Tell me more about #.|Tell me more
Is there something I missed?|Missed something|Did you see #?|Did you see
Can we stay a bit longer?|Stay longer|Sure. Let's get a better look at #.|Closer look""",
]

# Every row contains four phrase~topic pairs for the corresponding role.
SOURCE = {}
SOURCE["cafe"] = """
try the cold brew~cold brew|use my own travel mug~own travel mug|order a decaf latte~decaf latte|pay for both drinks~both drinks
leave out the syrup~no syrup|make the tea a little weaker~weaker tea|put the cream on the side~cream on the side|warm up this muffin~warm muffin
split a slice of carrot cake~share carrot cake|sit out on the patio~patio seats|compare the two roasts~compare roasts|pick a snack for the road~road snack
refill the sugar jars~refill sugar|rinse the milk pitchers~rinse pitchers|wipe down the espresso machine~wipe machine|restock the takeaway cups~restock cups
the lid doesn't fit this cup~wrong lid|this coffee tastes burnt~burnt coffee|the grinder is making a strange noise~noisy grinder|the milk carton is leaking~leaking carton
the blue coffee scoop~blue scoop|the spare cup sleeve~spare sleeve|the tea strainer~tea strainer|the bag of coffee beans~coffee beans
by the pastry case~pastry case|near the coffee roaster~coffee roaster|beside the patio door~patio door|under the striped awning~striped awning
which drinks come with refills~drink refills|how much caffeine is in this tea~caffeine in tea|whether there's oat milk~oat milk|when the breakfast deal ends~breakfast deal
wait until your cocoa cools down~let cocoa cool|hold the mug with both hands~hold with both hands|put your spoon on the saucer~spoon on saucer|take a small sip first~small first sip
the heart in the milk foam~foam heart|the chalk drawing above the counter~chalk drawing|the copper kettle by the window~copper kettle|the stack of colorful cups~colorful cups
"""

SOURCE["home"] = """
move the sofa closer to the window~move sofa|hang a picture in the hallway~hallway picture|borrow the step stool~borrow stool|set up a reading corner~reading corner
turn down the TV~quieter TV|save a seat for Grandma~Grandma's seat|hold the ladder steady~steady ladder|bring in the dry laundry~dry laundry
build a fort out of blankets~blanket fort|sort the family photos~family photos|bake something for our neighbors~bake for neighbors|choose a new color for the walls~wall color
fold the clean towels~fold towels|take out the recycling~recycling|water the plants on the balcony~balcony plants|change the pillowcases~pillowcases
the kitchen sink is clogged~blocked sink|there's a draft under the door~draft under door|the bathroom light keeps flickering~flickering light|the fridge door won't close~fridge door
the front door key~front door key|the TV remote~TV remote|the red dish towel~red dish towel|the lid for the laundry basket~laundry lid
by the garden gate~garden gate|at the foot of the stairs~foot of stairs|next to the coat rack~coat rack|on the front porch~front porch
where we keep the spare sheets~spare sheets|how the new thermostat works~new thermostat|when the rent is due~rent due date|which key opens the mailbox~mailbox key
put your pajamas in the drawer~pajama drawer|take your shoes off at the door~shoes off|hang up your wet towel~hang wet towel|put the blocks back in the box~tidy blocks
the patchwork quilt on the bed~patchwork quilt|the birdhouse on the balcony~birdhouse|the marks on the doorframe~doorframe marks|the rainbow on the kitchen wall~kitchen rainbow
"""

SOURCE["market"] = """
buy these apples by weight~weigh apples|use a digital coupon~digital coupon|return an unopened jar of jam~return jam|try a sample of the cheese~sample cheese
slice the bread a little thicker~thicker slices|weigh these pears separately~weigh pears|double-check the price of the grapes~grape price|pack the eggs on top~eggs on top
pick out a ripe melon~ripe melon|compare the prices per pound~unit prices|look for a snack for the trip~trip snack|check the shopping list~check list
stack the fruit crates~stack crates|put fresh labels on the shelves~shelf labels|bring in the shopping carts~bring in carts|rotate the milk stock~rotate milk
the bag of rice has a hole in it~torn rice bag|one of these eggs is cracked~cracked egg|the scale is stuck at zero~stuck scale|the total on the receipt is wrong~wrong total
the reusable shopping bag~reusable bag|the handwritten grocery list~grocery list|the packet of dried mushrooms~dried mushrooms|the box of cereal~cereal box
near the produce section~produce|by the self-checkout machines~self-checkout|outside the market entrance~market entrance|at the end of the frozen food aisle~frozen aisle
which aisle has the spices~spice aisle|whether these berries are local~local berries|how long the sale lasts~sale length|where I can recycle these bottles~recycle bottles
walk beside the cart~stay by cart|leave the glass jars on the shelf~leave jars|count the apples in our bag~count apples|ask before you take a sample~ask to sample
the pyramid of oranges~orange pyramid|the bright purple carrots~purple carrots|the honey display~honey display|the sign shaped like a watermelon~watermelon sign
"""

SOURCE["inn"] = """
check in a little early~early check-in|book a room facing the bay~bay view|extend my stay by one night~extra night|store my luggage until dinner~store luggage
send up an extra pillow~extra pillow|change the sheets in our room~fresh sheets|arrange a wake-up call~wake-up call|show me how to use the room key~use room key
watch the sunset from the balcony~balcony sunset|unpack our suitcases~unpack bags|look around the courtyard~tour courtyard|plan our walk for tomorrow~plan a walk
prepare the guest rooms~ready rooms|check the breakfast reservations~breakfast bookings|replace the soap in the bathrooms~replace soap|sort the room keys by number~sort keys
the shower has no hot water~cold shower|the room key isn't working~faulty key|the window latch is broken~broken latch|someone left a suitcase in the hall~abandoned suitcase
the spare key card~spare key card|the striped overnight bag~striped bag|the guest guide~guest guide|the luggage tag with a red ribbon~red luggage tag
by the lobby fireplace~lobby fireplace|outside the breakfast room~breakfast room|near the luggage desk~luggage desk|under the arch in the courtyard~courtyard arch
when we need to check out~checkout time|whether breakfast is included~breakfast included|which rooms have a bathtub~rooms with tubs|how much a late checkout costs~late checkout fee
keep your room key in your pocket~pocket the key|use your quiet voice in the hallway~quiet hallway|check under the bed for toys~check for toys|put your suitcase against the wall~suitcase by wall
the model ship in the lobby~model ship|the view from the top floor~top floor view|the lanterns in the courtyard~courtyard lanterns|the carved wooden staircase~carved stairs
"""

SOURCE["bakery"] = """
reserve a loaf of sourdough~reserve sourdough|buy a dozen dinner rolls~dozen rolls|order a cake for Saturday~Saturday cake|taste the lemon filling~taste filling
write a birthday message on the cake~birthday message|wrap the pastries separately~wrap separately|set aside a fresh baguette~save a baguette|cut the loaf in half~halve the loaf
share a cinnamon roll~share a roll|choose a pie for the picnic~picnic pie|watch the bakers shape the dough~watch bakers|pick a treat for the birthday girl~birthday treat
dust the counter with flour~dust with flour|line the baking trays~line trays|brush the rolls with egg wash~egg wash|check the dough in the fridge~check cold dough
the icing is starting to melt~melting icing|the cake box is too small~small cake box|the dough hasn't risen~flat dough|there's a name missing from the order~missing name
the pastry brush~pastry brush|the bag of bread flour~bread flour|the heart-shaped cookie cutter~heart cutter|the box of birthday candles~birthday candles
beside the bakery window~bakery window|near the bread display~bread display|by the cake counter~cake counter|outside the bakery~outside bakery
when the next batch will be ready~next batch|which loaves are whole wheat~whole wheat|whether the filling contains nuts~nuts in filling|how far ahead I should order a cake~cake order timing
point to the pastry you want~point to pastry|keep your fingers off the glass~avoid glass|carry the cake box with both hands~carry cake|wait for the bread to cool~let bread cool
the braided loaf~braided loaf|the sugar flowers on the cake~sugar flowers|the tiny gingerbread house~gingerbread house|the basket of golden croissants~golden croissants
"""

SOURCE["clinic"] = """
schedule a follow-up visit~follow-up visit|collect a copy of my results~get results|update my contact details~update contacts|move my appointment to Friday~Friday appointment
speak a bit more slowly~speak slowly|write down the next appointment~write down date|show us the way to reception~find reception|check whether the doctor is available~doctor available
fill in this form~fill in form|make a list of questions~list questions|pick a book for the waiting room~waiting room book|check the date on the appointment card~check date
organize the blank forms~sort forms|restock the tissue boxes~restock tissues|check tomorrow's appointment list~tomorrow's patients|tidy the children's corner~tidy play corner
my name is spelled wrong on the form~misspelled name|the check-in screen has frozen~frozen screen|the waiting room is full~full waiting room|the number on my ticket is missing~missing number
the appointment card~appointment card|the envelope with my results~results envelope|the blue clipboard~blue clipboard|the child's health record~health record
by the clinic entrance~clinic entrance|near the waiting room window~waiting room window|outside the clinic garden~clinic garden|next to the water cooler~water cooler
where to sign in~sign-in desk|how long the wait might be~waiting time|when I can pick up the report~report pickup|whether a parent can come in~parent coming in
stay close while we wait~stay close|put the picture book back~return book|tell me when you hear our number~listen for number|speak up if you feel nervous~tell me if nervous
the fish tank in reception~fish tank|the mural of the ocean~ocean mural|the bear on the height chart~height chart bear|the colorful tiles in the lobby~lobby tiles
"""

SOURCE["school"] = """
sign up for the school play~join school play|sit in on a class~observe a class|meet the music teacher~music teacher|drop off a forgotten lunch~deliver lunch
send home a copy of the timetable~send timetable|explain the homework again~explain homework|save a place in the art club~save art club spot|let the teacher know we're here~tell teacher
practice the new song~practice song|finish the science poster~science poster|rehearse our lines for the play~rehearse lines|choose a topic for our project~project topic
sharpen the classroom pencils~sharpen pencils|set out the paintbrushes~set out brushes|mark the attendance sheet~take attendance|put the chairs in a circle~circle of chairs
the classroom clock has stopped~stopped clock|the projector won't turn on~faulty projector|one page of the worksheet is missing~missing page|the playground gate is locked~locked gate
the permission slip~permission slip|the pencil case with stars on it~star pencil case|the spelling notebook~spelling notebook|the lunch box with a green lid~green lunch box
under the school clock~school clock|outside the music room~music room|near the playground fence~playground fence|by the main school gate~school gate
when the school bus leaves~bus departure|which classroom is ours~our classroom|how to join the chess club~join chess club|what we need for the field trip~field trip supplies
raise your hand before you speak~hand up|take turns with the markers~share markers|write your name at the top~name at top|wait for your classmates to finish~wait for classmates
the model of the solar system~solar system model|the class photo on the wall~class photo|the seedlings in the classroom~seedlings|the paper cranes on the windowsill~paper cranes
"""

SOURCE["garage"] = """
book a tune-up for my bike~bike tune-up|test-ride a smaller bicycle~smaller bike|pick up my repaired car~collect car|look at the used bikes~used bikes
give me a written estimate~written estimate|check the pressure in the tires~tire pressure|show me the damaged part~damaged part|adjust the saddle height~saddle height
compare the two helmets~compare helmets|look through the service records~service records|choose a bell for the bike~bike bell|measure the space in the trunk~trunk space
sort the socket wrenches~sort wrenches|label the spare parts~label parts|clean the workbench~clean workbench|record the mileage~log mileage
the bike chain has come off~loose chain|the rear tire is flat~flat tire|the trunk won't open~stuck trunk|the front light keeps cutting out~failing light
the small tire pump~tire pump|the spare car key~spare car key|the bicycle lock~bike lock|the repair receipt~repair receipt
by the bike racks~bike racks|near the service desk~service desk|outside the showroom~showroom|at the customer entrance~customer entrance
how long the repair will take~repair time|which parts are under warranty~warranty|whether labor is included~labor cost|where to park my bike~bike parking
stay behind the yellow line~yellow line|leave the tools on the bench~leave tools|ask before you touch a bike~ask to touch|fasten your helmet strap~helmet strap
the old racing bike~racing bike|the cutaway engine model~engine model|the row of shiny hubcaps~shiny hubcaps|the wheels on the yellow van~yellow van wheels
"""

SOURCE["bank"] = """
open a savings account~savings account|deposit this check~deposit check|order a replacement card~new card|exchange some coins for bills~coins for bills
print a recent statement~print statement|explain the monthly fee~monthly fee|give me smaller bills~small bills|check the date on the receipt~receipt date
count the coins in the jar~count coins|set a savings goal~savings goal|work out a budget for the trip~trip budget|compare the account options~compare accounts
refill the brochure racks~refill brochures|check the coin counter~check coin counter|organize the deposit slips~sort deposit slips|replace the pen at the counter~replace pen
the machine is out of paper~out of paper|my card is stuck in the machine~stuck card|the amount on the slip is wrong~wrong amount|the ticket dispenser isn't working~broken dispenser
the bank envelope~bank envelope|the signed deposit slip~deposit slip|the little coin purse~coin purse|the savings booklet~savings booklet
beside the bank entrance~bank entrance|near the brochure stand~brochure stand|by the lobby seats~lobby seats|outside the meeting room~meeting room
when the branch closes~closing time|which counter handles deposits~deposit counter|whether I need an appointment~appointment needed|how to request a paper statement~paper statement
keep your coins in the pouch~coin pouch|wait behind the floor marker~floor marker|check the number on our slip~check number|put your piggy bank back in your bag~pack piggy bank
the old coins in the display case~old coins|the clock above the tellers~bank clock|the stone lions outside the bank~stone lions|the model of the first branch~first branch model
"""

SOURCE["library"] = """
renew these books online~renew online|apply for a library card~library card|reserve the study room~book a study room|borrow an audiobook~borrow audiobook
look up this author~find author|put this novel on hold~reserve novel|show me the large-print section~large print|scan my library card~scan card
read the next chapter aloud~read aloud|choose a story for bedtime~bedtime story|find a book about the moon~moon book|look for a quiet table~quiet table
shelve the returned books~shelve returns|set up the story circle~story circle|sort the magazines by date~sort magazines|empty the book drop~empty book drop
two pages are stuck together~stuck pages|the book cover is torn~torn cover|the catalog screen is blank~blank screen|the due date is wrong~wrong due date
the bookmark with a fox on it~fox bookmark|the atlas of the world~world atlas|the stack of comics~comics|the canvas book bag~canvas book bag
by the library steps~library steps|outside the reading room~reading room|near the book return desk~return desk|beneath the big oak tree~oak tree
how many books I can borrow~loan limit|when story time starts~story time|where the poetry books are~poetry section|whether this title is available~book available
turn the pages gently~turn gently|use a bookmark instead of folding the page~use bookmark|whisper in the reading room~whisper|keep your drink in your bag~keep drink in bag
the pop-up castle~pop-up castle|the paintings in the stairwell~stairwell art|the wooden reading nook~reading nook|the map inside the cover~inside map
"""

SOURCE["florist"] = """
order a bouquet for my sister~sister's bouquet|pick out a few sunflowers~sunflowers|bring my own vase~own vase|arrange a flower delivery~flower delivery
trim the stems a little~trim stems|tie a blue ribbon around the bouquet~tie blue ribbon|add a handwritten note~handwritten note|wrap the flowers in brown paper~brown wrapping
choose flowers for the dinner table~table flowers|make a little wreath~little wreath|pair pink flowers with white ones~pink and white|pick a plant for the windowsill~windowsill plant
change the water in the buckets~fresh water|remove the wilted leaves~wilted leaves|prepare the delivery cards~delivery cards|sort the ribbons by color~sort ribbons
one of the stems is bent~bent stem|the vase has a crack~cracked vase|the address on the card is incomplete~incomplete address|these buds are starting to droop~drooping buds
the roll of green ribbon~green ribbon|the small watering can~watering can|the packet of daisy seeds~daisy seeds|the card for Grandma~Grandma's card
beside the flower cart~flower cart|near the potted herbs~potted herbs|outside the flower shop~flower shop|by the rose display~rose display
which flowers are in season~seasonal flowers|how often to change the water~water changes|whether you deliver on Sundays~Sunday delivery|how tall this plant will grow~plant height
hold the bouquet upright~upright bouquet|leave the petals on the flowers~leave petals|ask before you smell a flower~ask to smell|carry the little pot with both hands~carry pot
the spiral of red roses~spiral of roses|the butterfly on the lavender~butterfly|the glass terrarium~glass terrarium|the row of tiny cacti~tiny cacti
"""

SOURCE["diner"] = """
order the soup of the day~daily soup|get a table by the window~window table|swap the fries for a salad~salad for fries|pay with a gift card~gift card
bring another fork~another fork|serve the dressing on the side~dressing on side|split the bill evenly~split bill|pack up the leftovers~pack leftovers
share a plate of dumplings~share dumplings|try the house special~house special|order something to take home~takeout|look at the dessert menu~dessert menu
polish the silverware~polish silverware|refill the salt shakers~refill salt|clear the table by the door~clear table|set up the lunch buffet~lunch buffet
the soup is cold~cold soup|this isn't the sandwich I ordered~wrong sandwich|one of the chairs is wobbly~wobbly chair|the bill includes an extra drink~extra drink
the paper menu~paper menu|the takeout box~takeout box|the little bottle of hot sauce~hot sauce|the packet of napkins~napkins
outside the diner~outside diner|near the red booths~red booths|by the host stand~host stand|under the neon sign~neon sign
what comes with the fish~fish sides|whether the sauce is spicy~spicy sauce|how long a table for four will take~table for four|when the kitchen closes~kitchen hours
spread your napkin on your lap~napkin on lap|chew before you swallow~chew first|keep your elbows off the table~elbows off|say thank you to the server~thank server
the jukebox in the corner~jukebox|the pancakes shaped like stars~star pancakes|the photo of the first owner~owner photo|the parade of toy cars on the shelf~toy car parade
"""

SOURCE["post"] = """
send this parcel by air~air parcel|buy a sheet of stamps~buy stamps|pick up a registered letter~registered letter|rent a post office box~rent mailbox
weigh this padded envelope~weigh envelope|mark the package as fragile~mark fragile|check the postal code~postal code|give me a tracking number~tracking number
write a postcard to Grandpa~Grandpa's postcard|choose a stamp for the letter~pick stamp|pack the gift in a small box~box the gift|check the return address~return address
sort the mail by route~sort mail|print the shipping labels~shipping labels|collect the outgoing letters~outgoing letters|seal the last sack of mail~seal mailbag
the corner of the box is crushed~crushed box|the label is peeling off~peeling label|the stamp is missing~missing stamp|the street name is hard to read~unclear street name
the roll of packing tape~packing tape|the envelope with the gold seal~gold seal|the customs form~customs form|the bundle of postcards~postcards
near the red mailbox~red mailbox|by the parcel lockers~parcel lockers|outside the post office~post office|beside the stamp machine~stamp machine
when the mail is collected~mail pickup|which service includes tracking~tracking option|how much postage I need~postage|where to sign the delivery slip~where to sign
write the address clearly~clear address|put the stamp in the top right corner~stamp position|keep the letter flat~flat letter|wait until the glue dries~let glue dry
the bird on the new stamp~stamp bird|the vintage mail truck~mail truck|the globe behind the counter~globe|the collection of holiday postcards~holiday postcards
"""

SOURCE["museum"] = """
join the guided tour~guided tour|rent an audio guide~rent audio guide|visit the temporary exhibition~temporary exhibit|buy a family pass~family pass
point out the nearest elevator~elevator|explain the symbols on this map~map symbols|show me the accessible route~accessible route|repeat the name of the artist~artist name
follow the dinosaur trail~dinosaur trail|compare the two portraits~compare portraits|visit the sculpture garden~sculpture garden|find the oldest object on display~oldest object
dust the display cases~dust displays|test the headsets~test headsets|lay out the exhibition guides~set out guides|check the tour bookings~check bookings
the audio guide has stopped~silent guide|the label is upside down~upside-down label|the gallery is closed for repairs~gallery repairs|the screen is showing the wrong language~wrong language
the museum map~museum map|the ticket stub~ticket stub|the exhibition catalog~exhibit catalog|the pair of rental headphones~rental headphones
beneath the museum banner~museum banner|at the gallery entrance~gallery entrance|near the marble staircase~marble stairs|outside the museum shop~museum shop
who painted this portrait~portrait artist|when the next tour leaves~next tour|which floor has the fossils~fossil floor|whether we can take photos here~photo rules
stay on this side of the rope~behind rope|keep your hands away from the exhibits~no touching|listen until the guide finishes~listen to guide|walk slowly through the gallery~walk slowly
the giant dinosaur skeleton~dinosaur skeleton|the portrait in the gold frame~framed portrait|the ancient clay pot~clay pot|the stained glass ceiling~glass ceiling
"""

SOURCE["station"] = """
buy a round-trip ticket~round trip|change to an earlier train~earlier train|reserve a seat by the aisle~aisle seat|top up my travel card~top up card
show me where to change trains~train change|check the departure time~departure time|print a copy of my ticket~ticket copy|help us find seats together~seats together
study the transit map~transit map|pick a route with fewer stops~fewer stops|check the platform number~platform number|buy snacks for the ride~ride snacks
update the departure board~update board|inspect the ticket machines~ticket machines|check the lost property log~lost property|announce the next departure~announce departure
our train has been delayed~train delay|the ticket machine won't take coins~coins refused|the platform has changed~platform changed|the escalator has stopped~stopped escalator
the train timetable~train timetable|the return ticket~return ticket|the folding umbrella~folding umbrella|the small backpack with a patch~patched backpack
under the station clock~station clock|next to the ticket windows~ticket windows|inside the waiting hall~waiting hall|by the north exit~north exit
where to catch the airport bus~airport bus|how often the trains run~train frequency|which line goes downtown~downtown line|whether I need to transfer~transfer needed
keep your ticket handy~ticket handy|stand back from the platform edge~platform edge|let people get off first~let people off|hold my hand in the crowd~hold my hand
the steam engine outside the station~steam engine|the tracks curving around the hill~curving tracks|the big map on the wall~wall map|the bright blue express train~blue express
"""

SOURCE["beach"] = """
rent a beach umbrella~rent umbrella|book a beginner's surf lesson~surf lesson|borrow a beach towel~borrow towel|try a paddleboard~paddleboard
set up a chair in the shade~shaded chair|check the rental time~rental time|show us the swimming area~swim area|explain the flag colors~flag colors
build a castle in the sand~build sandcastle|look for shells along the shore~collect shells|watch the waves roll in~watch waves|draw a giant star in the sand~draw a star
put up the shade tents~shade tents|collect the empty bottles~collect bottles|rinse the rental boards~rinse boards|count the life jackets~count life jackets
the tide is coming in~rising tide|the umbrella pole is bent~bent pole|the shower by the beach is broken~broken shower|the wind has torn our kite~torn kite
the bottle of sunscreen~sunscreen|the yellow sand bucket~yellow bucket|the pair of swim goggles~swim goggles|the striped beach towel~striped towel
near the lifeguard tower~lifeguard tower|by the beach showers~beach showers|beside the ice cream stand~ice cream stand|under the palm trees~palm trees
when the tide goes out~low tide|where to rent a beach chair~chair rentals|how far the boardwalk goes~boardwalk length|which beach has the calmest water~calmest beach
stay next to me by the water~stay beside me|shake the sand off your feet~sand on feet|put your sun hat back on~sun hat on|take your toys off the beach~take toys home
the tiny crab in the tide pool~tiny crab|the sailboat on the horizon~sailboat|the sandcastle with a moat~castle moat|the pattern the waves left behind~wave pattern
"""

SOURCE["forest"] = """
reserve a campsite~book campsite|pick up a trail guide~trail guide|borrow a pair of binoculars~borrow binoculars|join a ranger walk~ranger walk
mark the trailhead on our map~mark trailhead|help me pitch this tent~pitch tent|recommend a short hike~short hike|check our campsite number~campsite number
look for animal tracks~animal tracks|listen for woodpeckers~woodpeckers|follow the trail to the waterfall~waterfall hike|write in our nature journal~nature journal
check the trail markers~trail markers|sweep out the cabin~sweep cabin|pick up litter along the path~pick up litter|restock the firewood shed~restock firewood
a branch is blocking the path~blocked path|the tent zipper is stuck~stuck zipper|our flashlight has gone out~dead flashlight|the trail sign has fallen over~fallen sign
the folded trail map~trail map|the green sleeping bag~green sleeping bag|the lantern for our tent~tent lantern|the compass with a strap~compass
beside the ranger station~ranger station|near the wooden footbridge~wooden bridge|at the campsite entrance~camp entrance|by the picnic shelter~picnic shelter
which trail leads to the lake~lake trail|how far we are from camp~camp distance|whether the footbridge is open~bridge open|where to fill our water bottles~refill bottles
stay on the marked trail~stay on trail|leave the mushrooms alone~leave mushrooms|zip up your sleeping bag~zip sleeping bag|tell me when you need a rest~ask for rest
the owl in the pine tree~pine tree owl|the moss on the fallen log~mossy log|the deer across the stream~deer by stream|the stars above our tent~stars above tent
"""

SOURCE["airport"] = """
check in for my flight~flight check-in|request a window seat~window seat|drop off my checked bag~drop off bag|change my flight to tomorrow~fly tomorrow
print my boarding pass~print boarding pass|weigh my carry-on~weigh carry-on|confirm my seat number~seat number|show me the way to baggage claim~find baggage claim
watch the planes take off~watch takeoffs|find our boarding gate~find gate|check our connecting flight~flight connection|charge our phones before boarding~charge phones
prepare the boarding area~boarding area|check the passenger list~passenger list|announce the gate change~announce new gate|line up the luggage carts~line up carts
my suitcase hasn't arrived~lost suitcase|the gate number is missing~missing gate|our flight has been canceled~canceled flight|my boarding pass won't scan~pass won't scan
the passport holder~passport holder|the neck pillow~neck pillow|the clear bag of toiletries~toiletry bag|the printed itinerary~itinerary
by the arrivals board~arrivals board|outside the baggage claim area~baggage claim|near the airport shuttle stop~shuttle stop|under the sign for departures~departures sign
when boarding begins~boarding time|which carousel our bags will be on~bag carousel|how to get to the other terminal~terminal change|whether our seats are together~adjacent seats
keep your boarding pass with you~keep boarding pass|wait until our group is called~wait for group|keep your bag out of the aisle~clear aisle|put your tablet in your backpack~pack tablet
the plane with a painted tail~painted tail|the lights along the runway~runway lights|the airport control tower~control tower|the little truck pulling the plane~towing truck
"""

SOURCE["zoo"] = """
buy a yearly zoo pass~annual zoo pass|book a keeper talk~keeper talk|rent a stroller for the day~rent stroller|sign up for a wildlife workshop~wildlife workshop
circle the giraffe enclosure on this map~giraffe map|point out the nearest rest area~rest area|show us the feeding schedule~feeding schedule|tell us about the new cub~new cub
count the penguins in the pool~count penguins|watch the otters play~watch otters|visit the reptile house~reptile house|find out where the lemurs live~find lemurs
prepare the feeding charts~feeding charts|clean the viewing windows~clean windows|sort the animal fact cards~sort fact cards|update the keeper's log~keeper log
the viewing window is foggy~foggy window|the path to the elephants is closed~elephant path shut|our stroller has a loose wheel~loose wheel|the panda talk has been moved~panda talk moved
the animal sticker sheet~animal stickers|the zoo guidebook~zoo guide|the toy giraffe~toy giraffe|the camera with the long lens~long lens
by the zoo fountain~zoo fountain|outside the penguin house~penguin house|near the panda gift shop~panda shop|at the entrance to the aviary~aviary
when the seals are fed~seal meals|which animals are active at night~night animals|how old the baby elephant is~baby elephant's age|where to catch the zoo shuttle~zoo shuttle
keep your hands inside the railing~hands inside|watch without tapping on the glass~no tapping|leave the feeding to the keepers~keepers feed|make room for smaller children~make room
the stripes on the zebra~zebra stripes|the flamingo standing on one leg~flamingo pose|the sleeping red panda~sleeping red panda|the baby monkey holding on to its mother~baby monkey
"""

SOURCE["park"] = """
buy an all-day ride pass~ride pass|exchange these tokens for a prize~exchange tokens|reserve a spot at the magic show~magic show|rent a locker for the afternoon~rent locker
check my ride ticket~check ticket|show us where the line ends~line end|explain how the wristbands work~wristbands|help us find the photo booth~photo booth
ride the Ferris wheel~Ferris wheel|watch the afternoon parade~afternoon parade|try the bumper cars~bumper cars|choose a horse on the carousel~choose a horse
sort the prize tickets~prize tickets|check the ride schedule~ride schedule|restock the game booths~stock booths|sweep the parade route~sweep route
the ride is closed for maintenance~ride closed|my wristband has come loose~loose wristband|the prize machine is jammed~jammed machine|the parade has been postponed~delayed parade
the roll of ride tickets~ride tickets|the stuffed rabbit~stuffed rabbit|the souvenir cup~souvenir cup|the bag of game tokens~game tokens
under the roller coaster sign~coaster sign|outside the fun house~fun house|near the balloon stand~balloon stand|by the carousel exit~carousel exit
how tall you have to be to ride~height limit|when the fireworks start~fireworks time|which rides are open in the rain~rainy day rides|where to pick up the ride photos~ride photos
stay with our group~stay with group|wait for the ride to stop~wait for stop|hold on to your wristband~keep wristband|put your hat in my bag~pack hat
the lights on the Ferris wheel~wheel lights|the dragon at the head of the parade~parade dragon|the roller coaster loop~coaster loop|the painted horses on the carousel~carousel horses
"""

SOURCE["hospital"] = """
visit a family member~visit family|get a visitor pass~visitor pass|request a private room~private room|arrange an interpreter~interpreter
show me the way to the ward~find ward|contact the nurse at the desk~contact nurse|spell the doctor's name~doctor spelling|explain the visiting rules~visiting rules
write a get-well card~get-well card|find a quiet spot to wait~quiet spot|walk around the hospital garden~garden walk|check the visiting hours~check hours
check the visitor log~visitor log|restock the linen cart~linen cart|update the ward directory~ward directory|prepare the family waiting area~family waiting room
the elevator is out of service~broken elevator|the room number has changed~new room number|the visitor badge is damaged~damaged badge|the hallway sign is hard to read~unclear sign
the bag of clean clothes~clean clothes|the visitor badge~visitor badge|the folder of admission papers~admission papers|the card we made for Grandpa~Grandpa's card
by the hospital information desk~information desk|outside the family lounge~family lounge|near the garden entrance~garden entrance|across from the hospital gift shop~hospital shop
where visitors should check in~visitor check-in|which elevator goes to the ward~ward elevator|when visiting hours end~visiting hours|how to reach the interpreter~interpreter contact
keep your voice down in the ward~quiet ward|leave the buttons alone~leave buttons|wait outside until we're invited in~wait outside|give people room to pass~let people pass
the flowers in the hospital garden~hospital flowers|the paper stars above the play area~paper stars|the waterfall in the courtyard~courtyard waterfall|the mosaic beside the elevators~elevator mosaic
"""

SOURCE["university"] = """
attend a sample lecture~sample lecture|register for an evening class~evening class|tour the student residence~dorm tour|meet an academic adviser~academic adviser
explain the course requirements~course requirements|check my enrollment status~enrollment|send me the reading list~reading list|point me toward the lecture hall~lecture hall
explore the campus~explore campus|practice our presentation~presentation|look through the course catalog~course catalog|compare our lecture notes~compare notes
post the seminar schedule~seminar schedule|prepare the lab handouts~lab handouts|set up the lecture projector~set up projector|answer questions at the welcome desk~welcome desk
my classes overlap~clashing classes|the lecture room has changed~new lecture room|the microphone keeps cutting out~faulty mic|the course is already full~full course
the campus guide~campus guide|the student ID card~student ID|the folder of lecture notes~lecture notes|the USB drive with our slides~USB slides
by the campus clock tower~clock tower|outside the science building~science building|near the student center~student center|at the edge of the main lawn~main lawn
when registration opens~registration|which courses have lab sessions~lab sessions|where to submit the application~application|how many credits this course is worth~course credits
wait until the speaker finishes~listen to speaker|ask before taking a photo~photo permission|stay with the campus guide~stay with guide|save your questions for the end~save questions
the telescope in the observatory~telescope|the ivy on the brick walls~ivy walls|the robot built by the students~student robot|the fountain outside the library~library fountain
"""

SOURCE["farm"] = """
pick a basket of strawberries~pick strawberries|join the morning farm tour~morning tour|buy eggs straight from the farm~fresh eggs|try milking a cow~milk a cow
show us how to pick ripe fruit~ripe fruit|weigh our basket of peaches~weigh peaches|point us toward the orchard~find orchard|tell us about the harvest~harvest news
walk through the apple orchard~orchard walk|choose a pumpkin for the porch~porch pumpkin|watch the sheepdogs at work~watch sheepdogs|collect fallen leaves for a craft~collect leaves
gather eggs from the henhouse~gather eggs|check the orchard fence~check fence|load the hay onto the wagon~load hay|water the vegetable beds~water vegetables
the gate won't latch~loose gate|the hose has sprung a leak~leaking hose|the wheelbarrow has a flat tire~wheelbarrow tire|some apples are bruised~bruised apples
the basket for berries~berry basket|the pair of gardening gloves~garden gloves|the carton of fresh eggs~egg carton|the straw hat with a wide brim~straw hat
by the barn doors~barn doors|near the farm stand~farm stand|at the entrance to the corn maze~corn maze|under the old apple tree~apple tree
which fruit is ready to pick~ready to pick|when the tractor ride starts~tractor ride time|where to wash the vegetables~wash vegetables|how much a basket of berries costs~berry price
walk between the rows of plants~walk between rows|leave the animals' food alone~leave feed|ask the farmer before picking fruit~ask to pick|wash the dirt off your boots~clean boots
the scarecrow in the cornfield~scarecrow|the newborn lamb~newborn lamb|the sunflowers beside the barn~barn sunflowers|the green tractor on the hill~green tractor
"""

SOURCE["mall"] = """
try on this jacket~try jacket|exchange these shoes for a bigger size~larger shoes|use my reward points~reward points|pick up an online order~online pickup
check the stockroom for another size~another size|remove the security tag~remove tag|print a gift receipt~gift receipt|wrap this as a gift~gift wrap
look for a present for Mom~Mom's present|try the new food court~food court|compare prices at the other store~compare prices|visit the rooftop garden~rooftop garden
dress the window mannequins~dress mannequins|fold the shirts on display~fold shirts|update the sale signs~sale signs|put the shoes back in pairs~pair shoes
the zipper on this jacket is broken~broken zipper|the discount hasn't been applied~missing discount|these shoes are different sizes~mismatched shoes|the fitting rooms are all occupied~busy fitting rooms
the store directory~store directory|the gift card~store gift card|the bag from the shoe store~shoe bag|the receipt for the jacket~jacket receipt
by the mall fountain~mall fountain|outside the toy store~toy store|near the cinema entrance~cinema entrance|under the glass roof~glass roof
where the fitting rooms are~fitting rooms|when the shops close~store hours|whether this color comes in my size~color in my size|how long I have to return this~return window
keep the receipt in the bag~keep receipt|put the toy back on the shelf~return toy|tell me before you leave the store~tell me first|choose something within our budget~stay in budget
the moving display in the window~moving display|the huge clock in the atrium~atrium clock|the mural above the food court~food court mural|the tower of gift boxes~gift tower
"""

SOURCE["abroad"] = """
get a map in English~English map|book a boat tour of the harbor~harbor cruise|buy a ticket to the aquarium~aquarium ticket|join the coral reef tour~reef tour
translate this sign~translate sign|mark the ferry terminal on the map~ferry terminal|recommend a local seafood dish~local seafood|show us the way to the shark tunnel~shark tunnel
explore the old harbor~old harbor|visit the jellyfish gallery~jellyfish gallery|watch the divers feed the fish~watch divers|try a few words in the local language~local words
check the aquarium tickets~check tickets|translate the visitor guide~translate guide|update the ferry timetable~ferry timetable|prepare the underwater cameras~waterproof cameras
the last ferry has left~missed ferry|my phone has no signal~no signal|the audio guide is in another language~guide language|the aquarium tunnel is closed~closed tunnel
the bilingual travel guide~travel guide|the ferry ticket~ferry ticket|the little phrase book~phrase book|the souvenir from the aquarium~aquarium souvenir
beside the harbor clock~harbor clock|outside the aquarium~aquarium entrance|by the ferry ticket office~ferry office|near the statue of the sailor~sailor statue
which ferry goes back to the city~city ferry|when the aquarium opens~aquarium hours|whether the tour is in English~English tour|where to buy a local travel pass~local pass
say hello in the local language~local greeting|keep the camera strap around your wrist~camera strap|look for the blue fish~blue fish|wait for the others at the exit~wait at exit
the rays gliding above us~gliding rays|the tiny seahorse~tiny seahorse|the lighthouse across the harbor~harbor lighthouse|the glowing jellyfish~glowing jellyfish
"""

# One location-specific prompt per role.
LOCAL_CUES = {
    "cafe": """
Welcome to Maple Café. What can I get started for you?|Café · Plans for today
Can I do anything before I finish your order?|Café · A helping hand
How shall we spend our coffee break?|Café · An activity together
The morning rush is coming. What's on your list?|Café · Tasks to finish
Something wrong at the coffee counter?|Café · A problem
Are we missing any coffee or tea supplies?|Café · Belongings
I'm on my way to the café. Where can I find you?|Café · Meeting spot
Any questions about what we serve here?|Café · Questions
Dad, what should I remember when I have my drink?|Café · A reminder
Did anything in the café catch your eye?|Café · Something you saw
""",
    "home": """
You've got the afternoon off. Any plans for the apartment?|Home · Plans for today
Anything I can help with around the house?|Home · A helping hand
What can we do at home on a rainy day?|Home · An activity together
Which chores are you taking care of today?|Home · Tasks to finish
What's gone wrong in the apartment?|Home · A problem
Are you looking for something in the house?|Home · Belongings
I'm almost home. Where should I meet you?|Home · Meeting spot
What would you like to know about the apartment?|Home · Questions
Dad, how can I help keep our home tidy?|Home · A reminder
What stood out on your first visit to our home?|Home · Something you saw
""",
    "market": """
Welcome to Fresh Market. How can I help?|Market · Plans for today
Is there anything I can do for you before checkout?|Market · A helping hand
What's next on our shopping trip?|Market · An activity together
What are you working on at the market today?|Market · Tasks to finish
Did you spot a problem with the groceries?|Market · A problem
Have we got all we need for shopping?|Market · Belongings
I'm at the supermarket now. Where should I go?|Market · Meeting spot
What do you need to know before you shop?|Market · Questions
Dad, what's our supermarket rule again?|Market · A reminder
Was there anything special on display at the market?|Market · Something you saw
""",
    "inn": """
Welcome to Harbor Inn. What can we arrange for you?|Inn · Plans for today
Can I help make your stay more comfortable?|Inn · A helping hand
What could we do now that we're at the inn?|Inn · An activity together
What's your first job on the morning shift at the inn?|Inn · Tasks to finish
Is there a problem with your stay?|Inn · A problem
Have we packed everything from the room?|Inn · Belongings
I'm checking in at the inn. Where shall I meet you?|Inn · Meeting spot
What would you like to know about your stay?|Inn · Questions
Dad, what do I have to remember at the inn?|Inn · A reminder
What do you remember about Harbor Inn?|Inn · Something you saw
""",
    "bakery": """
What can we do for you at Honey Bakery today?|Bakery · Plans for today
Do you have any special requests for the baker?|Bakery · A helping hand
What could we do while we're at the bakery?|Bakery · An activity together
What's next for you in the bakery kitchen?|Bakery · Tasks to finish
Is something wrong with the baking or the orders?|Bakery · A problem
Are all the baking supplies here?|Bakery · Belongings
I'm coming to pick up the cake. Where should I meet you?|Bakery · Meeting spot
Do you have a question for our baker?|Bakery · Questions
Dad, what do I need to do at the bakery?|Bakery · A reminder
Which part of our bakery display did you like?|Bakery · Something you saw
""",
    "clinic": """
You're at the clinic desk. How can I help?|Clinic · Plans for today
Do you need help with your visit?|Clinic · A helping hand
We've got time before the doctor sees us. Any ideas?|Clinic · An activity together
What are you doing to get the clinic ready?|Clinic · Tasks to finish
Was there a problem checking in at the clinic?|Clinic · A problem
Is something missing from your clinic bag?|Clinic · Belongings
I'm at the clinic now. Where will I find you?|Clinic · Meeting spot
What do you need to know about your visit?|Clinic · Questions
Dad, what should I do while we wait for the doctor?|Clinic · A reminder
What did you notice in the waiting area?|Clinic · Something you saw
""",
    "school": """
Welcome to Oak School. How can I help you today?|School · Plans for today
Is there something the school can help with?|School · A helping hand
What could we work on after school?|School · An activity together
What are you getting ready for class?|School · Tasks to finish
Did something go wrong at school?|School · A problem
Do you have everything for the school day?|School · Belongings
I'm at the school to pick you up. Where are you?|School · Meeting spot
Any questions about school life here?|School · Questions
Dad, what should I remember in class?|School · A reminder
What did you notice in your classroom?|School · Something you saw
""",
    "garage": """
You've reached the service desk. What can I do for you?|Garage · Plans for today
Can our mechanic do anything for you?|Garage · A helping hand
What can we check together at the garage?|Garage · An activity together
What's on your list at the garage today?|Garage · Tasks to finish
What seems to be wrong with the vehicle?|Garage · A problem
Have we got all the things we need for the garage?|Garage · Belongings
I'm bringing the car in. Where can I find you?|Garage · Meeting spot
What would you like to ask our service team?|Garage · Questions
Dad, what should I remember around the bikes?|Garage · A reminder
What did you see in the garage that stood out?|Garage · Something you saw
""",
    "bank": """
Good morning. How can we help with your banking today?|Bank · Plans for today
Do you need me to help at the counter?|Bank · A helping hand
Can we do something together to learn about money?|Bank · An activity together
What's on your list before the bank opens?|Bank · Tasks to finish
Are you having trouble with the machines or paperwork?|Bank · A problem
Do you have everything for your bank visit?|Bank · Belongings
I'm almost at the bank. Where will you be?|Bank · Meeting spot
Anything you need to know about this branch?|Bank · Questions
Dad, what should I do while we're at the bank?|Bank · A reminder
Which detail at the bank did you find interesting?|Bank · Something you saw
""",
    "library": """
Welcome to the public library. What do you need today?|Library · Plans for today
Can a librarian help you with anything?|Library · A helping hand
What could we do on our library visit?|Library · An activity together
What can you do on your library shift?|Library · Tasks to finish
Did you find a problem with a book or the catalog?|Library · A problem
Have we got everything for the library?|Library · Belongings
I'll meet you at the library. Which spot is best?|Library · Meeting spot
What would you like to ask about the library?|Library · Questions
Dad, what should I remember around the books?|Library · A reminder
Was there anything worth seeing at the library?|Library · Something you saw
""",
    "florist": """
What can we arrange for you at the flower shop?|Florist · Plans for today
Do you have a special request for the florist?|Florist · A helping hand
What can we make or choose at the flower shop?|Florist · An activity together
What still needs doing at the flower shop?|Florist · Tasks to finish
What happened to the flowers or the order?|Florist · A problem
Are we missing any supplies for the flowers?|Florist · Belongings
I'm picking up a bouquet. Where should we meet?|Florist · Meeting spot
Questions about the flowers or delivery?|Florist · Questions
Dad, what should I do around these flowers?|Florist · A reminder
Which part of the flower display caught your attention?|Florist · Something you saw
""",
    "diner": """
Welcome to Sunset Diner. How can I help?|Diner · Plans for today
Can I get you anything else for your meal?|Diner · A helping hand
What should we try at this diner?|Diner · An activity together
What are you doing to get the diner ready?|Diner · Tasks to finish
Was there a problem with your meal or your table?|Diner · A problem
Have we got everything we need for lunch?|Diner · Belongings
I'll be at the diner shortly. Where can I meet you?|Diner · Meeting spot
Is there anything you want to know before we eat?|Diner · Questions
Dad, what's the polite thing to do at the table?|Diner · A reminder
What did you like looking at in the diner?|Diner · Something you saw
""",
    "post": """
What postal service do you need today?|Post office · Plans for today
Can I help you get that parcel ready?|Post office · A helping hand
What shall we do before we mail this?|Post office · An activity together
What are you doing on today's mail shift?|Post office · Tasks to finish
What's the problem with the mail?|Post office · A problem
Are any mailing supplies missing?|Post office · Belongings
I'm coming to the post office. Where should we meet?|Post office · Meeting spot
Anything you want to ask about sending mail?|Post office · Questions
Dad, what should I do with this letter?|Post office · A reminder
What caught your attention at the post office?|Post office · Something you saw
""",
    "museum": """
Welcome to our museum. How can we help you explore?|Museum · Plans for today
Is there anything our guide can do for you?|Museum · A helping hand
What would be fun to see at the museum?|Museum · An activity together
What needs doing before visitors arrive?|Museum · Tasks to finish
What went wrong on your museum visit?|Museum · A problem
Do you have all your things for the exhibition?|Museum · Belongings
I'm heading to the museum. Where should I wait?|Museum · Meeting spot
Any questions before your museum tour?|Museum · Questions
Dad, how should I behave in the gallery?|Museum · A reminder
Which part of the museum was most memorable?|Museum · Something you saw
""",
    "station": """
How can we help you with your journey today?|Station · Plans for today
Can I help you get ready for your train?|Station · A helping hand
What can we do while we wait for our train?|Station · An activity together
What's your next job at the station?|Station · Tasks to finish
Are you having trouble at the station?|Station · A problem
Do you have everything for the train ride?|Station · Belongings
I'm nearly at the station. Where should we meet?|Station · Meeting spot
Do you need any travel information?|Station · Questions
Dad, what should I keep in mind at the station?|Station · A reminder
What did you notice on our visit to the station?|Station · Something you saw
""",
    "beach": """
Welcome to the beach rental hut. What can we arrange?|Beach · Plans for today
Do you need a hand here on the beach?|Beach · A helping hand
What should we do down by the water?|Beach · An activity together
What do you need to do on beach duty?|Beach · Tasks to finish
Is there a problem down at the beach?|Beach · A problem
Did we pack everything for the beach?|Beach · Belongings
I'll meet you on the beach. Where will you wait?|Beach · Meeting spot
Do you need to know anything about this beach?|Beach · Questions
Dad, what should I remember at the seaside?|Beach · A reminder
What caught your eye by the sea?|Beach · Something you saw
""",
    "forest": """
Welcome to the ranger station. How can I help?|Forest · Plans for today
Need help getting ready for camp?|Forest · A helping hand
What should we do in the woods today?|Forest · An activity together
What's on your list around the campground?|Forest · Tasks to finish
What happened out in the woods?|Forest · A problem
Is any camping gear missing?|Forest · Belongings
I'm at the campground. Where should I find you?|Forest · Meeting spot
Is there anything you want to ask the ranger?|Forest · Questions
Dad, what should I do on our camping trip?|Forest · A reminder
What do you remember seeing in the forest?|Forest · Something you saw
""",
    "airport": """
Welcome to the check-in desk. How can I help?|Airport · Plans for today
Need any help before your flight?|Airport · A helping hand
What can we do before we board?|Airport · An activity together
What are you handling at the terminal today?|Airport · Tasks to finish
What's gone wrong with your trip?|Airport · A problem
Have we packed all our flight essentials?|Airport · Belongings
I'm arriving at the airport. Where can I meet you?|Airport · Meeting spot
Any questions about getting through the airport?|Airport · Questions
Dad, what do I need to remember when we fly?|Airport · A reminder
What did you like looking at from the terminal?|Airport · Something you saw
""",
    "zoo": """
What can we help you with at the zoo office?|Zoo · Plans for today
Can I help you plan your zoo visit?|Zoo · A helping hand
What should we see at the zoo next?|Zoo · An activity together
Which jobs are you doing at the zoo today?|Zoo · Tasks to finish
Is there a problem on your zoo visit?|Zoo · A problem
Have we got all our things for the zoo?|Zoo · Belongings
I'm coming to the zoo. Where will you be?|Zoo · Meeting spot
What are you curious about at the zoo?|Zoo · Questions
Dad, how should I act around the animals?|Zoo · A reminder
Which animals did you enjoy watching?|Zoo · Something you saw
""",
    "park": """
Welcome to the amusement park. How can I help?|Theme park · Plans for today
Can I help you with anything at the park?|Theme park · A helping hand
Which attraction shall we try next?|Theme park · An activity together
What's your job before the park opens?|Theme park · Tasks to finish
Something wrong with your visit to the park?|Theme park · A problem
Do you have everything for the rides and games?|Theme park · Belongings
Where in the amusement park should we meet?|Theme park · Meeting spot
What would you like to know about our attractions?|Theme park · Questions
Dad, what should I keep in mind on the rides?|Theme park · A reminder
What was the most colorful thing in the park?|Theme park · Something you saw
""",
    "hospital": """
Welcome to hospital reception. How may I help you?|Hospital · Plans for today
What can I help you with at the hospital?|Hospital · A helping hand
How can we pass the time before visiting hours?|Hospital · An activity together
What are you preparing for visitors to the ward?|Hospital · Tasks to finish
Did something go wrong on the way to the ward?|Hospital · A problem
Do we have everything for our hospital visit?|Hospital · Belongings
I'm on my way to the hospital. Where will we meet?|Hospital · Meeting spot
What would you like to know about visiting a patient?|Hospital · Questions
Dad, what should I remember in the hospital?|Hospital · A reminder
What did you enjoy looking at in the hospital?|Hospital · Something you saw
""",
    "university": """
Welcome to the university. What are you here to do?|Campus · Plans for today
Can anyone in the department help you?|Campus · A helping hand
What should we do on campus today?|Campus · An activity together
What's on your list at the university?|Campus · Tasks to finish
What's the problem with your class?|Campus · A problem
Have we got all our things for campus?|Campus · Belongings
I'm coming to the university. Where can we meet?|Campus · Meeting spot
What are you still wondering about the courses?|Campus · Questions
Dad, what should I do on the campus tour?|Campus · A reminder
What was the most interesting sight on campus?|Campus · Something you saw
""",
    "farm": """
Welcome to our farm. What would you like to try?|Farm · Plans for today
Do you need help from someone on the farm?|Farm · A helping hand
What could we do out here on the farm?|Farm · An activity together
Which farm chores are yours today?|Farm · Tasks to finish
Is something wrong out on the farm?|Farm · A problem
Did we bring back everything from the farm?|Farm · Belongings
I'm at the farm now. Where can I meet you?|Farm · Meeting spot
Anything you'd like to ask before picking fruit?|Farm · Questions
Dad, what should I remember on the farm?|Farm · A reminder
What will you remember about the farm?|Farm · Something you saw
""",
    "mall": """
Welcome to our store. What are you here for?|Mall · Plans for today
Can our sales team give you a hand?|Mall · A helping hand
What should we do while we're at the mall?|Mall · An activity together
What's left to do on the sales floor?|Mall · Tasks to finish
Have you run into a problem while shopping?|Mall · A problem
Do you have all our things from the mall?|Mall · Belongings
I'm meeting you at the mall. Where will you be?|Mall · Meeting spot
What would you like to ask before you buy?|Mall · Questions
Dad, what should I do while we're shopping?|Mall · A reminder
What stood out most at the shopping mall?|Mall · Something you saw
""",
    "abroad": """
Welcome to the harbor information desk. How can I help?|Harbor · Plans for today
Can our local guide do anything for you?|Harbor · A helping hand
What shall we try on our trip abroad?|Harbor · An activity together
What's on your list as a guide at the harbor?|Harbor · Tasks to finish
Has anything gone wrong on your trip abroad?|Harbor · A problem
Do we have everything from our day by the harbor?|Harbor · Belongings
I'm near the waterfront. Where can we meet?|Harbor · Meeting spot
Any questions about getting around the harbor area?|Harbor · Questions
Dad, what should I remember on this trip abroad?|Harbor · A reminder
What did you notice at the aquarium or the harbor?|Harbor · Something you saw
""",
}

# Choose a compatible form for the local prompt to preserve the speech act.
COMPATIBLE = (
    {0, 2, 3, 4, 5, 6}, {0, 2, 3, 5, 7}, {0, 1, 2, 4}, {1, 2, 3, 6},
    {0, 1, 2, 3, 5, 6, 7}, {0, 1, 4}, {0, 1, 5},
    {0, 1, 2, 3, 6}, {0, 2, 3}, {0, 4},
)


def parse_place(name, body):
    rows = body.strip().splitlines()
    if len(rows) != len(PATTERNS):
        raise ValueError(f"{name} needs {len(PATTERNS)} source rows")
    pairs = []
    for i, row in enumerate(rows):
        chunks = row.split("|")
        if len(chunks) != 4:
            raise ValueError(f"{name} row {i} needs four phrase and topic pairs")
        parsed = [chunk.split("~") for chunk in chunks]
        if any(len(pair) != 2 or not all(pair) for pair in parsed):
            raise ValueError(f"{name} row {i} needs a topic for every phrase")
        pairs.append(parsed)
    return pairs


def generate():
    templates = [[row.split("|") for row in role.splitlines()] for role in PATTERNS]
    data = {}
    for location, (name, source) in enumerate(SOURCE.items()):
        rows = parse_place(name, source)
        local = [line.split("|") for line in LOCAL_CUES[name].strip().splitlines()]
        entries = []
        # Each set of ten exercises rotates through all ten grammatical roles.
        # Cycle all forty concrete phrases before revisiting one in a new form.
        for turn in range(5):
            for group in range(4):
                for role in range(10):
                    item = (group + role + location) % 4
                    en, topic = rows[role][item]
                    picks = [(location + role + 2*item + 3*t) % len(templates[role])
                             for t in range(5)]
                    index = picks[turn]
                    cue, context, form, intent = templates[role][index]
                    preferred = next(n for n in picks if n in COMPATIBLE[role])
                    if index == preferred:
                        cue, context = local[role]
                    if form.startswith("#") or ". #" in form or "? #" in form:
                        en = en[0].upper() + en[1:]
                    entries.append([form.replace("#", en), f"{intent} · {topic}", cue, context])
        data[name] = entries
    return data


def encode(data):
    # One exercise per line makes revisions easy to review.
    groups = []
    for name, entries in data.items():
        lines = [json.dumps(entry, ensure_ascii=False) for entry in entries]
        groups.append('  "' + name + '": [\n    ' + ',\n    '.join(lines) + '\n  ]')
    return '{\n' + ',\n'.join(groups) + '\n}\n'


if __name__ == "__main__":
    payload = generate()
    out = Path(__file__).resolve().parents[1] / "data" / "expressions.json"
    out.write_text(encode(payload), encoding="utf-8")
    print(f"Generated {sum(map(len, payload.values()))} expressions across {len(payload)} places")

