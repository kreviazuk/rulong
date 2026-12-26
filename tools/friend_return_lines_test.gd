extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_return_lines_test.gd -- --smoke
const Follow=preload("res://scripts/features/friend_return_lines.gd")
const Cases=preload("res://scripts/features/friend_cases.gd")
const Lines=preload("res://scripts/features/friend_lines.gd")
const NEXT={
 1:2,2:0,3:0,4:1,5:1,6:2,7:2,8:1,9:1,10:0,
 11:2,12:1,13:0,14:0,15:2,17:0,18:1,19:2,20:2
}
const PALETTES=[
 ["white","blue"],["yellow","gold"],["pink","red"]
]
var checks=0
var failures=0
var longest=[0,0,0,0]

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL friend return lines ",label)
 return ok

func valid(pair,part,label):
 if not check(pair is Array and pair.size()==2,label+" speech and hint"):return false
 for i in 2:
  var text=pair[i]
  if not check(text is String and not text.strip_edges().is_empty(),label+" nonempty"):return false
  var slot=part*2+i
  longest[slot]=maxi(longest[slot],text.length())
  check(text.length()<=[85,85,78,78][slot],label+" fits speech card")
  check(not text.contains("%") and not text.contains("\n") and text==text.strip_edges(),label+" final wording")
 var en=pair[0].to_lower()
 var banned_en=["today","tomorrow","tonight","morning","afternoon","evening","coffee","latte","wine","beer","date night","romantic"]
 for word in banned_en:
  check(not en.contains(word),label+" schedule-independent speech "+word)
  check(not pair[1].to_lower().contains(word),label+" schedule-independent hint "+word)
 for word in pair[1].to_lower().split(" · "):
  check(not word.is_empty() and en.contains(word),label+" hint matches spoken line")
 if part==0:check(en.ends_with("?"),label+" invitation question")
 return true

func lily(index,ask,reply):
 var label="Lily palette "+str(index)
 var palette=PALETTES[index]
 var goal=Cases.get_case(1,index).goal
 var ribbon=Cases.OPTIONS[1][1][goal[1]]
 check(ribbon[0].to_lower().begins_with(palette[1]) and ribbon[1].to_lower().begins_with(palette[1]) and ask[1].to_lower().contains(palette[1]),label+" previous ribbon")
 check(ask[0].contains("my painting") and ask[0].contains("museum") and ask[1].contains("museum"),label+" artist's invitation")
 for pair in [ask,reply]:
  for i in 2:
   check(pair[0].contains(palette[i]) and pair[1].contains(palette[i]),label+" both colors in speech and hint")

func outings(index):
 var invites=[[],[]]
 var thanks=[[],[]]
 var general={}
 for who in NEXT:
  var favorite=Lines.favorite(who)
  check(favorite in [0,1,2],"known friend "+str(who))
  for previous in 3:
   var label="%d after %d case %d"%[who,previous,index]
   var personal=previous==favorite
   var dest=Follow.next_kind(who,previous)
   check(dest!=previous and dest==(NEXT[who] if personal else favorite),label+" change activity")
   var ask=Follow.invite(who,previous,index)
   var reply=Follow.reply(who,previous,index)
   if not valid(ask,0,label) or not valid(reply,1,label):continue
   check(Follow.next_kind(float(who),float(previous))==dest,label+" numeric IDs after JSON load")
   check(Follow.invite(float(who),float(previous),float(index))==ask,label+" stable invitation")
   check(Follow.reply(float(who),float(previous),float(index))==reply,label+" stable response")
   var goal=Cases.get_case(previous,index).goal
   var item=Cases.OPTIONS[previous][0][goal[0]]
   check(ask[0].to_lower().contains(item[0].to_lower()) and ask[1].to_lower().contains(item[1].to_lower()),label+" previous object")
   if personal:
    for i in 2:
     check(ask[i] not in invites[i] and reply[i] not in thanks[i],label+" individual voice")
     invites[i].append(ask[i])
     thanks[i].append(reply[i])
    if who==20:lily(index,ask,reply)
   else:
    var key=previous*3+dest
    if general.has(key):check(general[key]==[ask,reply],label+" same shared route")
    else:general[key]=[ask,reply]
 for i in 2:check(invites[i].size()==19 and thanks[i].size()==19,"nineteen personal conversations")
 check(general.size()==6,"every other route covered")

func invalid():
 var bad=[-1,0.5,INF,NAN,null,false,true,"1"]
 for who in bad+[0,16,21]:
  check(Follow.next_kind(who,0)==-1 and Follow.invite(who,0,0)==[] and Follow.reply(who,0,0)==[],"invalid person")
 for value in bad+[3]:
  check(Follow.next_kind(1,value)==-1 and Follow.invite(1,value,0)==[] and Follow.reply(1,value,0)==[],"invalid prior activity")
  check(Follow.invite(20,1,value)==[] and Follow.reply(20,1,value)==[],"invalid prior scenario")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 check(Lines.FRIENDS.size()==NEXT.size() and NEXT.size()==19,"complete roster")
 for index in 3:outings(index)
 invalid()
 print("Longest invitation and reply (speech/hint): ",longest)
 print("Friend return lines: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
