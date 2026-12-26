extends RefCounted

# Game dates are one-based. Preview values affect presentation only.
const SEASONS=["Spring","Summer","Fall","Winter"]
const FESTIVALS=["Flower Festival","Lantern Night","Harvest Festival","Starlight Festival"]
const TIMES=[480,780,1050,1230]
const HOURS=["Dawn","Afternoon","Dusk","Night"]
const DAYS=[
 ["Clear","Breezy","Light rain","Cloudy","Clear","Breezy","Clear"],
 ["Clear","Cloudy","Light rain","Clear","Breezy","Clear","Breezy"],
 ["Breezy","Clear","Light rain","Breezy","Cloudy","Clear","Breezy"],
 ["Clear","Cloudy","Light snow","Clear","Breezy","Light snow","Clear"]
]
var preview=false
var which=0
var period=0
var wet=false
var holiday=false

static func season(day):return ((int(day)-1)/7)%4
static func weekend(day):return (int(day)-1)%7>=5
static func forecast(day):
 var index=(int(day)-1)%7
 var year=(int(day)-1)/28
 if year>0 and index in [0,1,3,4]:
  var pattern=[0,1,3,4]
  index=pattern[(pattern.find(index)+year)%4]
 return DAYS[season(day)][index]
static func at_time(day,minutes):
 var sky=forecast(day)
 if sky in ["Light rain","Light snow"]:
  if minutes>=1140:return "Breezy"
  if minutes>=720 and minutes<960:return "Cloudy"
 if sky=="Cloudy" and minutes>=900:return "Clear"
 if sky=="Clear" and minutes>=810 and minutes<975:return "Breezy"
 return sky
func current_season(s):return which if preview else season(s.day)
func current_time(s):return TIMES[period] if preview else s.time
func festival(s):return holiday if preview else weekend(s.day)
func weather(s):
 if preview:return ("Light snow" if which==3 else "Light rain") if wet else "Clear"
 return at_time(s.day,s.time)
