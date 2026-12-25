extends RefCounted

# All state is scoped to a single shift. The job decides what is recorded
# when the guest accepts the response and when the player resumes work.
var help=[false,false,false]
var checking_help=false
var question={}
var options=[]
var wrong=-1
var answered=false

func ask(g,f,data):
 question=data
 options=[0,1,2]
 options.shuffle()
 wrong=-1
 answered=false
 g.display(f.PAGE)
 g.say_english(question.ask)

func request_help(g,f,op,assessment):
 if checking_help:
  if op in ["ask","cancel"]:
   if op=="ask":
    help[f.guest]=true
    f.problem=""
   checking_help=false
   g.display(f.PAGE)
  return true
 if op!="help" or not question.is_empty():return false
 if assessment and not help.has(true):
  checking_help=true
  g.display(f.PAGE)
 else:
  help[f.guest]=true
  f.problem=""
 return true

func respond(g,f,op):
 if op=="zh":f.translated=not f.translated
 elif op=="audio":f.toggle_audio(g,question.ask)
 elif op=="listen":g.say_english(question.ask)
 elif op=="repeat" and answered:g.say_english(question.answers[0][0])
 elif op in ["reply:0","reply:1","reply:2"] and not answered:
  var index=int(op.right(1))
  if options[index]!=0:
   wrong=index
   return
  answered=true
  g.display(f.PAGE)
  g.say_english(question.answers[0][0])
