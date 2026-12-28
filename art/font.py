from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset
import re
chars=''.join(p.read_text() for p in list(Path('scripts').rglob('*.gd'))+list(Path('data').rglob('*.json')))
# Localized activity panels include both Godot resources and JSON tables.
for bay in (Path("scripts/features/bay32"), Path("scripts/features/bay33"), Path("scripts/features/bay34"), Path("scripts/features/bay35")):
    chars += "".join(p.read_text() for p in bay.rglob("*") if p.suffix in {".tres", ".json"} or p.name=="glyphs.txt")
chars += "".join(chr(int(n,16)) for n in re.findall(r"\\u([0-9a-fA-F]{4})",chars))
chars+='枫叶湾英语人生周一二三四五六日春夏秋冬新城市小镇早晨晚上工作时间学习生活背包家亲子'+''.join(map(chr,range(32,127)))+'·←→✓★☆×「」…～、，。！？—（）／“”‘’¥×'
f=TTFont('../WordQuest/.tools/SC.ttf', recalcTimestamp=False)
o=subset.Options()
o.layout_features=[]
s=subset.Subsetter(options=o)
s.populate(text=chars)
s.subset(f)
instantiateVariableFont(f,{'wght':600},inplace=True)
f.save('assets/maple.ttf')
