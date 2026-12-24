# 枫叶湾 · 海岸大道

独立的 Godot 4.5.1 桌面画质样板。双击项目根目录的 `预览海岸大道.command`，默认以 Forward+、1280 × 720 打开。按 1–6 或左右方向键选机位，2 是落日大道，3 是雨夜酒店。左键拖动环视，滚轮变焦，WASD 移动，Q/E 升降，T 切换光线，R 复位，Esc 退出。

## 在项目根目录复现

```sh
tools/coast_study/shoot.sh --all
MODE=gl_compatibility tools/coast_study/shoot.sh --all
python3 tools/coast_study/compare.py
tools/coast_study/travel.sh
```

可通过环境变量 `GODOT` 指定引擎可执行文件。最后一步需要 ffmpeg。输出在 `output/coast_study`，解压原图包后可打开 HTML 对比。两组机位相同，分别调整了光照和色调映射。Forward+ 截图使用 1.36 倍 3D 渲染比例、AgX、辉光、屏幕空间环境光遮蔽和间接光。兼容模式用 1 倍比例和 ACES。均由 Godot 直接保存视口 PNG。视频与交互预览使用 1 倍比例，视频按每秒 24 帧合成，不能据此估算实时帧率。

场景由 `coast.gd` 组装，加载本目录、已有咖啡馆样板和项目模型库的 GLB。地面倒影由镜像相机和子视口绘制。车辆与人物为静态模型，只在取景区域布景。可通过修改 `SHOTS` 或 `daylight()` 扩展机位和光照。独立运行，不写游戏存档。仅在 Mac 的 AMD Radeon Pro 5500M 上验证，尚未在 Android 测试。

## 素材

天空使用 Poly Haven 的 [Kloofendal 48d Partly Cloudy](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky)、[Industrial Sunset](https://polyhaven.com/a/industrial_sunset_puresky) 和 [Qwantani Dusk 2](https://polyhaven.com/a/qwantani_dusk_2_puresky) 的纯天空 HDRI。路面采用 [Asphalt 02](https://polyhaven.com/a/asphalt_02) 的 2K 颜色和法线贴图。以上素材依据 [Poly Haven CC0 许可](https://polyhaven.com/license) 使用。
