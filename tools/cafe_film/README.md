# 枫叶湾 · 咖啡馆光影样片

五个机位共用街景样板、游戏角色和原有建筑。用 Blender 4.5 的 Cycles 在本机离线渲染，用来选择美术方向。游戏内的 Godot 实时样板仍在 [cafe_study](../cafe_study/README.md)。两份样板都由 `tools/.gdignore` 隔离，渲染不会启动游戏或读取玩家存档。

| 图像 | 镜头 | 重点 |
| --- | --- | --- |
| 雨后亮灯 · `lanterns.png` | lanterns | 蓝调天光、门灯、湿路面、橱窗反射 |
| 沿街散步 · `terrace.png` | terrace | 日照、植被投影、角色在全景里的可读性 |
| 一只蓝闪蝶 · `ruby.png` | ruby | 亲子互动、面部视线和补光 |
| 窗边下午茶 · `brunch.png` | brunch | 木材、釉面、果实与奶泡 |
| 花间 · `dew.png` | dew | 花瓣透光、翅脉、微距景深 |

在项目根目录执行下列命令。默认使用本机 Blender.app，其他路径可通过环境变量 `BLENDER` 指定。PNG 写入 `output/cafe_film`，日志在其中的 `.logs` 下。用新后缀试拍可保留同机位成片。

```sh
# 低分辨率试拍，机位、宽度、采样数、后缀
tools/cafe_film/run.sh lanterns 896 5 _test
# 按成片设置重拍指定机位，或将 ruby 换成 all 重拍全套
tools/cafe_film/run.sh ruby
```

`film.py` 负责取景、人物姿势、材质和灯光。场景额外使用的 `accents.glb`、`tea.glb`、`flowers.glb`、`butterfly.glb` 各有同名 Python 生成脚本，使用项目的 `art/mesh.py`。这些是高细节渲染模型，移动端采用前需要减面、烘焙并在真机检查帧率。
