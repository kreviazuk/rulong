extends SceneTree

# --headless --audio-driver Dummy -s tools/first_date_lines_test.gd -- --smoke
# Only the dialogue data and the game's font are needed. No player or save.
const Dates=preload("res://scripts/features/first_date_lines.gd")
const FONT=preload("res://assets/maple.ttf")
const LIMITS={"yes":[84,30],"ask":[84,30],"say":[56,32],"reply":[84,30]}
var checks=0
var failures=0
var seen_en={}
var seen_hints={}
var titles=[]

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL first date lines ",label)
 return ok

func has_han(text):
 for c in text:
  var code=c.unicode_at(0)
  if code>=0x4e00 and code<=0x9fff:return true
 return false

func has_glyphs(text):
 for c in text:
  if not FONT.has_char(c.unicode_at(0)):return false
 return true

func width(text,size):
 return FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

# Match the dialogue card's two balanced English lines and single hint line.
func fits_english(text,available):
 if width(text,18)<=available:return true
 var middle=text.length()/2
 var cut=0
 for i in text.length():
  if text[i]==" " and absi(i-middle)<absi(cut-middle):cut=i
 return cut>0 and width(text.left(cut),18)<=available and width(text.substr(cut+1),18)<=available

func line(pair,key,label):
 label+=" "+key
 if not check(pair is Array and pair.size()==2,label+" line and hint"):return
 for i in 2:
  var t=pair[i]
  if not check(t is String and t.strip_edges()!="" and t==t.strip_edges(),label+" text"):return
  check(t.length()<=LIMITS[key][i],label+" character cap "+str(i))
  check(has_glyphs(t),label+" font coverage")
  check(not t.contains("%") and not t.contains("\n") and not t.contains("  "),label+" final copy")
 var en=pair[0]
 var hint=pair[1]
 var normalized=""
 var valid=true
 for c in en.to_lower():
  if c>="a" and c<="z":normalized+=c
  elif c not in " ,.!?'-":valid=false
 check(valid and normalized!="" and en[0]==en[0].to_upper(),label+" spoken English")
 check(not has_han(hint) and hint!="",label+" English hint")
 check(en.right(1) in [".","!","?"],label+" complete sentence")
 var words=hint.to_lower().split(" · ")
 check(words.size()>=2 and words.size()<=3,label+" short keyword list")
 for word in words:check(not word.is_empty() and en.to_lower().contains(word),label+" hint matches spoken word")
 var available=401 if key=="say" else 436
 check(fits_english(en,available),label+" two English lines")
 check(width(hint,16)<=available,label+" one hint line")
 check(not seen_en.has(normalized) and not seen_hints.has(hint),label+" distinct lines")
 seen_en[normalized]=label
 seen_hints[hint]=label
 if key=="yes":
  check(en.contains("White Sand Beach") and en.contains("date"),label+" beach invitation")
 if key=="ask":check(en.ends_with("?"),label+" player question")

func scene(who):
 var label="adult "+str(who)
 var data=Dates.get_date(who)
 if not check(data is Dictionary and not data.is_empty(),label+" present"):return
 check(data==Dates.get_date(float(who)),label+" numeric ID after JSON load")
 for key in ["yes","ask"]:line(data.get(key),key,label)
 if not check(data.get("paths") is Array and data.paths.size()==2,label+" two choices"):return
 for choice in 2:
  var note=label+" option "+str(choice)
  var path=data.paths[choice]
  if not check(path is Dictionary,note+" branch"):continue
  for key in ["say","reply"]:line(path.get(key),key,note)
  var title=path.get("title")
  if not check(title is String,note+" caption"):continue
  check(title.length() in range(3,26) and not has_han(title) and title not in titles,note+" distinct short caption")
  check(has_glyphs(title) and width(title,14)<=202,note+" photo title width")
  titles.append(title)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 check(Dates.DATES.size()==19,"adult neighbors only")
 for id in range(1,21):
  if id!=16:scene(id)
 for bad in [-1,0,16,16.0,21,1.5,NAN,INF,null,false,true,"1",[],{}]:
  check(Dates.get_date(bad)=={},"exclude Ruby and invalid IDs "+str(bad))
 check(titles.size()==38 and seen_en.size()==114 and seen_hints.size()==114,"38 photographs and 114 lines with hints")
 print("First date lines: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
