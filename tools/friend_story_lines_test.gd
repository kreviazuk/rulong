extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_story_lines_test.gd -- --smoke
# Pure story data only. No player, save, screen or TTS.
const Stories=preload("res://scripts/features/friend_story_lines.gd")
const Friends=preload("res://scripts/features/friend_lines.gd")
const LIMITS={"ask":[90,32],"say":[59,32],"reply":[90,32],"after":[90,32],"token":[22,22]}
# The illustration for a keepsake is selected by friend ID and choice index.
const TOKENS={
 1:["Daisy gift tag","Leaf stamp"],2:["Mint pot","Leaf-print bag"],3:["Pear duck","Apple rabbit"],
 4:["Lighthouse postcard","Blue envelope"],5:["Turtle bun","Snail bun"],6:["Moon puzzle piece","Star sticker"],
 7:["Striped sock puppet","Red bow"],8:["Brass bike bell","Silver wind chime"],9:["Fish coin","Fish tail rubbing"],
 10:["Brass key","Footprint bookmark"],11:["Sunflower in a jar","Yellow wreath"],12:["Wooden soup spoon","Question card"],
 13:["Signpost envelope","Folded map"],14:["Seagull art card","Paper telescope"],15:["Handwritten ticket","Date stamp"],
 17:["Shell bottle","Shell frame"],18:["Finish flag","Two-tone wristband"],19:["Rhythm spoon","Shaker"],
 20:["Small landscape","Exhibit poster"]
}
var checks=0
var failures=0
var titles=[]
var english={}
var hints={}

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL friend story lines ",label)
 return ok

func han(text):
 for c in text:
  var code=c.unicode_at(0)
  if code>=0x4e00 and code<=0x9fff:return true
 return false

func line(pair,key,label):
 label+=" "+key
 if not check(pair is Array and pair.size()==2,label+" line and hint"):return false
 for i in 2:
  var t=pair[i]
  if not check(t is String and t.strip_edges()!="" and t==t.strip_edges(),label+" text"):return false
  check(t.length()<=LIMITS[key][i],label+" length "+str(i))
  check(not t.contains("%") and not t.contains("\n") and not t.contains("  "),label+" display-ready")
 var en=pair[0]
 var hint=pair[1]
 var normalized=""
 var valid=true
 for c in en.to_lower():
  if c>="a" and c<="z":normalized+=c
  elif c not in " ,.!?'-":valid=false
 check(valid and not normalized.is_empty() and en[0]==en[0].to_upper(),label+" English")
 check(not han(hint),label+" English hint")
 check((en.right(1) in [".","!","?"])==(key!="token"),label+" sentence or object")
 if key=="token":check(hint==en,label+" matching keepsake name")
 else:
  var words=hint.to_lower().split(" · ")
  check(words.size()>=2 and words.size()<=3,label+" short keyword list")
  for word in words:check(not word.is_empty() and en.to_lower().contains(word),label+" hint matches spoken word")
 check(not english.has(normalized) and not hints.has(hint),label+" distinct wording")
 english[normalized]=label
 hints[hint]=label
 return true

func story(who):
 var label="friend "+str(who)
 var s=Stories.get_story(who)
 if not check(s is Dictionary and not s.is_empty(),label+" present"):return
 check(s==Stories.get_story(float(who)),label+" numeric ID after JSON load")
 if check(s.get("title") is String,label+" title"):
  check(not han(s.title) and s.title.length() in range(4,31) and s.title not in titles,label+" distinct short title")
  titles.append(s.title)
 check(s.get("place") is int and s.place in range(1,15),label+" meeting room")
 var rooms={3:2,15:14,20:13}
 if rooms.has(who):check(s.get("place")==rooms[who],label+" story-specific location")
 line(s.get("ask"),"ask",label)
 if not check(s.get("paths") is Array and s.paths.size()==2,label+" two choices"):return
 for choice in 2:
  var note=label+" option "+str(choice)
  var path=s.paths[choice]
  if not check(path is Dictionary,note+" path"):continue
  for key in ["say","reply","after","token"]:
   if not line(path.get(key),key,note):continue
   if key=="token":check(path.token[1]==TOKENS[who][choice],note+" keepsake artwork")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 check(Stories.STORIES.size()==19 and Friends.FRIENDS.size()==19 and TOKENS.size()==19,"roster")
 for who in TOKENS:
  check(Friends.FRIENDS.has(who),"eligible friend "+str(who))
  story(who)
 for bad in [-1,0,16,16.0,21,1.5,NAN,INF,null,true,false,"1",[],{}]:
  check(Stories.get_story(bad)=={},"reject invalid ID "+str(bad))
 check(titles.size()==19 and english.size()==171 and hints.size()==171,"nineteen stories and 38 distinct branches")
 print("Friend story lines: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
