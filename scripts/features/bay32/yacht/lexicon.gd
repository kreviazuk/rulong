extends Resource

# A typed resource keeps local translations exportable without changing the
# application's catalogue, Android filters or the player's language setting.
@export var zh:Dictionary={}

func line(h,value):
 if h.ui is Control and h.ui.has_meta("maple_language") and h.ui.get_meta("maple_language").chinese:
  return zh.get(value,value)
 return value
