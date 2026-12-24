extends SceneTree

func _init():
 var legal=FileAccess.open("res://assets/Engine-notices.txt",FileAccess.WRITE)
 legal.store_line(Engine.get_license_text())
 for item in Engine.get_copyright_info():
  legal.store_line("\n"+item.name)
  for part in item.parts:
   for author in part.copyright:legal.store_line(author)
   legal.store_line(part.license)
 var licenses=Engine.get_license_info()
 for key in licenses:
  legal.store_line("\n"+key+"\n"+licenses[key])
 legal.close()
 quit()
