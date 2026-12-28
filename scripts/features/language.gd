extends RefCounted

# Display-only locale. Never rewrite a game state, command, dialogue or recording.
const Legacy=preload("res://scripts/features/legacy_english.gd")
const PREFS="user://maple-language.cfg"
const ROOT="res://data/zh/"
const CATALOGS=["base","lights","quay","viu_ui","ui"]
const CACHE_MAX=2048
var chinese=false
var path=""
var _ui={}
var _entries={}
var _quay={}
var _patterns={}
var _cache={}
var _phrases={}
var _words={}
var _clues={}
var _token=RegEx.create_from_string("%(?:[-+0-9.]*[dfs]|%)")

func _read(file):
 var content=FileAccess.get_file_as_string(ROOT+file+".json")
 var parsed=JSON.parse_string(content)
 return parsed if parsed is Dictionary else {}

func start(preference_path=PREFS):
 path=preference_path
 _ui=_read("ui")
 var prefs=ConfigFile.new()
 var stored=path!="" and FileAccess.file_exists(path) and prefs.load(path)==OK
 var value=prefs.get_value("display","language","en") if stored else "en"
 _set_language(value is String and value=="zh")

func _set_language(enable):
 chinese=enable
 _cache.clear()
 if not chinese or not _entries.is_empty():return
 for file in CATALOGS:
  var data=_ui if file=="ui" else _read(file)
  if file=="quay":_quay=data
  _entries.merge(data,file!="quay")
 for source in _entries:
  if "%" in source:_index(source,_entries[source])
 # Prefer a full status line over a short prefix such as "Day %d   %s".
 for bucket in _patterns.values():
  bucket.sort_custom(func(a,b):return a[2].length()>b[2].length())

func toggle():
 _set_language(not chinese)
 if path=="":return true
 var prefs=ConfigFile.new()
 prefs.set_value("display","language","zh" if chinese else "en")
 return prefs.save(path)==OK

func next_label():
 return "English" if chinese else _ui.get("Switch to Chinese","ZH")

# The English program formats some labels before painting. Index the two
# fixed ends once, then match only templates that could produce this label.
func _index(source,target):
 var tokens=_token.search_all(source)
 if tokens.is_empty():return
 var prefix=source.left(tokens[0].get_start())
 var suffix=source.substr(tokens[-1].get_end())
 var literal=prefix if prefix.length()>=suffix.length() else suffix
 var bucket="<"+prefix.left(2) if literal==prefix else ">"+suffix.right(2)
 var required=""
 if literal.length()<2 or literal.strip_edges().is_empty():
  # A pair of open ends such as "%s opens at %s" needs an interior anchor.
  for i in range(1,tokens.size()):
   var start=tokens[i-1].get_end()
   var part=source.substr(start,tokens[i].get_start()-start)
   if part.strip_edges().length()>required.strip_edges().length():required=part
  if required.strip_edges().length()<2:return
  bucket="*"
 var pattern="^"
 var at=0
 for token in tokens:
  pattern+="\\Q"+source.substr(at,token.get_start()-at)+"\\E"
  match token.get_string().right(1):
   "%":pattern+="%"
   "s":pattern+="(.+?)"
   "d":pattern+="([+-]?[0-9]+)"
   "f":pattern+="([+-]?[0-9]+(?:\\.[0-9]+)?)"
  at=token.get_end()
 pattern+="\\Q"+suffix+"\\E$"
 _patterns.get_or_add(bucket,[]).append([prefix,suffix,pattern,target,null,required])

func _formatted(text,depth):
 for bucket in ["<"+text.left(2),">"+text.right(2),"*"]:
  if not _patterns.has(bucket):continue
  for item in _patterns[bucket]:
   if not text.begins_with(item[0]) or not text.ends_with(item[1]):continue
   if item[5]!="" and item[5] not in text:continue
   if item[4]==null:item[4]=RegEx.create_from_string(item[2])
   var found=item[4].search(text)
   if not found:continue
   var parts=""
   var pos=0
   var index=1
   for token in _token.search_all(item[3]):
    parts+=item[3].substr(pos,token.get_start()-pos)
    if token.get_string()=="%%":parts+="%"
    else:
     var arg=found.get_string(index)
     parts+=_translate(arg,depth+1) if token.get_string()=="%s" else arg
     index+=1
    pos=token.get_end()
   return parts+item[3].substr(pos)
 return ""

func _translate(text,depth=0):
 if _entries.has(text):return _entries[text]
 if text.is_empty() or depth>5:return text
 var core=text.strip_edges()
 if core.is_empty():return text
 if core!=text:
  var left=text.length()-text.strip_edges(true,false).length()
  return text.left(left)+_translate(core,depth+1)+text.substr(left+core.length())
 var translated=_formatted(core,depth)
 if translated!="":return translated
 for divider in ["·"," / ","   "," | ","  "]:
  if divider not in text:continue
  var parts=text.split(divider)
  for i in parts.size():parts[i]=_translate(parts[i],depth+1)
  return divider.join(parts)
 return text

func display(value,in_quay=false):
 if not chinese:return Legacy.display(value)
 var text=str(value)
 if in_quay and _quay.has(text):return _quay[text]
 if _cache.has(text):return _cache[text]
 if _cache.size()>=CACHE_MAX:_cache.clear()
 var translated=_translate(text)
 _cache[text]=translated
 return translated

# Keep answers, audio and prompts in English. Look up the auxiliary text
# using the original sentence or permanent word ID, never the hint alone.
func hint(english,fallback,lesson_id=""):
 if not chinese or lesson_id.begins_with("own-"):return fallback
 if _phrases.is_empty():_phrases=_read("phrases")
 if _phrases.has(english):return _phrases[english]
 return display(fallback)

func definition(keys,fallback):
 if chinese:
  if _words.is_empty():_words=_read("lookup")
  for key in keys:
   if _words.has(key):return _words[key]
 return fallback

func clue(word):
 if not chinese:return word[3]
 if _clues.is_empty():_clues=_read("clues")
 return _clues.get(word[0],word[3])
