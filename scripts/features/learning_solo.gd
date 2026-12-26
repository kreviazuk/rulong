extends RefCounted

# Each key is the original dialogue slot. Keep the order of all six fields,
# including wrong answers taken from other slots in the same venue.
const TALKS={
 1:{
  23:["Do you mind if I practice the piano now?","Mind · practice · piano","Wait · until · call","Could you wait until I finish my call?"],
 },
 3:{
  1:["Are you traveling alone?","Traveling · alone","Yes · time","Yes, it's just me this time."],
  2:["May I have the name on the reservation?","Name · reservation","Under · alex · A-L-E-X","It's under Alex. That's A-L-E-X."],
  6:["Would you prefer one bed or two?","Prefer · bed","Single · bed · fine","One single bed is fine, thanks."],
  17:["Will you be joining us for breakfast?","Joining · breakfast","Yes · time · start","Yes. What time does breakfast start?"],
 },
 4:{
  6:["What size loaf works for you?","Size · loaf · works","Small · loaf · enough","A small loaf is enough for me."],
  17:["How many people will be sharing it?","Many · people · sharing","Eight · old · friends","About eight of us, all old friends."],
 },
 # Evening classes and helping out at school are open to adults.
 6:{
  0:["Are you here for the evening class?","Here · evening · class","Yes · sign","Yes, where do I sign up?"],
  1:["Which class would you like to join?","Class · join","Interested · conversation · class","I'm interested in the conversation class."],
  4:["What would you like to work on first?","Work · first","Practice · answering · phone","I'd like to practice answering the phone."],
  5:["How do you feel about the class so far?","Feel · class · far","Look · forward · week","I look forward to it every week."],
  6:["What topics interest you?","Topics · interest","Love · learn · history","I'd love to learn more about local history."],
  7:["Has your reading improved?","Reading · improved","Read · short · own","I can read a short story on my own now."],
  8:["Do you enjoy working in groups?","Enjoy · working · groups","Yes · sometimes · speaking","Yes, but I'm sometimes shy about speaking up."],
  9:["What do you do when a task gets hard?","Task · gets · hard","Try · few · first","I try a few different ways on my own first."],
  10:["Where do you usually study?","Usually · study","Kitchen · table · off","At the kitchen table, with the TV off."],
  13:["How do you practice spelling?","Practice · spelling","Write · new · cards","I write new words on little cards."],
  14:["Do you need a break after work?","Break · after · work","Yes · short · class","Yes, I take a short walk before class."],
  15:["How are you getting home tonight?","Getting · home · tonight","Last · bus · home","I'll take the last bus home."],
  16:["Do you eat before class?","Eat · before · class","Usually · bring · sandwich","I usually bring a sandwich with me."],
  17:["Where did you leave your water bottle?","Leave · water · bottle","Remember · taking · gym","I remember taking it to the gym."],
  18:["How do you get here on rainy days?","Here · rainy · days","Bus · instead · walking","I take the bus instead of walking."],
  19:["Do you know where to meet after class?","Know · meet · class","Yes · right · clock","Yes, right under the big clock."],
  20:["Would you like to help with the class trip?","Help · class · trip","Volunteers","What would volunteers need to do?"],
  22:["Do you play an instrument?","Play · instrument","I've · started · violin","I've just started learning the violin."],
  23:["Which club are you thinking of joining?","Club · thinking · joining","Really · interested · club","I'm really interested in the gardening club."],
  24:["Did you enjoy the school play?","Enjoy · school · play","Loved · sets · made","I loved the sets the students made."],
  25:["Do you check the class newsletter?","Check · class · newsletter","Yes · read · morning","Yes, I read it every Saturday morning."],
  27:["What goal would you set for next term?","Goal · set · term","Feel · more · questions","I'd like to feel more confident asking questions."],
  28:["Is there anything else I should know?","Anything · else · know","Work · late · thursdays","I work late on Thursdays."],
  29:["Was today's session helpful?","Today's · session · helpful","Yes · know · home","Yes, now I know how to practice at home."],
 },
 9:{
  3:["Would you like a book with lots of pictures?","Book · lots · pictures","Yes · pictures · story","Yes, pictures help me follow the story."],
  25:["Are you joining us for story time?","Joining · story · time","Volunteer · read · aloud","I'd like to volunteer to read aloud."],
 },
 11:{
  0:["How many are in your party?","Many · party","Just one thank you","Just one, thank you."],
  2:["Are you waiting for the rest of your group?","Waiting · rest · group","No · dining · tonight","No, I'm dining alone tonight."],
  3:["Is this table all right for you?","Table · right","Sit · little · kitchen","Could I sit a little farther from the kitchen?"],
  4:["Would you like a menu?","Menu","Yes · dinner · menu","Yes, the dinner menu, please."],
  10:["Have you decided what to order?","Decided · order","Few · more · minutes","Could I have a few more minutes?"],
  14:["Do you want to start with an appetizer?","Start · appetizer","Small · salad · start","I'd like a small salad to start."],
  21:["Do you have everything you need?","Everything","Clean · fork","Could I get a clean fork?"],
  27:["Should I bring an extra spoon for the pudding?","Bring · extra · pudding","No · spoon · enough","No thanks, one spoon is enough."],
  28:["Would you like the check now?","Check","Yes · pay · card","Yes, can I pay by card?"],
  29:["How was the service this evening?","Service · evening","Server · patient · questions","The server was very patient with my questions."],
 },
 12:{
  28:["Is the parcel addressed to you?","Parcel · addressed","Addressed · neighbor","It's addressed to my neighbor."],
 },
 13:{
  2:["Are you visiting with a school group?","Visiting · school · group","No · exploring · today","No, I'm exploring on my own today."],
  20:["Would you like to try a puzzle?","Try · puzzle","Yes · time · limit","Yes, is there a time limit?"],
 },
 14:{
  16:["Do you need help with your suitcase?","Help · suitcase","Hold · handle · moment","Thanks, could you hold the handle for a moment?"],
 },
}

# The numbered lessons include reminders for a companion. Drop the direct
# address to Dad without changing the published number or shared catalog.
static func practice(line):
 if "Dad" in line[2]:
  var copy=line.duplicate()
  var cue=line[2].trim_prefix("Dad, ").replace(", Dad?","?")
  copy[2]=cue.left(1).to_upper()+cue.substr(1)
  copy[3]=line[3].trim_prefix("Dad, ")
  return copy
 if "the child's health record" in line[0]:
  var copy=line.duplicate()
  copy[0]=line[0].replace("the child's health record","my health record")
  copy[1]="My health record"
  return copy
 return line
