# 《枫叶湾》新会话交接

**当前为海岸版 0.20.0。下一步建议做 0.21.0「人生的起点」。** 目前打开游戏仍然是 Alex 和女儿 Ruby 在海岸牵手散步。单身、恋爱、结婚、生育、新支线和新小游戏都还没有写入游戏。

## 新窗口可以直接这样开始

> 继续开发《枫叶湾》。先读 HANDOFF.md 和 ROADMAP.md，按需读其他文档。在现有目录做 0.21.0 第一阶段，打通新档单身开局、独立生活第一天和旧家庭档回归。多让 Gemini 做独立模块和测试。简短汇报，给我看 Godot 桌面实渲截图，先不要安装到手机。

## 产品方向

让玩家先为自己生活，再自由决定何时恋爱、结婚和养育孩子。职业发展、生活体验与英语学习从第一天开始。保留直接进入家庭生活的玩法，方便亲子共玩。小镇里安排有后续的原创支线与可反复玩的小游戏。具体拆分与故事草案见 [路线图](ROADMAP.md)，先做单身第一天，后续版本安排可调整。

画面延续海岸版较写实的光照、材质与人物表现。尽量把选择放进人物和场景里，避免常驻大面板。重视横屏触控、镜头、遮挡与手机性能。日常英语让玩家可以听、选、输入或尝试自己说，保留亲子英语和中文辅助。

## 0.21 第一阶段建议验收

- [ ] **开局与兼容**。只有真正的新档选择「人生模式」或「家庭模式」。新人生档单身开局，新家庭档保留当前体验。旧档没有人生字段一律沿用家庭玩法，检查主档和备用档。读档失败时保护原文件，避免误当新档保存。已有进度不能因升级或切换模式被清空。
- [ ] **独自走完第一天**。以现有 Alex 和 500 美元起步，从海岸回到小镇，面试并上一班，去超市或面包房用英语购物，租房或在旅舍休息，过夜再读档。把这条路线做成可选建议，允许中途闲逛、换工作或改走其他路线。
- [ ] **单身场景一致**。走路和转镜头时不牵着空气，过街、家务、商店、地图、任务建议、手机和对话里不出现主角已有孩子的设定。保留六店交易和成人学习入口。亲子专属任务按阶段开放，单身时提供个人选项，例如把「Ruby 的心愿」替换成「今日购物清单」。
- [ ] **家庭模式回归**。牵手、回家、亲子购物和成长之路照常可用。核对现金、工作、房租、背包、好感、英语足迹、复习日程和孩子成长记录。重启后不重复选择开局、不重复发奖。
- [ ] **后续空间**。第一天跑通后再扩展姓名、外貌、个人属性和职业目标。区分伴侣状态、是否育儿、当前同行者，避免将它们都绑在同一个开关上。后续支线、小游戏通过场所与事件接口接入。

## 找代码时从这里开始

| 目标 | 文件与注意点 |
| --- | --- |
| 存档 | `scripts/life.gd` 的 `_init`、`valid`、`extension_state`、`save`、`quest`。建议新增独立的 `extensions.life_path`，仅为设计提案。当前先读主档再尝试 .bak，不能仅凭扩展字段缺失判断新档 |
| 启动 | `scripts/main.gd` 的 `_ready` 创建模拟器并打开海岸。`scripts/extensions.gd` 注册功能，`scripts/venues.gd` 处理入口和事件。先分清新档、有效旧档和读档异常，再进入对应场景 |
| 人物与家庭 | `scripts/features/coast_motion.gd` 有 `family[1]` 和牵手逻辑。核对 `coast.gd`、`coast_ui.gd`、`coast_home*.gd`、`coast_town*.gd`、`coast_junction.gd`。海岸的体验屋目前与小镇租约独立 |
| 职业与剧情 | 先查看 `scripts/features/careers.gd`、`stories.gd`、`town_life.gd`、`coast_events.gd`。已有五种职业及晋升、六篇分支故事、39 个小镇任务、街坊与交通，可复用 |
| 英语与成长 | `scripts/features/learning.gd`、`conversation.gd`、`trade*.gd`、`ruby*.gd` 和 `growth_book.gd`。保留已有场所、人物、表达、故事 ID。只在对应店铺由玩家确认交易，模型对话不直接修改钱包或背包 |

## 运行和验证

仓库 [kreviazuk/rulong](https://github.com/kreviazuk/rulong) 的主分支为 `main`。在现有 Godot 4.5.1 项目根目录运行，先用 `git status -sb` 查看已有修改。无需另建工作树。Mac 可以双击 [试玩海岸大道.command](试玩海岸大道.command)。终端示例使用 PATH 中的 Godot，也可将 GODOT 设为本机 4.5.1 可执行文件。

```sh
export GODOT="${GODOT:-godot}"
"$GODOT" --version
"$GODOT" --headless --audio-driver Dummy --import
"$GODOT" -- --coast
```

以下是现有的隔离回归测试。0.21 要补充新档、旧档、备用档、独自出行和家庭回归用例。截图用实际 Godot 视口，标明桌面或手机来源。

```sh
for suite in coast_test coast_home_test coast_town_test trade_test; do
  "$GODOT" --headless --audio-driver Dummy --quit-after 500 -s "tools/$suite.gd" -- --smoke --coast || break
done
```

- 0.20.0 基线构建通过 55 组测试，两个桌面横屏尺寸的购物流程各通过 337 项检查。0.16.0 至 0.19.0 六版资源生成的隔离样例存档均通过新版读写，未迁移真实手机存档。
- 海岸版 `com.ubes.maplebay.coast` 为 0.20.0，versionCode 22。已在三星手机安装并核对 APK，和原版 0.16.0 分开保存。尚未验证真机帧率、触控手感和麦克风。常规版源码版本仍为 0.16.1，打开默认工程不会自动进入海岸。
- 海岸构建用 `./build.sh --coast`，核验用 `./build.sh --verify-coast`。需要升级版本时对齐 `build.sh`、`export_presets.cfg` 海岸预设、`native/build.gradle`、`native/check_apk.py` 与试玩脚本。签名和包名需保持兼容。根目录的安装脚本仅用于常规版。
- [README.md](README.md) 有现有玩法与构建依赖，[EXTENSIONS.md](EXTENSIONS.md) 有各模块详细约定。公开仓库不包含 APK、模型下载缓存、签名密钥、设备配置、私人进度或本机日志。

## Gemini 协作

本机可用 [Gemini开发枫叶湾.command](Gemini开发枫叶湾.command) 与 `agy`。先用 `./Gemini开发枫叶湾.command --check` 确认当时的登录与额度，按 [GEMINI.md](GEMINI.md) 分配任务。建议分别交给 Gemini 做人生状态及单测、单人动作与场景、购物文案及练习变体、兼容性用例。先约定字段与每人负责的文件，主开发者统一接线、审查、测试和打包。不要依赖旧会话的额度、进程或本机临时脚本。
