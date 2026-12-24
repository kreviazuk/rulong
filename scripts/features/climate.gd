extends RefCounted

# Game dates are one-based. Preview values affect presentation only.
const SEASONS=["春","夏","秋","冬"]
const FESTIVALS=["春日花节","夏夜灯会","秋收节","冬日星光节"]
const TIMES=[480,780,1050,1230]
const HOURS=["清晨","午后","黄昏","夜晚"]
const DAYS=[
 ["晴朗","微风","小雨","多云","晴朗","微风","晴朗"],
 ["晴朗","多云","小雨","晴朗","微风","晴朗","微风"],
 ["微风","晴朗","小雨","微风","多云","晴朗","微风"],
 ["晴朗","多云","小雪","晴朗","微风","小雪","晴朗"]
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
 if sky in ["小雨","小雪"]:
  if minutes>=1140:return "微风"
  if minutes>=720 and minutes<960:return "多云"
 if sky=="多云" and minutes>=900:return "晴朗"
 if sky=="晴朗" and minutes>=810 and minutes<975:return "微风"
 return sky
func current_season(s):return which if preview else season(s.day)
func current_time(s):return TIMES[period] if preview else s.time
func festival(s):return holiday if preview else weekend(s.day)
func weather(s):
 if preview:return ("小雪" if which==3 else "小雨") if wet else "晴朗"
 return at_time(s.day,s.time)
