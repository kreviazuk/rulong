extends RefCounted

# Keep tray and bag IDs stable even when the artwork moves.
const MENU_ROOT="res://assets/venues/cafe/menu/"
const KEY="cafe_pastries"
const FIRST_PASTRY=7
const ITEMS=[
 {"image":"drinks/latte","en":"latte","zh":"拿铁","price":5},
 {"image":"drinks/cappuccino","en":"cappuccino","zh":"卡布奇诺","price":5},
 {"image":"drinks/mocha","en":"mocha","zh":"摩卡","price":5},
 {"image":"drinks/americano","en":"americano","zh":"美式咖啡","price":5},
 {"image":"drinks/coffee","en":"coffee","zh":"滴滤咖啡","price":5},
 {"image":"drinks/tea","en":"tea","zh":"茶","price":5},
 {"image":"drinks/cold_brew","en":"cold brew","zh":"冷萃咖啡","price":5},
 {"image":"pastries/blueberry_muffin","en":"blueberry muffin","zh":"蓝莓松饼","price":4,"energy":14},
 {"image":"pastries/strawberry_cake","en":"strawberry cake","zh":"草莓蛋糕","price":6,"energy":22},
 {"image":"pastries/croissant","en":"croissant","zh":"牛角包","price":4,"energy":15},
 {"image":"pastries/chocolate_chip_cookie","en":"chocolate chip cookie","zh":"巧克力曲奇","price":3,"energy":10},
 {"image":"pastries/cinnamon_roll","en":"cinnamon roll","zh":"肉桂卷","price":5,"energy":18}
]
static var pictures:Dictionary={}

static func draw(g,index,x,y,w,h):
 var image=ITEMS[index].image
 if not pictures.has(image):pictures[image]=load(MENU_ROOT+image+".tres")
 g.ui.draw_texture_rect(pictures[image],g.rect(x,y,w,h),false)

static func valid(data):
 if not data is Dictionary:return false
 for key in data:
  if not key is String or not key.is_valid_int():return false
  if int(key) not in range(FIRST_PASTRY,ITEMS.size()) or key!=str(int(key)):return false
  var n=data[key]
  if not (n is int or n is float) or not is_finite(n) or n!=int(n) or n<0 or n>999:return false
 return true

static func count(s,i):
 return int(s.extensions.get(KEY,{}).get(str(i),0))

static func total(s):
 var n=0
 for i in range(FIRST_PASTRY,ITEMS.size()):n+=count(s,i)
 return n
