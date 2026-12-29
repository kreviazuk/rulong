extends RefCounted

# The recipe strip keeps both languages available while the stove is on.
const WORDS={
 "Simmer":"慢炖","Bake":"烘焙","Warming up":"加热中","Stir":"搅拌","Stir now":"现在搅拌",
 "Lower the heat":"调小火力","Foam":"泡沫","Simmering":"小火慢炖","Swipe sideways":"左右滑动",
 "Boiled over":"汤溢出来了","Oven":"烤箱","Bake at %d°C":"建议温度 %d°C",
 "Set the oven":"设置温度","Baking":"烘烤中","Pull down":"向下拉","Take out":"出炉",
 "Take it out now":"现在出炉","Turn it down":"降低温度","Use low heat.":"调至小火。",
 "Turn the heat to low for a gentle simmer.":"汤开了，转小火慢炖。",
 "Heat the broth until small bubbles appear.":"把汤加热到冒出小气泡。",
 "Swipe sideways to stir the pot.":"左右滑动，搅拌锅里的食材。",
 "Let the flavors blend on low heat.":"保持小火，慢慢炖出香味。",
 "The pot boiled over. Let's try again!":"汤溢出来了，再试一次吧！",
 "The broth is ready. Fill the bowls!":"汤炖好了，盛进碗里吧！",
 "Wait for the next stir mark.":"等到下一个标记再搅拌。",
 "Choose the oven temperature.":"选择烤箱温度。",
 "Watch the dough rise and turn golden.":"观察面团膨胀，烤至金黄。",
 "The oven is too hot. Turn it down.":"烤箱温度太高了，调低一些。",
 "Pull the tray down when the bar turns green.":"进度到了绿色区域就向下拉出烤盘。",
 "Golden brown! Pull the tray out.":"烤到金黄了！向下拉出烤盘。",
 "The tray is out. Time to plate!":"出炉了，准备装盘！",
 "Keep baking until the marker reaches green.":"继续烘烤，等指针进入绿色区域。"
}

static func ready(s):
 return s.can_stir if s.turn=="stir" else s.cooked>=s.target

static func danger(s):
 if s.turn=="stir":return s.boil>=.5
 return s.cooked>=s.max_target or s.temp>s.oven[s.ideal]+10.

static func status(s):
 if s.turn=="stir":
  if danger(s):return "Lower the heat" if s.heat>1 else "Use low heat."
  if ready(s):return "Stir now"
  if not s.heat:return "Heat off"
  return "Warming up" if s.temp<s.simmer else "Simmering"
 if ready(s):return "Take it out now"
 if not s.heat:return "Set the oven"
 if danger(s):return "Turn it down"
 return "Warming up" if s.temp<130. else "Baking"

static func line(s):
 if s.turn=="stir":
  if danger(s) and s.heat>1:return "Turn the heat to low for a gentle simmer."
  if ready(s):return "Swipe sideways to stir the pot."
  if not s.heat:return "Turn the heat back on to continue."
  if s.temp<s.simmer:return "Heat the broth until small bubbles appear."
  if s.heat>1:return "Turn the heat to low for a gentle simmer."
  return "Let the flavors blend on low heat."
 if ready(s):return "Golden brown! Pull the tray out."
 if not s.heat:return "Choose the oven temperature."
 if danger(s):return "The oven is too hot. Turn it down."
 if s.cooked<s.target*.5:return "Watch the dough rise and turn golden."
 return "Pull the tray down when the bar turns green."

static func done(s):
 if s.turn=="stir":return "The broth is ready. Fill the bowls!"
 if s.turn=="remove":return "The tray is out. Time to plate!"
 return "Both sides are golden. Plate it up!"
