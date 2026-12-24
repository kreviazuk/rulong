extends RefCounted

const EXPAND: Dictionary = {
 "i'm": ["i", "am"], "you're": ["you", "are"], "we're": ["we", "are"], "they're": ["they", "are"],
 "i've": ["i", "have"], "you've": ["you", "have"], "we've": ["we", "have"], "they've": ["they", "have"],
 "i'll": ["i", "will"], "you'll": ["you", "will"], "he'll": ["he", "will"], "she'll": ["she", "will"],
 "we'll": ["we", "will"], "they'll": ["they", "will"], "let's": ["let", "us"], "cannot": ["can", "not"],
 "what's": ["what","is"], "where's": ["where","is"], "who's": ["who","is"], "how's": ["how","is"],
 "it's": ["it","is"], "that's": ["that","is"], "there's": ["there","is"], "here's": ["here","is"],
 "he's": ["he","is"], "she's": ["she","is"],
 "can't": ["can", "not"], "won't": ["will", "not"], "don't": ["do", "not"], "doesn't": ["does", "not"],
 "didn't": ["did", "not"], "isn't": ["is", "not"], "aren't": ["are", "not"], "wasn't": ["was", "not"],
 "weren't": ["were", "not"], "haven't": ["have", "not"], "hasn't": ["has", "not"], "hadn't": ["had", "not"],
 "couldn't": ["could", "not"], "wouldn't": ["would", "not"], "shouldn't": ["should", "not"], "mustn't": ["must", "not"]
}
const NUMS: Dictionary = {"one": "1", "two": "2", "three": "3", "four": "4", "five": "5", "six": "6", "seven": "7", "eight": "8", "nine": "9", "ten": "10"}
const D_SUBJ: Dictionary = {"i'd": "i", "you'd": "you", "he'd": "he", "she'd": "she", "we'd": "we", "they'd": "they"}
const SYN: Dictionary = {
 "bicycle":"bike", "bicycles":"bikes", "café":"cafe", "ok":"okay",
 "mom":"mother", "mum":"mother", "dad":"father", "colour":"color", "favourite":"favorite"
}
const POLITE: Dictionary = {"please": true, "kindly": true}

# Separate ordinary punctuation without erasing a decimal, time, price, hyphen
# or possessive. Unknown characters must invalidate the whole answer.
static var breaks=RegEx.create_from_string("[\\s!?;“”\"()…，。！？、]+|[.,:](?![0-9])")
static var meridiem=RegEx.create_from_string("(?<=[0-9])(am|pm)\\b")
static var currency_gap=RegEx.create_from_string("(?<=[£€$])\\s+(?=[0-9])")
static var valid=RegEx.create_from_string("^(?:"+
 "\\p{Latin}+(?:['-]\\p{Latin}+)*(?:(?<=s)')?|"+
 "[a-z]+[0-9]+|[0-9]+(?:st|nd|rd|th|[a-z])|"+
 "[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?|"+
 "[-+]?[£€$]?(?:[0-9]+(?:,[0-9]{3})*(?:\\.[0-9]+)?|\\.[0-9]+)%?)$")

static func equivalent(expected: String, response: String) -> bool:
 var a: Array = _norm(expected)
 return not a.is_empty() and a == _norm(response)

static func _norm(text: String) -> Array:
 var s: String = text.to_lower().replace("\u2019", "'").replace("\u2018", "'").replace("\u02bc", "'")
 s = s.replace("a.m.","am").replace("p.m.","pm").replace("‑","-").replace("‐","-")
 s = meridiem.sub(s," $1",true)
 s = currency_gap.sub(s,"",true)
 s = breaks.sub(s," ",true)
 var toks: Array = []
 var quoted=false
 for w in s.split(" ", false):
  if w.begins_with("'"):
   quoted=true
   w=w.trim_prefix("'")
  if quoted and w.ends_with("'"):
   quoted=false
   w=w.trim_suffix("'")
  if valid.search(w)==null:return []
  toks.append(w)
 if toks.is_empty():
  return []
 while toks.size() > 1 and POLITE.has(toks[0]):
  toks.remove_at(0)
 while toks.size() > 1 and (toks.back()=="please" or (toks.back()=="kindly" and toks[0] in ["can","could","may"])):
  toks.pop_back()
 var out: Array = []
 var n: int = toks.size()
 for i in range(n):
  var t: String = toks[i]
  if i == 0 and t == "thanks":
   out.append_array(["thank", "you"])
  elif D_SUBJ.has(t) and i + 1 < n and (toks[i + 1] == "like" or toks[i + 1] == "love"):
   out.append_array([D_SUBJ[t], "would"])
  elif EXPAND.has(t):
   out.append_array(EXPAND[t])
   if t.ends_with("'s") and i+1<n and toks[i+1]=="been":out[-1]="has"
  else:
   out.append(NUMS.get(t, SYN.get(t, t)))
 if out.size() >= 3 and out[0] in ["can","could","may"] and out[1] in ["i","we"]:
  var k: int = 3 if out.size() >= 4 and POLITE.has(out[2]) else 2
  if out[k] in ["have","get","order","buy"]:
   if k == 3:
    out.remove_at(2)
   out[0] = "can"
   if out[2]=="get":out[2]="have"
 elif out.size() >= 3 and (out[0] == "can" or out[0] == "could") and out[1] == "you":
  if out.size() >= 4 and POLITE.has(out[2]):
   out.remove_at(2)
  out[0] = "can"
 return out
