extends RefCounted

static var _rx: Dictionary = {}

static func _re(p: String) -> RegEx:
 if not _rx.has(p):
  _rx[p] = RegEx.create_from_string(p)
 return _rx[p]

static func _has(s: String, p: String) -> bool:
 return _re(p).search(s) != null

static func _sub(s: String, p: String, rep: String) -> String:
 return _re(p).sub(s, rep, true)

static func clean(text: String) -> String:
 var s = text.to_lower()
 for code in [8217, 8216, 700]:
  s = s.replace(String.chr(code), "'")
 s = _sub(s, "(?:[-−+] *[0-9]|[0-9][./,][0-9]|[½¼¾])", " invalidamount ")
 s = _sub(s, "[^a-z0-9']+", " ")
 s = _sub(s, "(?<![a-z])'|'(?![a-z])", " ")
 s = _sub(s, "\\s+", " ").strip_edges()
 s = _sub(s, "\\b(?:pls|plz)\\b", "please")
 s = _sub(s, "\\b(i|we|you|he|she|they)\\s+d\\b", "$1'd")
 s = _sub(s, "\\b(i|we|you|he|she|they)\\s+ll\\b", "$1'll")
 s = _sub(s, "\\b(?:i\\s+m|im)\\b", "i'm")
 s = _sub(s, "\\bid\\s+(?=(?:like|love|have|take|get|want|order|prefer|rather)\\b)", "i'd ")
 s = _sub(s, "\\bwed (?=(?:like|love)\\b)", "we'd ")
 s = _sub(s, "\\bwell (?=(?:have|take|get|buy|order)\\b)", "we'll ")
 s = _sub(s, "\\bill\\s+(?=(?:have|take|get|buy|order|pass|skip)\\b)", "i'll ")
 s = _sub(s, "\\b(don|won|can|didn|doesn|isn|aren|wasn|weren|wouldn|couldn|shouldn|haven|hasn)\\s*t\\b", "$1't")
 s = _sub(s, "\\b(what|that|it|let|how|who|where|there)\\s+s\\b", "$1's")
 s = _sub(s, "\\bwhats\\b", "what's")
 return s

# Keep offers, questions and storytelling out of checkout. Only the remaining
# noun phrase goes to the shop grammar, which must account for every word.
const VERB="(?:buy|purchase|order|get|have|take|grab|pick up)"
const REQUEST="^(?:" + \
 "(?:can|could|may) (?:i|we) (?:(?:please|possibly) )?"+VERB+"|" + \
 "would it be possible (?:for (?:me|us) )?to "+VERB+"|" + \
 "(?:(?:i|we) would|i'd|we'd) (?:just )?(?:like|love)(?: to "+VERB+")?|" + \
 "(?:i|we) (?:just )?(?:want|need)(?: to "+VERB+")?|" + \
 "(?:i'll|we'll|i will|we will|let me) (?:"+VERB+"|go with)|" + \
 "(?:(?:can|could|would|will) you (?:please )?)?(?:give|get|make|bring|sell|serve) (?:me|us)" + \
 ") "
const HELLO="^(?:(?:hi|hello|hey|excuse me|good morning|good afternoon|good evening|okay|ok|um|uh|please|just) )+"
const COURTESY=" if possible(?: please| thanks| thank you)?$"
const PRICE_PRE="^(?:" + \
 "(?:(?:can|could|would|will) you (?:please )?)?(?:tell (?:me|us)|let (?:me|us) know)|" + \
 "(?:would|do) you mind telling (?:me|us)|do you (?:happen to )?know|" + \
 "(?:(?:i|we) (?:want|would like)|(?:i'd|we'd) like) to know|" + \
 "(?:i'm|i am|i was|we're|we are|we were) (?:just )?wondering) "
const END="(?: (?:thanks|thank you|please|today|now|to go|to share|for here|for (?:me|us|ruby|my (?:daughter|wife|son|mom|dad|husband))))+$"

static func order_words(t:String)->String:
 t=_re(HELLO).sub(t,"")
 t=_re(COURTESY).sub(t,"")
 t=_re(REQUEST).sub(t,"")
 t=_re("^(?:(?:please|just) )+").sub(t,"")
 return _re(END).sub(t,"")

static func price_words(t:String)->String:
 t=_re(HELLO).sub(t,"")
 t=_re(PRICE_PRE).sub(t,"")
 # Keep the product and all modifiers intact for direct and embedded questions.
 t=_re("^(?:how much(?: do you charge for| are you charging for| is| are| does| do| would| will| for|'s)?|(?:what(?:'s| is| are)? )?(?:the )?(?:price|cost)(?: of| for)?|what(?: does| do| would| will|'s)?) ").sub(t,"")
 t=_re("(?: (?:please|here|today|tonight|thanks|price|thank you|altogether|in total))+$").sub(t,"")
 return _re(" (?:is|are|(?:(?:would|will) )?(?:be|cost|costs|come to|comes to))$").sub(t,"")

static func intent(t:String,has_item:bool)->String:
 if t.is_empty():return "chat"
 var meta=_has(t,"\\b(?:how do you (?:say|spell|pronounce)|what does .+ mean|in english|grammar|pronounce|spelling|for example|story|stories)\\b")
 if meta or _has(t,"\\b(?:i|we) (?:like|love|enjoy|had|think|wish|hope|heard|hate)\\b"):return "chat"
 if t=="no" or _has(t,"\\b(?:never ?mind|no thanks|no thank you|forget it|changed my mind|i'll pass|nothing for me|not today|skip it)\\b"):
  return "cancel"
 if _has(t,"\\bcancel\\b") and (has_item or _has(t,"\\b(?:order|purchase|that|it)\\b|^(?:please )?cancel(?: please)?$")):return "cancel"
 if _has(t,"\\bhow much (?:sugar|milk|caffeine|time|water)\\b"):return "chat"
 if has_item and _has(t,"\\b(?:how much|price|prices|cost|costs)\\b"):
  return "chat" if _has(t,"\\b(?:[a-z]+n't|not|never|cannot)\\b") else "price"
 if _has(t,"\\b(?:menu|prices|price list|what (?:can (?:i|we) (?:order|get|buy)|is available|are my options|drinks|sizes|flavors)|do you (?:sell|serve|carry|offer)|show me (?:the )?(?:options|items|list))\\b"):
  return "menu"
 if _has(t,"^(?:how much(?: is it)?|what do you have|what's available|price)(?: today| please)?$"):return "menu"
 if not has_item:return "chat"
 if _has(t,"\\b(?:do you have|have you got|got any|available|in stock|what kinds? of)\\b"):return "menu"
 var req=_has(_re(HELLO).sub(t,""),REQUEST)
 # A final "if possible" softens a direct request. Keep any real condition.
 if req:t=_re(COURTESY).sub(t,"")
 if _has(t,"\\b(?:[a-z]+n't|not|never|cannot|used to|if|wonder|wondering|later|tomorrow|yesterday|next week|last time|recommend|favorite|prefer|asked|said|told|ordered|bought|story|tell me|want to know)\\b"):
  return "chat"
 if _has(t,"\\b(?:just kidding|joking|pretend|example|practice|practicing|quote|to know|to see|to try|to rent|to borrow|reservation)\\b"):return "chat"
 var short_ord=_has(t,"(?:^please | (?:please|thanks|thank you)$)")
 if req or short_ord:
  return "clarify" if _has(t,"\\b(?:or|either|maybe|perhaps|whichever|anything|something)\\b") else "buy"
 return "chat"

