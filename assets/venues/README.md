# 场所图片与模型

图片按场所、用途和品类存放。场所名沿用 [venues.json](../../data/venues.json) 中的英文标识，文件名用简短的英文小写单词，多个单词用下划线连接。

| 场所 | 用途 | 目录示例 |
| --- | --- | --- |
| 枫叶咖啡馆 | 菜单饮品 | `cafe/menu/drinks/` |
| 枫叶咖啡馆 | 菜单点心 | `cafe/menu/pastries/` |
| 面包房 | 面包商品图 | `bakery/menu/bread/` |
| 超市 | 水果商品图 | `market/products/fruit/` |
| 花店 | 花束商品图 | `florist/products/bouquets/` |

咖啡馆和生鲜超市已按此结构整理。其他店铺的示例目录等有图片时再创建。人物头像、海报等可按用途放入对应场所的 `portraits/`、`posters/`。

## 室内自由参观

- 在项目根目录运行 `python3 -B art/visits.py`，同时生成 13 个 `assets/venues/<场所>/interior/visit.glb` 和 [visits.json](../../data/visits.json)。从 [visits.py](../../art/visits.py) 进入花店、面包房、餐厅和其他场所各自的模型脚本。原有小房间单独保留给任务。
- 每项 `box` 按地面中心 X、Z、宽、深、高排列，单位为米。`stand` 是玩家停留的 X、Z。可参观项目在前，仅用于避障的家具在末尾。模型与展品配置要一起更新，新增中文字后运行 `python3 -B art/font.py` 并让 Godot 重新导入。
- 港湾旅舍右侧的[棋牌室](../../docs/screenshots/bay_games/lounge.png)由 `visit_town.py` 的 `game_lounge` 生成。棋桌跟随旅舍模型加载，碰撞、近看与带路共用 `inn` 第六个参观点。保留该项的 `activity` 值 `bay_games` 供入座判断。
- 用 `art/visit_render.sh florist bakery diner library museum` 重新生成[离线预览](../../docs/previews/visits/)。相机、触控和双语界面见 [venue_visit.gd](../../scripts/features/venue_visit.gd)，寻路与遮挡见 [visit_floor.gd](../../scripts/features/visit_floor.gd)。

## 复用和替换

- 独立图片可直接按名称引用。多款商品合用一张图集时，原图放在用途目录，每款商品用一个 Godot `AtlasTexture` 文件指向自己的区域。
- 咖啡馆的 [items_atlas.png](cafe/menu/items_atlas.png) 有 4 列 3 行，每格 362 × 362 像素。菜单、点心袋和接单托盘共用同一批资源。其他场景也可直接引用 `res://assets/venues/cafe/menu/drinks/latte.tres`。
- 调整图集排版时修改对应资源的 `region`，保留商品文件名和 [cafe_items.gd](../../scripts/features/cafe_items.gd) 中的原有编号，保证存档仍能找到同一款商品。
- 通用界面图标沿用现有图标库。通用 3D 模型与海岸场景继续沿用原目录。

## 生鲜超市

[商品目录](../../data/market.json)中的分区和商品编号组成路径。每件商品配一个单网格 GLB 模型及同名的 256 × 256 透明 PNG。例如 [杏仁奶商品图](market/products/dairy/almond_milk.png) 和 [杏仁奶模型](market/products/dairy/almond_milk.glb)。图标直接从模型渲染，商品卡、购物袋和收银员班次共用。

| 目录 | 内容 |
| --- | --- |
| `market/interior/` | 大厅、双面货架、柜台、休息区和取车区 |
| `market/posters/` | 海湾壁画 |
| `market/products/` | 按货架顺序分为 fruit、vegetables、bakery、drinks、dairy、meat、frozen、snacks、pantry、sauces、home、care |

在项目根目录运行 `python3 -B art/market_hall.py` 生成大厅，运行 `python3 -B art/market_products.py` 生成商品模型。图标渲染命令见 [market_icons.cpp](../../art/market_icons.cpp)。[大厅模型预览](../../docs/previews/market/fresh_market.png)和[商品图鉴](../../docs/previews/market/catalogue.png)仅用于说明，未随游戏导出。

## ドン・キホーテ

[店内场景](donki/interior/hall.tscn)包含 8 个分区、64 款商品，共 795 件陈列品。双面货架和端架沿中央通道排列，入口两边是收银台和三层促销台。商业街邮局对面有[独立门面](../coast/mesh/donki.glb)，使用同一张横幅。点门口按钮进入[店内漫游](../../scripts/features/donki_floor.gd)，可以导览、查看和旋转商品，暂无结账操作。

[离线 3D 预览](../../docs/previews/donki/store.html)可选择分区、旋转单品，并在「改造对比」里切换俯视和通道视角。[全店图](../../docs/previews/donki/store.png)、[通道图](../../docs/previews/donki/aisle.png)和[商品图鉴](../../docs/previews/donki/catalogue.png)均由模型离线渲染，未随游戏导出。

[商品目录](../../data/donki.json)提供商品编号、名称和价格。[陈列脚本](donki/interior/merchandise.gd)根据[摆放数据](../../data/donki_display.json)为每款商品建立一个 MultiMesh。陈列数量与玩家库存无关。后墙横幅、墙顶字标和入口地垫共用[横幅贴图](donki/posters/mural.png)。室内通用材质只应用到 `Fixtures` 节点。

在项目根目录重建资源。更改价格后需重建大厅、图鉴和预览，货架价签在生成大厅时写入模型。

1. 执行 `python3 -B art/donki_products.py` 生成商品和摆放数据，再执行 `python3 -B art/donki_hall.py` 生成店内设施。执行 `python3 -B art/donki_front.py` 可重建沿街门面。
2. 按 [market_icons.cpp](../../art/market_icons.cpp) 文件开头的说明编译，然后运行 `/tmp/market_icons assets/venues/donki/products/*/*.glb`。
3. 在 macOS 上按 [donki_catalogue.m](../../art/donki_catalogue.m) 的说明生成图鉴。安装 Node.js 和 libpng 后运行 `art/donki_preview/render.sh` 重建场景预览和离线网页。保留两张 `*_before.png` 作为对照。
4. 用 Godot 4.5.1 导入资源后运行 `godot --headless --script res://tools/donki_test.gd` 检查场景、图标、摆放边界和店标比例。使用图形界面运行同一脚本还可核对 MultiMesh 实例变换。

普通店的[日文原标](../../art/donki_logo.png)取自[日本联名发布资料](https://prtimes.jp/main/html/rd/p/000000008.000113813.html)，与 [PPIH 公司介绍](https://ppih.co.jp/common/pdf/PPIHCorporateProfile_ja.pdf)第 11 页的「主な店舗」首图核对过。原标等比缩放至 1086 × 724，位于横幅正中。墙顶和地垫取用下排黄色片假名，替换两侧插画时请保持中间区域的位置和比例。
