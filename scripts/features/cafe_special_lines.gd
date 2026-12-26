extends RefCounted

const Lab=preload("res://scripts/features/cafe_lab.gd")
# The same guest, pastry and extra request still count for Mia's first skill.
const ORDERS={
 "Sam":["An %s and a blueberry muffin to go, please.","%s and muffin to go.","Pack %s and muffin."],
 "Lena":["An %s and strawberry cake. Two forks, please.","%s and cake. Two forks.","%s plus cake, two forks."],
 "Dev":["An %s and a croissant, please. For here.","%s and croissant for here.","Serve %s and croissant here."]
}
const TASTING=[
 [["That hint of maple tastes like autumn!","Maple tastes like fall!"],["Thanks for checking. One pump is just right!","One pump is perfect!"]],
 [["That bright orange kick wakes me right up!","Refreshing orange!"],["Thanks! I like this cold brew with less ice.","Less ice works well."]],
 [["This peach tea tastes just like summer!","Peach tastes like summer!"],["Thanks! The extra ice makes it so refreshing.","Extra ice feels great."]],
 [["I love how fresh the mint tastes in this mocha!","Lovely mint in this mocha!"],["Thanks! Now I can really taste the mint.","Now the mint comes through."]]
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
 if order.guest=="Dev":order.say[2]=["Would you like two drinks instead?","Two drinks instead?"]
 if order.guest=="Lena":order.say[2]=["One fork and two drinks, right?","One fork and two drinks?"]
 return order

static func note(guest,index):return ORDERS[guest][2]%Lab.TITLES[index]
