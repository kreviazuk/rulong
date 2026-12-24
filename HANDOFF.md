# 《枫叶湾》新会话交接

**海岸版 0.21.3「街角咖啡馆」只保留人生模式。** 单身开局或直接续玩。旧家庭档和备份留在本机，没有选模式或换档入口。不要在后续版本重新加回。画面优先，走路时只显示左上角的时间菜单、半透明摇杆和至多一个附近动作。

[版本路线图](ROADMAP.md) · [玩法与实渲截图](README.md) · [扩展接口](EXTENSIONS.md) · [Gemini 协作](GEMINI.md)

## 0.21.3 安卓清晰度修复

0.21.2 在安卓 OpenGL ES 真机上出现过整条街失焦、界面文字仍清晰的情况。安卓散步镜头现在完全关闭景深，人物和餐桌近景先检查焦点附近的深度，异常时保留清晰画面。海岸子视口使用单采样和更高的绘制分辨率。其余场景和存档结构不变。

可视化回归用下文的桌面实渲命令，将脚本名换成 `tools/coast_focus_test.gd`，模拟深度全为 0、1、0.5 的情况。真机仍须在高清档检查咖啡馆招牌、人物眼睛和甜点，流畅档不经过景深着色器。

0.21.3 已在安卓 OpenGL ES 3.2、Adreno 840 上覆盖安装，启动前核对 APK 和存档通过。高清档实机已检查街景、人物、餐桌和返回散步。截图留在本机 `output/coast_0213/phone{,_portrait,_brunch,_walk}.png`。桌面模拟深度异常的 21 项检查通过。修复同时调整了采样与对焦保护，尚未单独确认驱动端的具体失效环节。

## 当前画面和试玩

玩家选定咖啡馆的白天、雨夜、人物特写和桌面静物四张样片作为美术方向。保留微缩玩偶的比例、发束、脸颊、眼神和织物细节，街道以红瓦、绿篷、花木和暖灯为主。样片来自 Blender，见本机 `output/cafe_film/`。本版在 Godot 场景里实时渲染，桌面效果和操作见 [README](README.md)。后续对比请注明设备及渲染环境。

- 单人站在咖啡馆附近，轻点 Alex 或任一张窗前小桌可看特写。再次点屏幕或返回键退出，位置、镜头和操作恢复。近景不推进人生进度。
- 海岸角色沿用骨骼动作。小镇和店内采用独立的角色与材质处理。家庭体验屋保留旧资源。Ruby 只在原有家庭逻辑允许时出现。
- 调整造型后先在白天和雨夜检查脸部、领口、眨眼和遮挡，再测三档画质。桌面截图不能代替手机流畅度检查。

## 下一步

先看玩家试用反馈。按[路线图](ROADMAP.md)继续时，建议从 0.22「城市的秘密」第一条完整支线「全镇最短的一单」开始，复用车站、花店和居民对话，记住玩家的选择，隔天再相遇。测试自动续玩、过夜、从备份恢复、重复见面和奖励去重。支线、夜生活、新小游戏、恋爱、结婚、生育都仍是规划。自定义姓名、外貌、个人属性与职业目标也还没有加入开局。

后续家庭内容随人生进展开放。保留横屏触控、观景、中文辅助与日常英语。每阶段完成后更新文档，提交代码，再按用户要求覆盖安装到指定手机并展示。推送需要另有授权。

## 人生模式和旧版升级

- **启动**。沿用 0.21.0 的两个文件位置，自动找到已有的人生进度。若只有家庭档，原位保留，在空位开新人生。不可读取的文件不能当成空位，有有效人生备份时优先恢复。缺少可用人生档又无法安全新建时，暂停自动保存并提示重试。
- **第一天**。Alex 带着 500 美元独自走上海岸。点时间，再点「初到小镇」可以去面试、上班、买食物、找住处。可以换职业、闲逛、租房或免费住旅舍。当天完成英语交易会勾选购物建议，隔天不再显示首日入口。
- **海岸和小镇**。海岸从菜单找街坊、逛街、住宿、调画质或回小镇。小镇菜单按常用、生活、记录和出行分组，进店点「更多」展开操作。点菜单外可直接收起。散步中增加玩法优先复用附近动作和菜单。
- **兼容范围**。小镇保留五种职业、39 个委托、7 道菜、19 位居民、5 篇故事、四季天气、旅行和学习。六店购物用「今日购物清单」。家庭体验屋、Ruby 的成长与亲子活动保留底层实现和回归测试，不出现在当前玩家的开局中。

## 从哪里找代码

| 目标 | 入口 |
| --- | --- |
| 启动与存档 | `scripts/main.gd`、`scripts/life.gd`、`scripts/features/save_recovery.gd`、`life_path.gd`、`life_slots.gd`。保留旧主档文件名和 .bak，区分开局、伴侣、育儿、同行者 |
| 画面与操作 | `quiet_ui.gd`、`interface.gd`、`play.gd`、`coast_ui.gd`、`coast.gd`。海岸和小镇共用时间菜单按钮、摇杆和情境操作样式 |
| 人物与镜头 | `coast_motion.gd`、`coast_stage.gd`、`coast_garden.gd`、`coast_closeup.gd`、`town_art.gd`，资源生成和测试见 [扩展约定](EXTENSIONS.md) |
| 第一天 | `first_day.gd`、`Life.quest()`、`career_progress.gd`、`venues.gd`。新场所和活动使用注册接口，成功交易才发出 `english_purchase` |
| 街道与家庭 | `coast*.gd` 负责海岸、街坊、动作和家务，`town_life.gd` 负责小镇日程。亲子资格用 `sim.has_child()`，同行用 `sim.with_ruby()` |
| 学习 | `learning*.gd`、`trade*.gd`、`conversation.gd`。个人题目保留原编号，英文对话只生成草稿，付款需在对应店内确认 |
| 支线 | `stories.gd`、`story_book.gd`、`coast_events.gd`、`extensions.gd`。原场所、人物、表达和故事 ID 保持稳定 |

## 运行、测试和安装

在现有项目根目录工作，先看 `git status -sb`。使用 Godot 4.5.1，Mac 可双击 [试玩海岸大道.command](试玩海岸大道.command)。默认工程为常规版 0.16.1。海岸版包名 `com.ubes.maplebay.coast`，版本 0.21.3，versionCode 26，和常规版分开存档。

```sh
export GODOT="${GODOT:-godot}"
"$GODOT" --headless --audio-driver Dummy --import
for suite in life_path_test first_day_test coast_solo_test town_solo_test trade_solo_test terrace_test coast_test coast_home_test coast_town_test trade_test; do
  "$GODOT" --headless --audio-driver Dummy --quit-after 500 -s "tools/$suite.gd" -- --smoke --coast || break
done
"$GODOT" --disable-render-loop --fixed-fps 30 --resolution 1560x720 --rendering-method gl_compatibility --audio-driver Dummy --quit-after 500 -s tools/terrace_test.gd -- --smoke --coast --visual
"$GODOT" -- --coast
```

- 0.21.2 的 61 组回归通过。1280×640 和 1560×720 两种尺寸的桌面实渲均通过街景 37 项、首日 88 项检查。桌面运行 `terrace_test.gd` 和 `first_day_test.gd` 并加上 `--visual` 可分别在 `output/coast_0213/` 和 `output/coast_0212/game/` 留下街景和首日截图。自动渲染关闭时，测试应在每次新建海岸后至少渲染一帧再卸载，避免重建场景时产生 GL 纹理释放提示。
- 0.21.2 已验证 APK 签名与内容。从成品包提取游戏资源后，首日 76 项、街景 26 项、九个旧版本的升级样例和双档恢复检查通过。使用同一台 Mac 和同一视口重拍，白天、雨夜、Alex、茶桌四张 PNG 与源码运行结果逐字节一致。这项检查不覆盖安卓硬件性能。
- 首日测试包括直接开局、菜单、面试、上班、购物、过夜、重启、旧档保护和错误恢复。用 0.16.0、0.16.1、0.17.0、0.17.1、0.18.0、0.19.0、0.20.0、0.21.0、0.21.1 的游戏资源生成隔离样例，核对升级后的人生进度和原家庭档、备份。实渲截图区分桌面与手机。
- 构建用 `./build.sh --coast`，核验用 `./build.sh --verify-coast`。对齐构建脚本、海岸导出预设、原生版本、APK 校验、试玩和安装脚本。已授权的本机升级用 [安装海岸版.command](安装海岸版.command)，检查设备、备份现有存档、备用档和旧选择记录、覆盖安装、开游戏前核对存档和 APK。原 [安装枫叶湾.command](安装枫叶湾.command) 只用于常规版。
- 可用 `./Gemini开发枫叶湾.command --check` 查看当次可用性，按独立文件分工和回归。不要将真实进度、设备标识、凭据或个人信息交给模型或提交到仓库。
