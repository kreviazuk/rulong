"""Build the English Maple Bay practice conversations.

Source rows use NPC line | Listening clue | player's intent | player reply.
Groups of five share a topic. Choice construction uses other topics at the
same venue, so the alternatives are fluent yet express different intentions.
"""
import json
import re
from pathlib import Path

VENUES = (
    "cafe", "home", "market", "inn", "bakery", "clinic", "school", "garage",
    "bank", "library", "florist", "diner", "post", "museum", "station", "family",
)
SCRIPTS = {}


def scene(name, text):
    if name != VENUES[len(SCRIPTS)]:
        raise ValueError(f"Unexpected scene {name!r}")
    groups = text.strip().split("\n\n")
    for group in groups:
        if len(group.splitlines()) != 5:
            raise ValueError(f"{name} needs five lines per topic: {group}")
    SCRIPTS[name] = [line.split("|") for group in groups for line in group.splitlines()]


scene("cafe", """
Who's opening the café with you?|Who's · opening · café|Mia · morning · shift|Mia and I are on the morning shift.
What do you do first when you get here?|First · here|Wash · hands · apron|I wash my hands and put on my apron.
Do we have enough clean cups for the rush?|Enough · clean · rush|Bring · out · case|I'll bring out another tray just in case.
Which sign goes outside today?|Sign · goes · today|Put · out · leaf|Let's put out the one with the maple leaf.
Is the patio ready for guests?|Patio · ready · guests|Almost · chairs · off|Almost. The chairs still need drying off.

How do you greet someone at the counter?|Greet · someone · counter|Good · morning|Good morning! What can I get you?
What size did the guest ask for?|Size · guest · ask|Asked · small · latte|She asked for a small iced latte.
Did he say here or to go?|Say · here|Brought · own · cup|To go, but he brought his own cup.
What name should I write on this cup?|Name · write · cup|Sam · that's · S-A-M|Just Sam. That's S-A-M.
Could you read that order back to me?|Read · order · back|Black · tea · lattes|One black tea and two oat lattes.

Where do we keep the decaf beans?|Keep · decaf · beans|They're · jar · label|They're in the jar with the blue label.
How much syrup goes in this drink?|Much · syrup · drink|Guest · asked · pump|The guest asked for just one pump.
Is that milk for the hot chocolate?|Milk · hot · chocolate|No · cappuccino|No, it's for the cappuccino.
What's that lovely smell?|What's · lovely · smell|Coffee · ground|It's the coffee I just ground.
How's your latte art coming along?|How's · latte · along|Finally · heart|I can finally make a heart!

Could you take over the register for a minute?|Register · minute|Sure · time|Sure, take your time.
Where's the line supposed to start?|Where's · line · start|By · floor · case|By the floor sticker next to the display case.
Someone left a scarf on that chair.|Someone · left · chair|Put · lost · found|I'll put it in the lost and found.
What should I do with this extra spoon?|Extra · spoon|Leave · beside · stirrers|Just leave it beside the stirrers.
Do you know who ordered the mint tea?|Know · who · tea|Man · sitting · window|The man sitting by the window did.

The napkin holder is nearly empty.|Napkin · holder · empty|Grab · fresh · back|I'll grab a fresh pack from the back.
Could you check the tables upstairs?|Check · tables · upstairs|Sure · bring · too|Sure. I'll bring down the empty plates, too.
The floor by the sink is wet.|Floor · by · wet|Mop · wet · sign|I'll get the mop and the wet floor sign.
Which bin do the empty cans go in?|Bin · empty · cans|Use · recycling · bottles|Use the recycling bin next to the glass bottles.
What's left on the cleaning list?|What's · left · list|Wiping · down · board|Just wiping down the menu board.

What was the busiest part of your shift?|Busiest · part · shift|Half · hour · lunch|The half hour just before lunch.
What do you like most about working here?|Most · working · here|Learning · regulars · drinks|I like learning our regulars' favorite drinks.
Can you show me how to close the blinds?|Show · close · blinds|Gently · twist · left|Gently twist the rod on the left.
Did you leave a note for the evening crew?|Leave · note · crew|Yes · reminded · bags|Yes, I reminded them to restock the tea bags.
How did your first try at steaming milk go?|First · try · milk|Bit · messy · fun|It was a bit messy, but I had fun!
""")


scene("home", """
Which apartment are you looking for?|Apartment · looking|End · hall · floor|The one at the end of the hall on the third floor.
Would you like to see the balcony first?|See · balcony · first|Yes · see · gets|Yes, I'd like to see how much sun it gets.
What matters most to you in a home?|Matters · most · home|Love · quiet · read|I'd love a quiet corner where I can read.
Do you prefer a shower or a bathtub?|Prefer · shower · bathtub|Shower · works · best|A shower works best for me.
Is there room for your desk by the window?|Room · desk · window|Measure · wall · first|I'll need to measure that wall first.

Which part of the lease is unclear?|Part · lease · unclear|Question · pet · policy|I have a question about the pet policy.
Have you rented a place on your own before?|Rented · place · before|I've · always · someone|I've always shared a place with someone.
Do you have questions about the utilities?|Questions · utilities|Heating · billed · separately|Is heating billed separately?
How would you like to reach the landlord?|Reach · landlord|Texting · easiest|Texting is easiest for me.
Have you gone through the move-in checklist?|Gone · through · checklist|Noticed · keys · aren't|I noticed the keys aren't on it.

What's wrong with the kitchen faucet?|What's · wrong · faucet|Keeps · dripping · off|It keeps dripping even when it's turned off.
When did you first hear that buzzing sound?|First · hear · sound|Last · night · kicked|Last night, when the fridge kicked on.
Does the front door stick every time?|Does · front · time|Only · rains|Only when it rains.
Can you describe the mark on the ceiling?|Describe · mark · ceiling|There's · small · light|There's a small brown spot next to the light.
When would be a good time to check the heater?|Good · time · heater|Home · tomorrow · morning|I should be home tomorrow morning.

Is it your turn to do the laundry?|Turn · laundry|Yes · start · towels|Yes, I'll start with the towels.
Where should I hang these shirts?|Hang · these · shirts|Use · drying · balcony|You can use the drying rack on the balcony.
Are you done with the vacuum cleaner?|Done · vacuum · cleaner|Not · yet · left|Not yet. I have one rug left.
Would you rather cook or wash the dishes?|Rather · cook · dishes|Dishes · better · cook|I'll do the dishes. You're the better cook.
What day do we put the trash out?|Day · put · out|Tuesday · night · pickup|Tuesday night, for the Wednesday morning pickup.

Did you meet the neighbors across the hall?|Meet · neighbors · hall|Yes · chatted · elevator|Yes, we chatted in the elevator.
How do you feel about our quiet hours?|Feel · quiet · hours|Suit · bed · early|They suit me. I go to bed early.
Is this your package by the mailboxes?|Package · by · mailboxes|No · label · floor|No, the label says second floor.
Do you mind if I practice the piano now?|Mind · practice · piano|Wait · until · wakes|Could you wait until the baby wakes up?
Where can visitors leave their bikes?|Visitors · leave · bikes|There's · bike · courtyard|There's a bike rack in the courtyard.

What makes this room feel like home?|Makes · room · home|Those · family · wall|Those family photos on the wall.
What shall we grow on the windowsill?|Grow · windowsill|Basil · pasta|How about some basil for our pasta?
Who gets to choose the movie tonight?|Who · gets · tonight|Little · sister's · turn|It's my little sister's turn.
Why did you move the sofa over here?|Why · move · here|Everyone · see · outside|Now everyone can see the trees outside.
What's your favorite sound in the morning?|What's · favorite · morning|Love · sound · roof|I love the sound of rain on the roof.
""")


scene("market", """
Do you need a basket or a cart?|Basket · cart|Basket · fine · things|A basket is fine. I only need a few things.
Can I help you find something?|Help · find · something|Aisle · baking · supplies|Which aisle has the baking supplies?
Are you shopping for a special occasion?|Shopping · special · occasion|Planning · picnic · park|We're planning a picnic in the park.
Would you like a store map?|Store · map|Yes · first · here|Yes, please. It's my first time here.
Did you bring your shopping list?|Bring · shopping · list|Right · here · phone|I did. It's right here on my phone.

How ripe would you like your bananas?|Ripe · bananas|Slightly · green · weekend|Slightly green, so they'll keep until the weekend.
Do you want loose apples or a bag?|Loose · apples · bag|Pick · out · myself|I'd like to pick out three myself.
What are you making with those tomatoes?|Making · those · tomatoes|Simple · sauce · pasta|A simple sauce for pasta.
Have you weighed the grapes yet?|Weighed · grapes · yet|Not · yet · scale|Not yet. Where's the scale?
Which of these pears looks best to you?|These · pears · best|Yellow · by · hand|The yellow one by your hand.

What kind of rice are you after?|Kind · rice · after|Short-grain · rice · porridge|Short-grain rice for porridge.
Would you like the larger jar?|Larger · jar|Small · fits · better|The small one fits my cupboard better.
Is this the cereal you usually get?|Cereal · usually|Usually · no · sugar|I usually get the one with no added sugar.
Which soup are you looking at?|Soup · looking|Mushrooms|The one with mushrooms on the can.
Are you looking for a particular brand?|Looking · particular · brand|Any · brand · oats|Any brand of plain oats will do.

How many eggs do you need?|Many · eggs|Half · dozen · plenty|Half a dozen should be plenty.
Are you checking the date on the yogurt?|Checking · date · yogurt|Yes · print · read|Yes, the print is tiny and hard to read.
What kind of cheese goes in your sandwiches?|Kind · cheese · sandwiches|Mild · cheddar|I like a mild cheddar.
Is there anything else you need from the freezer?|Anything · else · freezer|Bag · frozen · peas|Just a bag of frozen peas.
Do you want sliced meat or a whole piece?|Sliced · meat · piece|Thin · slices · wraps|Thin slices for wraps, please.

Would you like to use the self-checkout?|Use · self-checkout|Prefer · checkout · cashier|I'd prefer a checkout with a cashier.
Do you have your own bags?|Own · bags|Yes · cloth · backpack|Yes, I have two cloth bags in my backpack.
Is everything on the belt yours?|Everything · belt · yours|Only · blue · divider|Only up to the blue divider.
Could you turn that box around for me?|Turn · box · around|Course · barcode · bottom|Of course. The barcode is on the bottom.
Do you want a paper receipt?|Paper · receipt|Yes · keep · spending|Yes, I keep them to track my spending.

Should I pack the soap with the groceries?|Pack · soap · groceries|Pack · soap · separately|Please pack the soap separately.
Can those boxes go on top?|Those · boxes · top|Yes · keep · strawberries|Yes, but please keep them off the strawberries.
Is there a problem with that carton?|Problem · carton|Corner · seems · leaking|One corner seems to be leaking.
Did you forget anything today?|Forget · anything · today|Nearly · forgot · food|I nearly forgot the cat food!
How do you get your shopping home?|Shopping · home|Use · little · wheels|I use a little cart with wheels.
""")


scene("inn", """
How was your trip to Maple Bay?|Trip · maple · bay|Smooth · views · lovely|It was smooth, and the views were lovely.
Are you traveling alone?|Traveling · alone|Here · cousin|I'm here with my cousin.
May I have the name on the reservation?|Name · reservation|Under · lin · L-I-N|It's under Lin. That's L-I-N.
Is this your first visit to our town?|First · visit · town|Came · once · family|I came once as a child with my family.
What brings you to the bay?|Brings · bay|Hoping · hike · trail|I'm hoping to hike the coastal trail.

Do you sleep better facing the street or the garden?|Sleep · better · garden|Light · sleeper · better|I'm a light sleeper, so the garden side is better.
Would you prefer one bed or two?|Prefer · bed|Single · beds · easier|Two single beds would be easier.
Are stairs a problem for you?|Stairs · problem|Suitcase · rather · elevator|With my suitcase, I'd rather take the elevator.
How do you like the room temperature?|Room · temperature|Little · warm · open|It's a little warm. Does the window open?
Do you need a desk in your room?|Desk · room|Yes · use · evenings|Yes, I use my laptop in the evenings.

Which door did you try with the key card?|Door · try · card|Side · door · stairs|The side door by the stairs.
Is your room number clear on the card sleeve?|Room · number · sleeve|Last · digit · eight|Is the last digit a six or an eight?
How many bags are you carrying?|Many · bags · carrying|Suitcase · small · backpack|One suitcase and a small backpack.
Would you like directions to the lounge?|Directions · lounge|Yes · same · reception|Yes, is it on the same floor as reception?
Did you see the Wi-Fi details in the room?|See · wi-fi · room|They're · card · mirror|I did. They're on a card by the mirror.

Are you an early riser?|Early · riser|Sleep · travel|I like to sleep in when I travel.
What do you usually have for breakfast?|Usually · breakfast|Bowl · cereal · fruit|A bowl of cereal and some fruit.
Do you need a high chair at breakfast?|High · chair · breakfast|Yes · little · girl|Yes, for my little girl, please.
Where would you like to sit this morning?|Sit · morning|Nice · out · porch|It's so nice out. I'd love to sit on the porch.
How did you find the tea station?|Find · tea · station|Liked · selection · teas|I liked the selection of loose-leaf teas.

Do you need anything for the room?|Anything · room|Another · bath · towel|Could I have another bath towel?
When would you like your room cleaned?|Room · cleaned|Out · after · lunch|I'll be out just after lunch.
Is there a problem with the shower?|Problem · shower|There's · little · pressure|There's very little water pressure.
Where did you last see your glasses?|Last · see · glasses|Think · left · nightstand|I think I left them on the nightstand.
Did the noise bother you last night?|Noise · bother · night|Only · heard · upstairs|I only heard a few footsteps upstairs.

How are you getting to the station?|Getting · station|Traveling · light · walk|I'm traveling light, so I'll walk.
What time do you plan to head out?|Time · plan · out|Aiming · leave · ten|I'm aiming to leave around ten.
Have you checked the closet for anything left behind?|Checked · closet · behind|Reminder · coat's · still|Thanks for the reminder. My coat's still in there!
Do you have a minute to share some feedback?|Minute · share · feedback|Especially · liked · lobby|I especially liked the reading nook in the lobby.
What will you remember most about your stay?|Remember · most · stay|Hearing · birds · morning|Hearing birds in the garden every morning.
""")


scene("bakery", """
What smells good to you today?|Smells · good · today|Those · cinnamon · amazing|Those cinnamon rolls by the door smell amazing.
Do you usually go for sweet or savory bread?|Usually · sweet · bread|Savory · especially · bread|Savory, especially cheese bread.
Are you looking for something for breakfast?|Looking · something · breakfast|Yes · roll|Yes, a roll I can take with me.
Have you tried sourdough before?|Tried · sourdough · before|Yes · love · taste|Yes, I love that slightly sour taste.
What kind of crust do you like?|Kind · crust|Thin · crispy|I like it thin and crispy.

Would you like the loaf sliced?|Loaf · sliced|Yes · thick · slices|Yes, thick slices, please.
What size loaf works for you?|Size · loaf · works|Small · loaf · fine|A small loaf is fine. There are just two of us.
How many rolls should go in this bag?|Many · rolls · bag|Four · bag · another|Four in this bag and the rest in another.
Which baguette caught your eye?|Baguette · caught · eye|Darker · back · shelf|The darker one at the back of the shelf.
Do you want a round loaf or a long one?|Round · loaf · long|Round · serve · soup|A round one. I'd like to serve soup in it.

What filling do you prefer in a pastry?|Filling · prefer · pastry|Apple · hint · cinnamon|Apple with a hint of cinnamon.
Would you like icing on the bun?|Icing · bun|No · icing · plain|No icing, thanks. I like it plain.
Do you want to mix and match the cookies?|Mix · match · cookies|Yes · each · flavor|Yes, two of each flavor, please.
Which muffin is for your friend?|Muffin · friend|Blueberry · oats · top|The blueberry one with oats on top.
Do you like your croissants warmed up?|Croissants · warmed|Prefer · them · temperature|I prefer them at room temperature.

What's the occasion for the cake?|What's · occasion · cake|Dad's · birthday|It's for my dad's birthday.
What would you like written on top?|Written · top|Write · love · top|Please write "We love you, Dad" on top.
How many people will be sharing it?|Many · people · sharing|Eight · including · children|About eight, including two children.
Any ideas for the decorations?|Any · ideas · decorations|Few · fresh · lovely|A few fresh strawberries would look lovely.
Would candles be useful?|Candles · useful|I've · got · home|I've got a box at home, thanks.

Would you like to see the ingredient list?|See · ingredient · list|Yes · check · sesame|Yes, I'd like to check for sesame.
Do you eat dairy products?|Eat · dairy · products|Looking · treat · butter|I'm looking for a treat without milk or butter.
Which grains do you prefer?|Grains · prefer|Rye · favorite|Rye is my favorite.
Why do you bake with bananas?|Why · bake · bananas|Help · keep · moist|They help keep the cake moist.
What gives your bread that golden color?|Gives · bread · color|Brush · top · wash|I brush the top with egg wash.

Is this box a gift?|Box · gift|Yes · new · neighbors|Yes, it's for my new neighbors.
How are you taking the pie home?|Taking · pie · home|Keep · flat · car|I need to keep it flat in the car.
Would a paper bag work for the crackers?|Paper · bag · crackers|Yes · lunch · them|Yes, I have a lunch box to put them in.
How soon do you plan to eat the bread?|Soon · plan · bread|Half · tonight · rest|I'll have half tonight and freeze the rest.
What do you do with leftover bread?|Leftover · bread|Crunchy · croutons · salads|I make crunchy croutons for salads.
""")


scene("clinic", """
Are you here for an appointment?|Here · appointment|Know · appointments · work|I'd like to know how appointments work.
Who is the visit for today?|Who · visit · today|Here · grandfather|I'm here with my grandfather.
May I check the spelling of your last name?|Check · spelling · name|Course · chen · C-H-E-N|Of course. It's Chen, C-H-E-N.
Have you been to this clinic before?|Been · clinic · before|Yes · few · ago|Yes, but that was a few years ago.
What time is on your reminder?|Time · reminder|Says · quarter · morning|It says a quarter past eleven in the morning.

Which day of the week works best for you?|Day · week · best|Usually · free · wednesdays|I'm usually free on Wednesdays.
Do you prefer mornings or afternoons?|Prefer · mornings · afternoons|Afternoons · better · mornings|Afternoons are better. I work mornings.
Would you like a reminder by email or text?|Reminder · by · text|Text · rarely · email|A text, please. I rarely check my email.
Do you need to change an existing appointment?|Change · existing · appointment|Move · back · week|Could I move it back a week?
Can you come in on short notice?|Short · notice|Yes · hour's · notice|Yes, with about an hour's notice.

Do you need help filling out the form?|Help · filling · form|Put · section|What should I put in this section?
Has your address changed since your last visit?|Address · changed · visit|Yes · moved · month|Yes, I moved last month.
Who should we contact in an emergency?|Who · contact · emergency|Contact · older · sister|Please contact my older sister.
Did you bring a photo ID?|Bring · photo · ID|Yes · driver's · license|Yes, will my driver's license do?
Would you like a paper copy of this form?|Paper · copy · form|Yes · records · home|Yes, I'd like one for my records at home.

Are you comfortable in this seat?|Comfortable · seat|Prefer · seat · armrests|I'd prefer a seat with armrests.
Do you need directions to the waiting area?|Directions · waiting · area|Yes · down · hallway|Yes, is it down this hallway?
Can you hear the names being called?|Hear · names · called|Not · well · closer|Not very well. I'll sit a little closer.
Did you bring anything to pass the time?|Bring · anything · time|Brought · book · puzzles|I brought a book of crossword puzzles.
Are you waiting for someone?|Waiting · someone|Waiting · mom · visit|I'm waiting for my mom to finish her visit.

What would you like to talk about today?|Talk · today|Haven't · been · lately|I haven't been sleeping well lately.
When did you first notice the cough?|First · notice · cough|Started · three · ago|It started about three days ago.
How would you describe the pain?|Describe · pain|Dull · ache · shoulder|It's a dull ache in my left shoulder.
Is there anything you'd like me to repeat?|Anything · you'd · repeat|Repeat · last · question|Could you repeat the last question?
Would you prefer to speak in private?|Prefer · speak · private|Yes · close · door|Yes, could we close the door, please?

How would you like to receive the report?|Receive · report|View · clinic · website|I'd like to view it on the clinic website.
Do you need a note for school?|Note · school|Yes · teacher · visit|Yes, my teacher needs a note about today's visit.
Has anyone shown you the way out?|Anyone · shown · out|Not · yet · reception|Not yet. Do I go past reception?
Would it help to have an interpreter next time?|Help · interpreter · time|Yes · feel · chinese|Yes, I feel more comfortable speaking Chinese.
Do you have any questions before you go?|Any · questions · before|Who · contact · questions|Who should I contact if I have more questions?
""")


scene("school", """
Are you here for the parent-teacher meeting?|Here · parent-teacher · meeting|Yes · room · grade|Yes, which room is for second grade?
Which class is your child in?|Class · child|She's · ms · class|She's in Ms. Lee's class.
Have you signed in at the front office?|Signed · front · office|Yes · visitor · badge|Yes, here's my visitor badge.
Did you have any trouble finding the classroom?|Any · trouble · classroom|Not · really · wall|Not really. I followed the arrows on the wall.
What would you like to discuss first?|Discuss · first|Hear · gets · classmates|I'd like to hear how he gets along with classmates.

How does she feel about school these days?|Does · feel · days|Looks · forward · day|She looks forward to art class every day.
What subjects does he talk about at home?|Subjects · does · home|He's · always · experiments|He's always talking about science experiments.
Have you seen any changes in her reading?|Seen · any · reading|Offers · read · brother|She now offers to read stories to her brother.
Does he enjoy working in groups?|Does · enjoy · groups|Yes · though · speaking|Yes, though he's sometimes shy about speaking up.
What does she do when a task gets hard?|Does · task · hard|Tries · few · first|She tries a few different ways on her own first.

Where does your child usually do homework?|Does · child · homework|Kitchen · table · off|At the kitchen table, with the TV off.
How long does the reading log take?|Long · does · log|Usually · less · minutes|Usually less than ten minutes.
Is the math worksheet clear enough?|Math · worksheet · enough|Little · unsure · problem|We're a little unsure about the last problem.
How do you practice spelling together?|Practice · spelling · together|Spell · words · letters|We spell words with magnetic letters.
Does your child need a quiet break after school?|Does · child · school|Yes · likes · first|Yes, she likes to draw for a while first.

Who's picking him up this afternoon?|Who's · picking · afternoon|Grandmother · picking · today|His grandmother is picking him up today.
Does she bring lunch from home?|Does · bring · home|School · lunch · fridays|She has school lunch on Fridays.
Where did he leave his water bottle?|Leave · water · bottle|Remembers · taking · gym|He remembers taking it to the gym.
How does she get to school on rainy days?|Does · school · days|Bus · together|We take the bus together.
Does he know where to wait after class?|Does · know · class|Yes · right · clock|Yes, right under the big clock.

Would you like to help with the class trip?|Help · class · trip|Parents|What would parents need to do?
What could you share on career day?|Share · career · day|Talk · working · café|I could talk about working in a café.
Does your child play an instrument?|Does · child · instrument|He's · started · violin|He's just started learning the violin.
What club is she thinking of joining?|Club · thinking · joining|She's · really · club|She's really interested in the gardening club.
How did the school play go for your family?|School · play · family|Loved · sets · made|We all loved the sets the children made.

Do you check the class newsletter?|Check · class · newsletter|Yes · read · weekends|Yes, we read it together on weekends.
What's a good way to send you updates?|What's · good · updates|Email · works · evening|Email works well. I check it in the evening.
What goal would you set for next term?|Goal · set · term|Love · him · questions|I'd love him to feel more confident asking questions.
Is there anything you want me to know about her?|Anything · know|Opens · people · talk|She opens up when people give her time to talk.
Was today's meeting helpful?|Today's · meeting · helpful|Yes · know · home|Yes, I know better how to help at home now.
""")


scene("garage", """
What brings your car in today?|Brings · car · today|Someone · check · brakes|I'd like someone to check the brakes.
Which car outside is yours?|Car · outside · yours|Little · blue · entrance|The little blue car by the entrance.
What year is your car?|Year · car|2019 · model|It's a 2019 model.
Do you know the current mileage?|Know · current · mileage|Fifty · thousand · miles|Just over fifty thousand miles.
Are you the main driver?|Main · driver|Yes · drive · day|Yes, I drive it to work every day.

What does the noise sound like?|Does · noise · sound|Rattles · bunch · keys|It rattles like a bunch of keys.
Does it happen when you turn left or right?|Does · happen · right|Only · sharp · turns|Only on sharp right turns.
Where do you feel the vibration?|Feel · vibration|Steering · wheel · little|The steering wheel shakes a little.
When did the warning light come on?|Warning · light|Started · car · morning|When I started the car this morning.
How often does the engine have trouble starting?|Often · does · starting|Happened · twice · week|It's happened twice this week.

Which tire seems to be losing air?|Tire · seems · air|Rear · left · low|The rear left tire looks a bit low.
Do you have a spare in the trunk?|Spare · trunk|Yes · under · floor|Yes, it's under the trunk floor.
What happened to this wheel cover?|Happened · wheel · cover|Scraped · curb · parking|I scraped the curb while parking.
Have you noticed any uneven wear?|Noticed · any · wear|Outer · edges · worn|The outer edges of the front tires look more worn.
What kind of roads do you usually drive on?|Kind · roads · drive|Mostly · paved · town|Mostly paved roads around town.

Is the air conditioning working?|Air · conditioning · working|Air · comes · cold|Air comes out, but it isn't cold.
Which window won't go down?|Window · won't · down|By · front · seat|The one by the front passenger seat.
Do both headlights come on?|Both · headlights|Left · flickers · sometimes|The left one flickers sometimes.
What's wrong with the wipers?|What's · wrong · wipers|Leave · streaks · windshield|They leave streaks on the windshield.
Is that a crack in the mirror?|Crack · mirror|No · line · mud|No, it's just a line of dried mud.

Do you have your service records handy?|Service · records · handy|Keep · them · compartment|I keep them in the glove compartment.
When was the last oil change?|Last · oil · change|Six · months · ago|About six months ago.
Would you like to see the inspection report?|See · inspection · report|Yes · explain · symbols|Yes, could you explain these symbols?
What would you like included in the estimate?|Included · estimate|List · parts · separately|Please list parts and labor separately.
Should we call before doing any extra work?|Call · before · work|Yes · check · first|Yes, please check with me first.

Will you wait here or come back later?|Wait · here · later|Walk · nearby|I'd like to take a walk nearby.
Do you know where the customer lounge is?|Know · customer · lounge|No · behind · door|No, is it behind the glass door?
Can I reach you on your cell today?|Reach · cell · today|Yes · calls · afternoon|Yes, I can take calls all afternoon.
Have you taken your personal items out?|Taken · personal · out|Almost · forgot · seat|I almost forgot my laptop bag on the back seat.
Is there another issue you'd like us to note?|Another · issue · note|Note · trunk · too|Please make a note about the trunk lock, too.
""")


scene("bank", """
What can I help you with at the bank today?|Help · bank · today|Learn · different · types|I'd like to learn about the different account types.
Do you already have an account here?|Already · account · here|No · i've · town|No, I've just moved to town.
Would you like to talk at a desk?|Talk · desk|Yes · it'd · down|Yes, it'd be easier to sit down.
Have you taken a number yet?|Taken · number · yet|Yes · can't · display|Yes, but I can't see the number display.
Do you know which branch you need?|Know · branch|Looking · branch · station|I'm looking for the branch nearest the station.

How do you normally use your account?|Normally · use · account|Mostly · everyday · expenses|Mostly for everyday expenses.
Are you interested in a savings account?|Interested · savings · account|Yes · save · trip|Yes, I'd like to save for a trip.
What would you like to compare?|Compare|Compare · monthly · fees|I'd like to compare the monthly fees.
Will anyone else be using this account?|Anyone · else · account|Ask · sharing · member|I'd like to ask about sharing it with a family member.
Which part of the brochure caught your eye?|Part · brochure · eye|Page · student · accounts|The page about student accounts.

Do you need a deposit slip?|Deposit · slip|Yes · blank|Yes, could I have a blank one?
Are these coins sorted by value?|These · coins · value|Yes · each · bag|Yes, each kind is in a separate bag.
What size bills would you prefer?|Size · bills · prefer|Small · bills · possible|Small bills, if possible.
Did you use the machine inside or outside?|Use · machine · outside|Left · front · outside|The one to the left of the front door outside.
What did the ATM screen say?|ATM · screen · say|Said · machine · service|It said the machine was out of service.

Which card are you asking about?|Card · asking|Debit · card · groceries|My debit card, the one I use for groceries.
Is the card lost or damaged?|Card · lost · damaged|Still · corner · cracked|I still have it. One corner is cracked.
When did you last use your card?|Last · use · card|Yesterday · bookstore|Yesterday at the bookstore.
Did you notice the date on the front?|Notice · date · front|Yes · expiration · date|Yes, is that the expiration date?
Does the card fit in your wallet?|Does · card · wallet|Yes · spare · slot|Yes, I have a spare slot for it.

How do you usually check your balance?|Usually · check · balance|Use · banking · phone|I use the banking app on my phone.
What do you find hard to read on this page?|Find · hard · page|Numbers · too · together|The numbers are too close together.
Do you recognize this transaction?|Recognize · transaction|Recognize · store · name|I don't recognize the store name.
Which month's statement do you need?|Month's · statement|See · april|I'd like to see the one for April.
Do you keep your records on paper?|Keep · records · paper|Usually · save · computer|I usually save digital copies on my computer.

Is your question about a local transfer?|Question · local · transfer|Interested · sending · abroad|I'm interested in sending money abroad.
Which currency do you have in mind?|Currency · mind|Curious · exchange · euros|I'm curious about the exchange rate for euros.
Have you filled in the date on the form?|Filled · date · form|Not · yet · first|Not yet. Does the month go first?
Can you point to the word you don't understand?|Point · word · understand|Word · recipient · here|It's the word "recipient" right here.
Is there anything else you'd like explained?|Anything · else · explained|Does · pending · mean|What does "pending" mean?
""")


scene("library", """
What sort of book are you in the mood for?|Sort · book · mood|Love · light · story|I'd love a light adventure story.
Do you remember the name of the author?|Remember · name · author|Only · remember · green|I only remember her last name, Green.
Does the cover look familiar?|Does · cover · familiar|Remember · red · cover|I remember a red boat on the cover.
Would you like a book with lots of pictures?|Book · lots · pictures|Yes · going · child|Yes, I'm going to read it to my child.
Have you read the first book in the series?|Read · first · series|Finished · looking · book|I finished it. Now I'm looking for book two.

Which section are you trying to find?|Section · trying · find|Looking · local · section|I'm looking for the local history section.
Have you searched the catalog yet?|Searched · catalog · yet|Searched · by · title|I have. I searched by title.
Do you see the letters on the spine?|See · letters · spine|Yes · look · order|Yes, should I look in alphabetical order?
What subject is your project about?|Subject · project|Studying · seabirds · nests|I'm studying how seabirds build nests.
Which dictionary would you find most useful?|Dictionary · find · useful|English-chinese · everyday · examples|An English-Chinese one with everyday examples.

Do you have a library card with you?|Library · card|Only · digital · card|I only have my digital library card.
How many books are you checking out?|Many · books · out|These · novels|Just these two novels.
Are you returning this atlas today?|Returning · atlas · today|Know · renew|I'd like to know if I can renew it.
Have you checked the due date?|Checked · due · date|Yes · due · thursday|Yes, it's due next Thursday.
Would you like to put your name on the waiting list?|Put · name · list|Many · people · ahead|How many people are ahead of me?

Do you need a quiet place to study?|Quiet · place · study|Yes · preferably · light|Yes, preferably somewhere with natural light.
Are you working alone or with a group?|Working · alone · group|Three · group|There are three of us in the group.
Is the reading lamp bright enough?|Reading · lamp · enough|Lamp · right|This lamp is just right, thanks.
Could you speak a little more softly?|Speak · little · softly|Sorry · call · outside|Sorry, I'll take my call outside.
Is this seat taken?|Seat · taken|No · let · bag|No, let me move my bag.

Have you listened to an audiobook before?|Listened · audiobook · before|Yes · enjoy · walk|Yes, I enjoy listening while I walk.
Do you need headphones for the computer?|Headphones · computer|No · brought · headphones|No, I brought my own headphones.
What are you trying to print?|Trying · print|First · page · article|Just the first page of this article.
Would you like a larger font on the screen?|Larger · font · screen|Yes · larger · eyes|Yes, larger text is easier on my eyes.
Which file did you want to save?|File · save|Today's · date · title|The one with today's date in the title.

Are you joining us for story time?|Joining · story · time|Bring · daughter · along|I'd like to bring my daughter along.
What does your book club usually read?|Does · book · read|Pick · biography · month|We pick a biography each month.
What did you think of the ending?|Think · ending|Surprised · fit · story|It surprised me, but it fit the story.
Would you recommend this novel to a friend?|Recommend · novel · friend|Yes · especially · mysteries|Yes, especially to someone who likes mysteries.
What got you interested in poetry?|Got · interested · poetry|Grandma · read · child|My grandma read poems to me as a child.
""")


scene("florist", """
Who are the flowers for?|Who · flowers|They're · teacher · helped|They're for a teacher who helped me.
Is there a particular occasion?|Particular · occasion|Celebrate · friend's · home|I'd like to celebrate my friend's new home.
What feeling do you want the flowers to convey?|Feeling · flowers · convey|Say · heartfelt · thank-you|I want to say a heartfelt thank-you.
What does your sister like about flowers?|Does · sister · flowers|Loves · flowers · suns|She loves flowers that look like little suns.
Are these going in an office or a home?|These · going · home|They're · dining · home|They're for our dining table at home.

Do you have a favorite flower?|Favorite · flower|I've · always · daisies|I've always loved daisies.
Which shade of pink do you prefer?|Shade · pink · prefer|Soft · pink · blossoms|A soft pink, like spring blossoms.
Would you like to mix in some white roses?|Mix · white · roses|Yes · white · purple|Yes, the white will bring out the purple.
Do you like flowers with a strong scent?|Flowers · strong · scent|Prefer · light · scent|I prefer a light, fresh scent.
Are these tulips open enough for you?|These · tulips · enough|Few · still · closed|I'd like a few that are still closed.

How big should the bouquet be?|Big · bouquet|Small · enough · hand|Small enough to hold in one hand.
Do you prefer a neat arrangement or a loose one?|Prefer · neat · loose|Loose · natural · flowers|Loose and natural, like freshly picked flowers.
Would you like some greenery around the edges?|Greenery · around · edges|Few · fern · nice|A few fern leaves would be nice.
How long should I leave the stems?|Long · leave · stems|Leave · them · home|Please leave them long. I'll trim them at home.
What shape is the vase you're using?|Shape · vase · using|Tall · narrow · neck|It's tall with a narrow neck.

What color ribbon would you like?|Color · ribbon|Dark · green · leaves|Dark green to match the leaves.
Shall I wrap these in paper?|Wrap · these · paper|Yes · brown · paper|Yes, that brown paper, please.
Would you like to add a little card?|Add · little · card|Yes · write · myself|Yes, I'd like to write a few words myself.
Where would you like the bow?|Bow|Front · little · down|On the front, a little lower down.
Do you want the two bunches wrapped together?|Bunches · wrapped · together|Separately · they're · people|Separately, please. They're for different people.

Are you looking for an indoor plant?|Looking · indoor · plant|Yes · desk|Yes, I'd like one for my desk.
How much light does that room get?|Much · light · room|Only · gets · morning|It only gets sun in the morning.
Do you have space for a hanging basket?|Space · hanging · basket|There's · spare · window|There's a spare hook by the window.
Which pot do you like better?|Pot · better|Clay · blue · stripes|The clay one with blue stripes.
Have you grown herbs before?|Grown · herbs · before|Grew · mint · windowsill|I grew mint on my kitchen windowsill.

How far will you be carrying these flowers?|Far · carrying · flowers|Two-block · walk|It's just a two-block walk.
Will they be out of water for long?|Out · water · long|Probably · hour|Probably about an hour.
What would you like to know about flower care?|Know · flower · care|Often · change · water|How often should I change the water?
Did you take a picture of the bouquet?|Picture · bouquet|Not · yet · garden|Not yet. I'd like to take one in the garden.
What do you do with dried petals?|Dried · petals|Press · them · book|I like to press them between the pages of a book.
""")


scene("diner", """
How many are in your party?|Many · party|Adults · child|Two adults and one child.
Would you like a booth or a table?|Booth · table|Booth · great · possible|A booth would be great if possible.
Are you waiting for the rest of your group?|Waiting · rest · group|Yes · more · way|Yes, one more friend is on the way.
Is this table all right for you?|Table · right|Sit · little · kitchen|Could we sit a little farther from the kitchen?
Would you like a children's menu?|Children's · menu|Yes · son|Yes, one for my son, please.

What can I get you to drink?|Drink|Glass · water · ice|A glass of water without ice, please.
Would you like still or sparkling water?|Still · sparkling · water|Still · water · fine|Still water is fine, thank you.
How do you take your coffee?|Coffee|Splash · milk · sugar|With a splash of milk and no sugar.
Would you like a refill on your tea?|Refill · tea|No · still · cup|No thanks, I'm still working on this cup.
Is the lemonade too sweet for you?|Lemonade · too · sweet|Little · ice|A little. Could I have some ice?

Have you decided what to order?|Decided · order|Few · more · minutes|Could we have a few more minutes?
Would you like to hear today's specials?|Hear · today's · specials|Yes · what's · day|Yes, what's the soup of the day?
What are you in the mood for tonight?|Mood · tonight|Something · light · fish|Something light, preferably fish.
Can I answer any questions about the menu?|Answer · any · menu|Comes · sandwich|What comes with this sandwich?
Do you want to start with an appetizer?|Start · appetizer|We'd · share · salad|We'd like to share a salad.

How would you like your eggs?|Eggs|Scrambled · toast|Scrambled, with toast, please.
Would you like fries or a baked potato?|Fries · baked · potato|Baked · potato · butter|I'll have the baked potato without butter.
What kind of dressing would you like?|Kind · dressing|Vinaigrette · side|Vinaigrette on the side, please.
Do you want onions on your burger?|Onions · burger|No · onions · fine|No onions, but everything else is fine.
How spicy should the noodles be?|Spicy · noodles|Little · spicy|Just a little spicy, please.

How's everything tasting so far?|How's · everything · far|Soup · lovely · herbs|The soup is lovely. I especially like the herbs.
Do you have everything you need?|Everything|Forks|Could we get two forks?
Is there a problem with your order?|Problem · order|Ordered · rice · noodles|I ordered rice, but this came with noodles.
Can I clear these plates?|Clear · these · plates|Leave · blue · plate|Please leave the blue plate for now.
Would you like a box for the leftovers?|Box · leftovers|Yes · pasta · home|Yes, I'd like to take this pasta home.

Did you save room for dessert?|Save · room · dessert|Love · see · menu|I'd love to see the dessert menu.
Which flavor of ice cream would you like?|Flavor · ice · cream|Scoop · vanilla|One scoop of vanilla, please.
Should I bring an extra spoon for the pudding?|Bring · extra · pudding|Yes · sharing|Yes, we're sharing it.
Will that be one check or separate checks?|Check · separate · checks|We'd · separate · checks|We'd like separate checks, please.
How was the service this evening?|Service · evening|Everyone · patient · kids|Everyone was very patient with the kids.
""")


scene("post", """
What are you sending today?|Sending · today|Book · handwritten · card|A book and a handwritten card.
Is this going somewhere nearby?|Going · somewhere · nearby|Going · another · province|It's going to another province.
Do you need an envelope or a box?|Envelope · box|Envelope · preferably · sturdy|An envelope, preferably a sturdy one.
How many letters are you mailing?|Many · letters · mailing|Three · letters · friends|Three letters, all to old friends.
Have you used this post office before?|Used · post · before|No · used · school|No, I used to go to the one by the school.

Where's the return address?|Where's · return · address|Wrote · top · corner|I wrote it in the top left corner.
Is that a seven or a one in the postal code?|Seven · postal · code|Seven · write · clearly|It's a seven. I'll write it more clearly.
Could you check the street name again?|Check · street · again|Maple · road · lane|It should be Maple Road, not Maple Lane.
Does the address include an apartment number?|Does · address · number|Yes · end · line|Yes, it's at the end of the second line.
Is the name on the label spelled correctly?|Name · label · correctly|There's · letter · fix|There's a letter missing. Let me fix that.

Is there anything fragile inside?|Anything · fragile · inside|Ceramic · mugs · inside|There are two ceramic mugs inside.
How did you protect the glass frame?|Protect · glass · frame|Wrapped · bubble · wrap|I wrapped it in bubble wrap.
Do you need more packing tape?|More · packing · tape|Yes · seal · again|Yes, I'd like to seal the bottom again.
Is this box the right size?|Box · right · size|Bit · too · inside|It's a bit too big. Things slide around inside.
Would you mind setting it on the scale?|Mind · setting · scale|Sure · let · first|Sure, let me fold the handle down first.

How soon does it need to arrive?|Soon · does · arrive|Hope · gets · friday|I hope it gets there before next Friday.
Is speed or cost more important to you?|Speed · cost · important|There's · no · more|There's no rush. Cost matters more to me.
Would you like to track your parcel?|Track · parcel|Yes · check|Yes, how can I check where it is?
Should someone sign for it on delivery?|Someone · sign · delivery|Prefer · recipient · sign|I'd prefer the recipient to sign for it.
Do you want to compare shipping options?|Compare · shipping · options|Yes · does · express|Yes, how does standard mail differ from express?

What kind of stamps are you looking for?|Kind · stamps · looking|Looking · stamps · them|I'm looking for stamps with local birds on them.
Do you collect postcards as well?|Collect · postcards · well|Yes · keep · visit|Yes, I keep one from every city I visit.
Which picture would you like on the front?|Picture · front|Showing · sunset · bay|The one showing the sunset over the bay.
Is there enough space for your message?|Enough · space · message|Yes · write · greeting|Yes, I just want to write a short greeting.
Have you decided who gets this card?|Decided · who · card|Send · grandma · country|I'd like to send it to my grandma in the country.

Are you picking up a delivery?|Picking · delivery|Yes · got · notice|Yes, I got a pickup notice.
When did you find the notice?|Find · notice|Got · home · night|When I got home last night.
Do you have the reference number?|Reference · number|Yes · pull · email|Yes, I can pull it up in my email.
Is the parcel addressed to you?|Parcel · addressed|Addressed · husband|It's addressed to my husband.
Can you describe the missing package?|Describe · missing · package|Long · cardboard · ends|It's a long cardboard tube with red ends.
""")


scene("museum", """
What would you like to see today?|See · today|Interested · old · tools|I'm interested in old navigation tools.
Did you come for a particular exhibition?|Particular · exhibition|Yes · saw · show|Yes, I saw a poster for the photography show.
Are you visiting with a school group?|Visiting · school · group|No · visiting · family|No, I'm visiting with my family.
Do you have a lot of time to explore?|Lot · time · explore|Only · hour · highlights|I only have an hour, so I'd like to see the highlights.
Would you like a floor plan?|Floor · plan|Yes · plan · route|Yes, I'd like to plan my route.

Which gallery are you heading to?|Gallery · heading|Paintings · by · artists|The one with paintings by local artists.
Are you looking for the main staircase?|Looking · main · staircase|Actually · looking · route|I'm actually looking for a step-free route.
Would you prefer a guided tour?|Prefer · guided · tour|Rather · explore · pace|I'd rather explore at my own pace.
Do you need help with the audio guide?|Help · audio · guide|Show · pause|Could you show me how to pause it?
Do you know where the tour starts?|Know · tour · starts|By · big · hall|Is it by the big map in the main hall?

What caught your eye in this painting?|Caught · eye · painting|Warm · yellow · bridge|That warm yellow light under the bridge.
How does this landscape make you feel?|Does · landscape · feel|Feels · peaceful · walk|It feels peaceful, like an early morning walk.
Can you guess what the artist used?|Guess · artist · used|Looks · charcoal · chalk|It looks like charcoal and white chalk.
Which detail did you notice on a second look?|Detail · notice · look|There's · tiny · tree|There's a tiny cat hiding under the tree.
What title would you give this picture?|Title · give · picture|Call · after · rain|I'd call it "After the Rain."

Can you tell what this object was used for?|Tell · object · used|Guess · used · grain|My guess is that it was used to weigh grain.
What stands out about this old map?|Stands · out · map|Coastline · looks · today's|The coastline looks very different from today's.
Would you like to read the label together?|Read · label · together|Yes · love · made|Yes, I'd love to know when it was made.
What can you see through the magnifying glass?|See · through · glass|Tiny · letters · coin|Tiny letters around the edge of the coin.
Which of these tools have you seen before?|These · tools · before|Grandpa · hammer|My grandpa has a hammer just like that.

Would the kids like to try a puzzle?|Kids · try · puzzle|Yes · work · together|Yes, can they work on it together?
Did you find the hidden leaf in the exhibit?|Find · hidden · exhibit|Yes · sail · boat|Yes, it's on the sail of the model boat.
What's your favorite part of the hands-on area?|What's · favorite · area|Liked · building · most|I liked building a bridge with blocks the most.
Would you like a pencil for your sketch?|Pencil · sketch|Yes · only · sketchbook|Yes, thanks. I only brought my sketchbook.
Can you keep a little distance from the glass?|Keep · little · glass|Course · step · back|Of course. I'll take a step back.

Did you learn anything new today?|Learn · anything · today|Learned · people · charts|I learned how people used to read star charts.
Which exhibit would you visit again?|Exhibit · visit · again|Spend · more · pottery|I'd spend more time with the pottery.
Do you have a question for the curator?|Question · curator|Choose · display|How do you choose what to display?
Are you looking for a souvenir?|Looking · souvenir|Bookmark · picture · museum|I'd like a bookmark with a picture of the museum.
What would make your next visit better?|Next · visit · better|Few · more · visitors|A few more benches would help older visitors.
""")


scene("station", """
Where are you headed today?|Headed · today|Bus · museum|I'd like to take a bus to the museum.
Are you looking for a direct bus?|Looking · direct · bus|Yes · avoid · transfers|Yes, I'd like to avoid transfers if I can.
Do you know your route number?|Know · route · number|Think · route · check|I think it's route five, but I'd like to check.
Is this your first time taking the bus here?|First · time · here|Yes · still · routes|Yes, I'm still learning the routes.
Which side of town are you going to?|Side · town · going|East · side · school|The east side, near the school.

Are you reading the weekday schedule?|Reading · weekday · schedule|Trying · find · departures|I'm trying to find the Sunday departures.
When do you need to be there?|When do you need to be there|Before · nine|I'd like to get there before nine.
Would you rather leave early or wait here?|Rather · leave · here|Rather · leave · rush|I'd rather leave early so I don't have to rush.
Did you see the update on the display?|See · update · display|Missed · read|I missed it. Could you read it to me?
What does the little star on the timetable mean?|Does · little · mean|Think · there's · bottom|I think there's a note about it at the bottom.

Do you use a bus pass or single tickets?|Use · bus · tickets|Normally · use · pass|I normally use a bus pass.
Are you planning a round trip?|Planning · round · trip|Yes · coming · evening|Yes, I'm coming back in the evening.
Do you know how to use the ticket machine?|Know · use · machine|Not · yet · language|Not yet. Where can I change the language?
Is the screen showing your destination?|Screen · showing · destination|No · picked · stop|No, I picked the wrong stop.
What do you need to know about fares?|Know · fares|Ask · student · work|I'd like to ask how student fares work.

Are you waiting in line for this bus?|Waiting · line · bus|Yes · end · behind|Yes, the end of the line is right behind me.
Do you need help with your stroller?|Help · stroller|Hold · handle · moment|Thanks, could you hold the handle for a moment?
Is that backpack yours?|Backpack · yours|Mine · black · blue|Mine is black. This one is blue.
Would you like to sit by the window?|Sit · by · window|Aisle · getting · stop|I'll take the aisle. I'm getting off at the next stop.
Can you move down the aisle a little?|Move · down · little|Sure · room|Sure, I'll make some room.

What landmark should I look out for?|Landmark · look · out|Look · out · tower|Look out for a tall red clock tower.
Do you need to change buses downtown?|Change · buses · downtown|Switch · bus · three|I need to switch to bus number three there.
Did you catch the name of that stop?|Catch · name · stop|No · bit · bus|No, it was a bit noisy on the bus.
Are you getting off here too?|Getting · off · too|I've · got · stops|I've got two more stops to go.
Can you see the stop button from there?|See · stop · button|Yes · right · handrail|Yes, it's right beside the handrail.

How long have you been waiting?|Long · been · waiting|I've · only · minutes|I've only been here a few minutes.
Did you miss your connection?|Miss · connection|Yes · pulled · got|Yes, it pulled away just as I got there.
What did you leave on the bus?|Leave · bus|Yellow · umbrella · handle|A yellow umbrella with a wooden handle.
Where did you sit on that trip?|Sit · trip|Sat · by · row|I sat by the window in the back row.
What's your favorite part of the bus ride?|What's · favorite · ride|Crossing · bridge · bay|Crossing the bridge and seeing the bay.
""")


scene("family", """
Good morning, sleepyhead! How did you sleep?|Good · morning · sleep|Pretty · well · fly|Pretty well! I dreamed I could fly.
Do you want to open the curtains?|Open · curtains|Yes · see · snowed|Yes, I want to see if it snowed.
Which shirt would you like to wear today?|Shirt · wear · today|Bear · front|The one with a bear on the front.
Can you find your other sock?|Find · other · sock|Found · under · pillow|Found it! It was under my pillow.
Would you like a hand with that zipper?|Hand · zipper|Try · myself · first|I'd like to try it myself first.

What shall we put on your toast?|Put · toast|Little · strawberry · jam|A little strawberry jam, please.
How many banana slices would you like?|Many · banana · slices|Three · smiley · face|Three, so I can make a smiley face.
Could you pass me the napkins?|Pass · napkins|Here · took · too|Here you go. I took one for me, too.
Is your porridge cool enough to eat?|Porridge · cool · eat|Still · bit · longer|It's still a bit hot. I'll wait a little longer.
What should we pack for your snack?|Pack · snack|Apple · crackers|I'd like an apple and some crackers.

What's missing from your schoolbag?|What's · missing · schoolbag|Library · card · desk|My library card is still on the desk.
Where did you leave your shoes?|Leave · shoes|By · door · yours|By the door, right next to yours.
Do you think we'll need our raincoats?|Think · we'll · raincoats|Think · those · dark|I think so. Those clouds look dark.
What do we do before we cross the street?|Before · cross · street|Stop · look · light|We stop, look both ways, and wait for the green light.
Can you remember our goodbye song?|Remember · goodbye · song|Remember · tune · words|I remember the tune, but I forgot the words.

What made you smile at school today?|Made · smile · today|Teacher · walked · penguin|Our teacher walked like a penguin!
Who did you sit with at lunch?|Who · sit · lunch|Sat · next · kid|I sat next to the new kid.
Did you learn a new word today?|Learn · new · today|Yes · spell · butterfly|Yes! I can spell "butterfly" now.
What was the hardest part of your day?|Hardest · part · day|Waiting · turn · hard|Waiting for my turn to speak was hard.
How did you help a friend today?|Help · friend · today|Let · borrow · pencils|I let her borrow my colored pencils.

What are you building with those blocks?|Building · those · blocks|Bridge · room · under|A bridge with room for a boat to go under it.
Can I join your game?|Join · game|Sure · train · driver|Sure! You can be the train driver.
What shall we name this teddy bear?|Name · teddy · bear|Call · maple · sweet|Let's call it Maple because it's so sweet.
Which color should we mix with yellow?|Color · mix · yellow|Try · blue · green|Let's try blue. We can make green.
Can you show me how your puzzle works?|Show · puzzle · works|First · find · corners|First, we find the four corners.

What do you hear when we stand still?|Hear · stand · still|Hear · wind · leaves|I hear the wind in the leaves.
How many ducks can you count on the pond?|Many · ducks · pond|Count · five · hiding|I count five, and there's one more hiding.
Which path shall we take through the park?|Path · through · park|Flowers|Let's take the one with all the flowers.
Do you want to climb or go on the swings?|Climb · swings|Swings · give · push|The swings! Can you give me a gentle push?
What shape does that cloud remind you of?|Shape · does · remind|Looks · bunny · ears|It looks like a bunny with long ears.

You got quiet. What's on your mind?|Got · quiet · mind|Little · worried · show|I'm a little worried about tomorrow's show.
Would you like a hug or some space?|Hug · space|Hug · first · time|A hug first, then a little quiet time.
How did you feel when your tower fell?|Feel · tower · fell|Felt · disappointed · build|I felt disappointed. It took so long to build.
What helped you feel better?|Helped · feel · better|Sat · beside · listened|You sat beside me and listened.
Is there something you'd like to try again?|Something · you'd · again|Practice · tying · again|I'd like to practice tying my shoes again.

Could you help me set the table?|Help · set · table|Put · out · cups|I'll put out the spoons and cups.
Where do the clean towels belong?|Clean · towels · belong|Bathroom · shelf|They go on the bathroom shelf.
Can you sort the socks into pairs?|Sort · socks · pairs|Yes · start · ones|Yes, I'll start with the striped ones.
How shall we tidy up your toys?|Tidy · toys|Cars · box · shelf|Cars in the box and books on the shelf.
What would you like to help cook tonight?|Help · cook · tonight|Wash · lettuce · salad|I can wash the lettuce for the salad.

What's the first step when we wash our hands?|What's · first · hands|Wet · hands · soap|We wet our hands, then use soap.
Which bath toy gets to go in first?|Bath · toy · first|Yellow · duck · captain|The yellow duck. It's the captain!
Is the bathwater warm enough?|Bathwater · warm · enough|Right · warm · hug|It's just right, like a warm hug.
What comes after brushing your teeth?|Comes · after · teeth|Wash · face · pajamas|I wash my face and put on my pajamas.
How should we brush your hair tonight?|Brush · hair · tonight|Start · ends · slowly|Start at the ends and go slowly, please.

Which bedtime story did you pick?|Bedtime · story · pick|Little · fox · moon|The one about a little fox looking for the moon.
Do you want to read the first page?|Read · first · page|Yes · help · words|Yes, help me with the tricky words.
What do you think happens next?|Think · happens · next|Bet · fox · water|I bet the fox will see the moon in the water.
What are you thankful for tonight?|Thankful · tonight|Flying · kite · today|Thank you for flying a kite with me today.
Would you like the door open or closed?|Door · open · closed|Leave · open · night|Leave it open a crack, please. Good night!
""")


def choices(rows):
    """Balance distractor usage and match answer lengths within each topic."""
    from itertools import permutations

    answers = [row[3] for row in rows]
    result = [row.copy() for row in rows]
    topics = len(rows) // 5

    def cost(source, target):
        left, right = answers[source], answers[target]
        words = lambda s: set(re.findall(r"[a-z]{4,}", s.lower()))
        overlap = words(left) & words(right)
        return abs(len(left) - len(right)) + 18 * len(overlap)

    for topic in range(topics):
        own = range(topic * 5, topic * 5 + 5)
        for offset in (2, topics - 2):
            start = ((topic + offset) % topics) * 5
            candidates = range(start, start + 5)
            order = min(permutations(candidates),
                        key=lambda seq: sum(cost(i, j) for i, j in zip(own, seq)))
            for i, j in zip(own, order):
                result[i].append(answers[j])
    return result


def build():
    if tuple(SCRIPTS) != VENUES:
        raise ValueError("Missing venue")
    data = []
    mistakes = []
    seen = [set() for _ in range(4)]
    for name, rows in SCRIPTS.items():
        if len(rows) != (50 if name == "family" else 30):
            raise ValueError(f"Wrong row count in {name}")
        for n, row in enumerate(rows, 1):
            if len(row) != 4:
                raise ValueError(f"Wrong row format in {name} {n}: {row}")
            for k, s in enumerate(row):
                if s != s.strip() or not s:
                    mistakes.append(f"{name} {n} untrimmed or missing {k}")
                if len(s) > (64, 36, 40, 64)[k]:
                    mistakes.append(f"{name} {n} length {len(s)}: {s}")
                if s in seen[k]:
                    mistakes.append(f"{name} {n} duplicate: {s}")
                seen[k].add(s)
        block = choices(rows)
        if any(len(row) != 6 or len(set(row[3:])) != 3 for row in block):
            raise ValueError(f"Ambiguous options in {name}")
        data.append(block)
    if mistakes:
        raise ValueError("\n" + "\n".join(mistakes))
    return data


if __name__ == "__main__":
    scenes = build()
    out = Path(__file__).resolve().parents[1] / "data" / "dialogues.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps(scenes, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote {sum(map(len, scenes))} conversations in {len(scenes)} venues.")
