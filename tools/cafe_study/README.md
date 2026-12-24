# 枫叶湾 · 咖啡馆街景样板

双击项目根目录的「预览咖啡馆街景.command」，在本机 Godot 4.5.1 中查看这段街景。程序使用内存存档。街坊停在固定位置，时间固定在上午 9 点半，方便对比画面。镜头可以移动，不会触发交易或剧情。

| 操作 | 效果 |
| --- | --- |
| 空格 | 同机位切换原版和样板 |
| 数字 1 到 6 或左右方向键 | 咖啡馆、街边、窗前小桌、俯视街区、树荫下、花圃近景 |
| 拖动、滚轮、WASD | 环视、缩放、平移 |
| R、F、Esc | 复位当前机位、切换镜头效果、退出 |

本地对比页 `output/cafe_study/枫叶湾-咖啡馆街景对比.html` 内嵌十二张同机位实景图，可以单独拷贝。原始 PNG 在同一目录。

## 实现与重拍

全部改造都在原项目的 `tools/` 下，沿用该目录的 `.gdignore`。主场景和发布包不会加载样板。运行时使用 `GLTFDocument` 加载这里的独立网格，用 `style` 临时替换街道装饰、光照和材质。人物保留原来的比例和装扮，曲面法线只在网格副本中平滑。样板外的商店沿用原有设计。

`study.gd` 的 `VIEWS` 记录机位、取景目标和景深系数。`add_model` 放置独立模型，`coat` 绑定材质。若扩展到游戏，需让道具位置与人行导航、可点击区域、天气、夜景和遮挡联动。近景树叶和全屏景深均以桌面预览为目标，再上手机前应分级简化及测帧。

在项目根目录运行下列命令。只有修改对应模型生成器时才需要重新生成 GLB。

```sh
for part in promenade flora furniture shop; do
  python3 -B "tools/cafe_study/$part.py"
done
GODOT="../WordQuest/.tools/Godot.app/Contents/MacOS/Godot"
"$GODOT" --no-focus --audio-driver Dummy --resolution 1920x1080 --disable-render-loop --fixed-fps 30 -s tools/cafe_study/study.gd -- --smoke --capture
python3 -B tools/cafe_study/compare.py
"$GODOT" --no-focus --audio-driver Dummy --resolution 1280x720 -s tools/cafe_study/study.gd -- --smoke --test-switch
```
