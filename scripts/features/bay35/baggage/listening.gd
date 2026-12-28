extends RefCounted

# The airline and complete number are still checked by the desk. This step
# asks the player what they heard, independently of the bag they picked up.
var pending := ""
var choices := []
var correction := false
var mistakes := 0
var phrase := "intro"
var line := ""
var muted := false
var plays := 0
var played := 0.
var duration := 0.
var speaking := false
var _owns_voice := false
var _speaker := Callable()
var _stop := Callable()
var _random := RandomNumberGenerator.new()

func connect_voice(h, g, speaker: Callable, stop: Callable):
 _random.randomize()
 _speaker = speaker
 _stop = stop
 if _speaker.is_valid(): return
 # The isolated preview always uses --smoke for slot safety. Manual players
 # can opt in to an English device voice; automated runs never query TTS.
 if g.testing:
  var flags := OS.get_cmdline_user_args()
  if "--voice" not in flags or "--auto" in flags or "--visual" in flags: return
  if h == null or h.get("automated") != false: return
 var voices := DisplayServer.tts_get_voices_for_language("en")
 if not voices.is_empty():
  var voice: String = voices[0]
  _speaker = func(text): DisplayServer.tts_speak(text, voice, 80, 1., .9, 0, true)
  _stop = DisplayServer.tts_stop

func silence():
 if _owns_voice and _stop.is_valid(): _stop.call()
 _owns_voice = false
 speaking = false
 played = duration

func say(kind: String, sentence: String):
 silence()
 phrase = kind
 line = sentence
 duration = maxf(1.5, .43 * line.split(" ",false).size() + .25)
 played = 0.
 if not muted:
  plays += 1
  speaking = true
  if _speaker.is_valid():
   _owns_voice = true
   _speaker.call(line)

func replay():
 say(phrase, line)

func toggle_mute():
 muted = not muted
 if muted: silence()
 else: replay()

func tick(dt: float):
 played = minf(duration, played + dt)
 if played >= duration: speaking = false

func begin(action: String, tag: String):
 pending = action
 correction = false
 var suffix := tag.right(2)
 var swapped := suffix[1] + suffix[0]
 # Adjacent / transposed digits are plausible distractions. Keep the
 # number of leading zeroes, even for the repeated digit in "33".
 var near := "%02d" % ((suffix.to_int() + 1) % 100)
 if swapped in [suffix,near]: swapped = "%02d" % ((suffix.to_int() + 10) % 100)
 choices = [swapped,near]
 if _random.randi_range(0,1) == 0: choices.reverse()
 choices.insert(_random.randi_range(0,2),suffix)

func answer(digits: String, tag: String) -> String:
 if pending == "" or not digits in choices: return ""
 correction = digits != tag.right(2)
 if correction:
  mistakes += 1
  return ""
 var action := pending
 cancel()
 return action

func cancel():
 pending = ""
 correction = false
 choices = []

func annotate(v: Dictionary):
 v.quiz = pending != ""
 v.choices = choices.duplicate()
 v.correction = correction
 v.mistakes = mistakes
 v.muted = muted
 v.speaking = speaking
 v.plays = plays
 v.line = line
 v.phrase = phrase
 v.played = played
 v.duration = duration
