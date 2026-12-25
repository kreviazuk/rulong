# 场所图片

图片按场所、用途和品类存放。场所名沿用 [venues.json](../../data/venues.json) 中的英文标识，文件名用简短的英文小写单词，多个单词用下划线连接。

| 场所 | 用途 | 目录示例 |
| --- | --- | --- |
| 枫叶咖啡馆 | 菜单饮品 | `cafe/menu/drinks/` |
| 枫叶咖啡馆 | 菜单点心 | `cafe/menu/pastries/` |
| 面包房 | 面包商品图 | `bakery/menu/bread/` |
| 超市 | 水果商品图 | `market/products/fruit/` |
| 花店 | 花束商品图 | `florist/products/bouquets/` |

咖啡馆已按此结构整理。其他店铺的示例目录等有图片时再创建。人物头像、海报等可按用途放入对应场所的 `portraits/`、`posters/`。

## 复用和替换

- 独立图片可直接按名称引用。多款商品合用一张图集时，原图放在用途目录，每款商品用一个 Godot `AtlasTexture` 文件指向自己的区域。
- 咖啡馆的 [items_atlas.png](cafe/menu/items_atlas.png) 有 4 列 3 行，每格 362 × 362 像素。菜单、点心袋和接单托盘共用同一批资源。其他场景也可直接引用 `res://assets/venues/cafe/menu/drinks/latte.tres`。
- 调整图集排版时修改对应资源的 `region`，保留商品文件名和 [cafe_items.gd](../../scripts/features/cafe_items.gd) 中的原有编号，保证存档仍能找到同一款商品。
- 通用界面图标沿用现有图标库。3D 模型与海岸场景继续沿用原目录。
