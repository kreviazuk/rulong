# 《枫叶湾》场景扩展约定 · 0.35.0

开发新版本先读[新会话交接](HANDOFF.md)和[版本路线图](ROADMAP.md)。海岸版 0.31.0 的变更见[灯港乐园](#灯港乐园)和[安卓海岸版离线模型](#安卓海岸版离线模型)。早期版本章节保留当时的接口和构建方式。

给现有地点加任务，先看 `data/errands.json`。加一次亲子出行，先看 `data/outings.json`。需要新交互时，优先给现有场所、手机或事件注册回调。保留已发布的场所编号、内容 ID 和玩家进度。

## 连续世界地图

- 海岸散步时点时钟里的「小镇地图」。从同一张图上可看见灯塔岛、花灯桥、灯港乐园、彩带栈桥、海岸大道和南港的三条引桥。单指拖动，双指缩放。鼠标可拖动和滚轮缩放，键盘支持加减键、Home 定位和 0 回全图。红点是当前位置，侧栏用直线距离，自动步行仍会沿路过街、过桥。
- 人生模式有中心城区 19 处、枫林 1 处、白沙滩与海岛 6 处、云峰与金字塔 2 处、灯港乐园 8 处、街区与活动 8 处、南港栈桥 9 处。区域只调整地图视野，选地点才启动带路。右侧地点列表可以滑动或翻页。灯港保留最佳成绩和护照印章，地图顶部保留进行中的任务。旧存档沿用原有目的地编号。
- [地图入口](scripts/features/coast_bay_map.gd)管理地图和可点击目标。[底图](scripts/features/atlas/terrain.gd)和[投影](scripts/features/atlas/camera.gd)共用街景的 X/Z 米制坐标。扩充地点时在[目录](scripts/features/atlas/directory.gd)引用实际门口或码头坐标。缩放时[标注](scripts/features/atlas/markers.gd)会避让，未显示的地点仍能在目录找到。新地点需同步核对步行路网和可用条件。
- Godot 4.5.1 可运行 `--headless --audio-driver Dummy --path . --script res://tools/coast_atlas_test.gd -- --smoke --coast` 检查投影、双语、尺寸切换、触摸和鼠标输入。用相同参数运行 `coast_guide_test.gd`、`coast_harbor_test.gd`、`quay_hall_test.gd`、`coast_wilds_test.gd` 复测入口与实际带路。

## 白沙滩和枫林

- 从海岸大道大地图选「游泳区」「水下搜寻站」「枫林 · 松溪马厩」，只步行带路，不在抵达时切换场景。原 33 个编号不变。白沙滩北侧两对旗帜标出入水口，向外走会从涉水过渡到游泳，停下后踩水。浮标外仍为边界。水中使用导航会先游回沙滩，家庭散步和送学也先上岸会合。在水里存档会保留岸上恢复点。
- 海洋方向三星或相应项目当日体验资格可驾驶救援艇、启动水下机器人。东边岸站和黄色浮台复用原机器人视角。按西礁线索打捞电台并带回，离开报告页后，当天从西侧开艇可看到红船的实时方位和距离。没有电台时按大致方向观察船上两盏灯。靠近红船松开摇杆，降到 1.6 米每秒以内再挂拖绳。用半程摇杆缓缓返港，急转或拉力持续过大会断绳。回到泊位慢速交接。灯港原快艇任务保留，两地救援共享每日首奖及灯塔后续。
- 车站北路通往松溪马厩，骑马或步行均可探索。上马后到岔路向任一方向出发，穿过两座桥、加速起跳跨过两处倒木，按顺序经过八处地标再回岔路。完整一圈才记录日记和马场当日首奖。可沿途下马再上马，马厩也可重新唤马。最快圈速只在本次场景保留。原马场的计时骑马增加五处金旗，漏旗每处加两秒，练习与自由骑行不受影响。
- 立体拼句按本课和错词生成任务，抽象词使用可操作的词卡。配音排练保留示范，正式挑战用输入或离线语音完成。节奏连点会丢拍。汤和炖菜要控沸搅拌，蛋糕与饼干要调温出炉。蛋糕首单解锁和三单最高总分写入可选的 `extensions.patisserie`。餐车每日轮换热卖品和客人需求，备货可参考预计销量，保留原价与街坊小费。
- 回归用 Godot 4.5.1 启动 `--headless --audio-driver Dummy --path . --script res://tools/coast_wilds_test.gd -- --smoke --coast`，末尾加 `--tablet` 走另一条不依赖电台的路线。另有 `swim_test`、`forest_test`、`coast_guide_test`、`coast_walk_test`、`coast_school_test`、`coast_position_test`。无窗口测试覆盖操作、碰撞、跟随、导航和结算，发布前仍需在实机核对水面、树冠遮挡、手势与帧率。

## 证照与街坊故事

- [证照夹](scripts/features/passport/book.gd)按八个方向记录星章。仅在驾驶、观光巴士、轮胎工坊、游艇、游轮、守夜、救援、水下机器人和飞行开始操作时检查资格。课程旧进度仍然计入星章。考试单独写入 `extensions.bay_passport.certified`，错词进入对应课程，不写已掌握词或发学习奖金。复习清掉错词每天最多领一张体验券，最多存三张。使用后只对所选项目当日有效。
- 专项活动按本次完成记录结算每日首奖。灯塔与救援在同笔结算内更新 [守夜与救援](scripts/features/harbor/dispatch.gd) 的 `extensions.harbor_dispatch`。值守后成功拖船，次日开始可在日落餐厅营业时免费聚餐一次。即使当天已经领过救援奖，再次完成拖船仍可推进故事。
- [南港夜市](scripts/features/breakwater/story.gd)把三次选择、结案日和回访日保存在 `extensions.breakwater`。结案后每单实际交付的小费按四个结局分别为 $3、$3、$2、$4，与餐车收据一同结算。两条故事按实际日期生成次日的《海湾报》和后续剪报，无需定时任务。旧档缺少这些扩展字段时可照常读档。
- 用 Godot 4.5.1 和隔离存档运行 `--headless --path . --script res://tools/breakwater_test.gd -- --smoke --coast`，追加 `--tablet` 检查平板布局。其余入口为 `bay_certification_test.gd`、`bay_licenses_test.gd`、`activity_rewards_test.gd`、`pier_receipt_test.gd` 和 `harbor_dispatch_test.gd`，均位于 `tools/`。

## 原地续玩

- 0.34.1 在人生档的 `extensions.coast_position` 里保存可选的 `street`、`lens`、`home`、`home_lens` 和驾驶标记。姿态为地图 X、Z 和弧度朝向，镜头为水平角、俯仰角和距离。旧版存档缺少这些字段时保留起点。位置异常只忽略对应字段，不使整份存档失效。
- [主场景](scripts/main.gd)在海岸人生档挂载后监听 `Life.saving`。写盘前读取最新姿态，写入即将序列化的 `sim.s`，兼容室内、庭院等先保存候选副本再提交的流程。游戏时钟暂停时也随现有四秒自动存档检查位置。后台、失焦、关闭和手动保存沿用原存档及备份流程。
- [位置恢复](scripts/features/coast_position.gd)只在首次进入地图时执行。公寓先核对租约或产权、家具和通往入口的路径，出门时再校验街道锚点。室外等待道路和障碍物加载完毕后再校验站位。独立活动使用宿主保留的位置，不记录临时场景坐标、导航或支付状态。
- 用隔离目录运行 `tools/coast_position_test.gd -- --smoke --coast`。加 `--visual` 可以检查灯港和公寓画面。跨夜后从床旁继续到厨房的操作见 [生活回归](tools/coast_life_day_test.gd)。

## 山海假日

- [入口目录](scripts/features/bay34/holiday.gd)只分派操作，保留原门口、营业时间和机票资格。编辑目录时同步 [双语标题](data/zh/ui.json) 和 [图标顺序](assets/coast/bay34/holidays.svg)。[出行](scripts/features/bay34/outings.gd)分别由海岸及万家灯火持有，不能跨宿主共享正在运行的视口。
- [工作台](scripts/features/bay34/workshop.gd)和[洗护、侦探与寻物](scripts/features/bay34/quest.gd)在游戏根节点接入。当前活动优先接收返回、指针和绘制。窗口失焦与应用暂停分开计数。退出后恢复原页面和输入。
- [持久化](scripts/features/bay34/save.gd)统一校验五个可选键，写入时保留同一份灯火字典，存档失败回滚。样盆不能入档，餐车仅接受核对后的净额，已收但可退的货款不作进货本金。寻物沿用原词库判分接口，不能再发一份奖励。详见[集成与升级测试](docs/parallel/bay34/results/集成.md)。

## 更多玩法

- [十个入口](scripts/features/bay33/more.gd) 由海岸正式人生模式打开。19 号机场和 16 号白沙滩沿用步行导航，抵达前可取消。修改 [运输入口](scripts/features/bay33/transport.gd) 或 [运动租借点](scripts/features/bay33/watersports/rental.gd) 时保留地点判定、旧动作、双重挂起和退出时的街景恢复。
- [活动桌](scripts/features/lights/lights.gd) 共用机票、车库和家庭生活的原始数据。[房间和林间骑行](scripts/features/lights/life33.gd) 复用页面栈。装修表面由 `bay33_interior` 管理。家具坐标、朝向、烹饪队列和结算仍由旧房屋及家庭系统管理。
- [邻里与相册](scripts/features/bay33/social.gd) 只绑定当前人物与当前存档。换代清除 `bay33_visitors` 和 `bay33_dialogue`，保留随相册的 `bay33_journal`。新键均在 [Book.EXTRA](scripts/features/lights/book.gd) 注册。旧照片与新图注同时更新，写盘失败须回滚。
- 英文教学提示和可选译文见 [bay33.json](data/zh/bay33.json)。本机字库生成包括各活动翻译资源。正式入口、旧存档和导出复验见 [0.33 集成报告](docs/parallel/bay33/results/集成.md)。

## 海湾生活

- [集成报告](docs/parallel/bay32/results/集成.md)记录正式接线。独立试玩位于 `tools/bay32/<代号>/`，它们自行创建挂载点。生产入口和 `tools/bay32/*_test.gd` 由 `coast.gd` 挂载 `outdoors.gd`、`companions.gd`。重建画质或卸载街景时，先释放这两个对象，再卸载居民和舞台。
- `primary(g)` 提供原交互，供背景角色避让。屏幕、键盘和手柄使用 `action_info(g)` 或 `action(g)` 选一个动作，执行时复核。住址、宠物和路人各自使用命令前缀。街景模块不要在 `nearby` 内反调综合仲裁。
- 灯港保留原编号和护照。航行通过 `lights/harbor.gd` 和 `lights/book.gd` 校验及写入 `extensions.lights.bay32_liner` 与 `bay32_yacht`。未出航的旧档无需预填。庭院由建房与家庭生活调用，沿用已有房产和家庭记录。
- 新增本地化活动资源需同步 `art/font.py`、`export_presets.cfg`、`native/check_apk.py`。庭院两张中文 JSON 表需要显式导出。低动态偏好保存在海岸画质配置中，不写入人生存档。
- 运行 `./build.sh --coast`，再执行 `./build.sh --verify-coast`。四组正式接线测试是 `tools/coast_bay32_test.gd` 及 `tools/bay32/` 下的 `outdoors_test.gd`、`activities_test.gd`、`companions_test.gd`。使用独立用户目录、静音驱动和 `-- --smoke --coast` 参数。

## 海岸远景

- `CoastStage` 在 `seafront()` 后创建 `CoastHorizon`。五片静态地貌、三组共享网格的风机叶片和一组钟楼指针均为纯显示对象。不要把它们注册到步行地形、车辆道路、景点、寻路、相机遮挡或存档。街机厅东侧的临水栏杆在 `coast_district.gd`，它和移至后排的装饰屋都在步行网格之外。
- 在项目根目录执行 `python3 -B tools/coast_study/make_horizon.py`，生成 `assets/coast/mesh/vista_*.glb`。脚本逐三角形检查退化面、活动边界和主镜头远裁剪。改动 `horizon_south.ROTORS` 或 `horizon_east._clock` 的位置或缩放时，同步修改 `coast_horizon.gd` 的叶片中心和表盘轴心。烘焙后用 Godot 4.5.1 重新导入。
- `vista.gdshader` 用顶点色计算光照和雾，`ffcd73`、`ffe7a6`、`ff6045` 分别供暖灯、窗灯和航标使用。停电关闭发光。风机由顶点着色器旋转，六根指针每游戏分钟最多更新一次。远山使用第 3 层，排除在倒影视口之外。街景主镜头远裁剪为 760 米，景深滤镜从相机读取近远平面。
- 用隔离的用户目录运行 `godot --headless --audio-driver Dummy -s tools/coast_horizon_test.gd -- --smoke --coast`。实渲时去掉 `--headless`，在 `-s` 前加 `--rendering-method gl_compatibility --disable-render-loop --fixed-fps 30 --resolution 1544x696`，在末尾加 `--visual`。截图按窗口尺寸写入隔离目录的 `$HOME/coast_horizon/`。再用 1024×768 复测。

## 中英文界面

`scripts/features/language.gd` 负责显示和偏好。游戏逻辑继续使用原始文本、固定 ID 和命令。菜单用 `g.txt`、`g.button`，英语题目、例句、用户输入用 `g.raw_txt`，原文按钮最后传 `true`。需要提前量宽或断行时，先用 `g.language.display`，再绘制已处理的文字。节庆和小镇生活面板通过画布共享语言对象。灯港同名短词按场馆上下文匹配。

- `data/zh/base.json` 保留项目早期中文版本（`b9b1846`）的对应文案。`lights.json` 和 `quay.json` 用于小镇生活和灯港，`ui.json` 补充通用文案和动态模板。占位符顺序与格式须一致。缺少译文时保留原文。
- `phrases.json` 以完整英文句子查提示，涵盖 5,000 组练习和 500 组情景对话。单人模式去称呼或替换主语后也要补齐。`own-` 导入句沿用本人填写的提示。`clues.json` 按单词乐园的固定编号查找，`lookup.json` 与英文词典键集一致。
- 新增汉字后运行 `python3 -B art/font.py` 和 `python3 -B tools/check_language.py`，再执行 `tools/check_english.py`。Godot 使用 `-s tools/coast_language_test.gd -- --smoke --coast` 测双向切换。给 `quay_integration_test.gd`、`word_park_test.gd` 加 `--smoke --coast --zh` 测中文。测试只用临时偏好，安装包校验逐一比对七份词表。

## 灯港乐园

从时钟打开 **Town Map → Lantern Quay**，放大到灯港，点选站牌后步行到门口。原有地点沿用 0～24，灯港使用 25～32。[地形和门口](scripts/features/coast_quay.gd)的 `NAMES`、`GOALS`、`nearby()` 共用同一顺序。两桥连通岸边和灯塔岛。`coast_guide.gd` 在街景创建后调用 `bind_district`，导航与 `world_places.gd` 问路都用这份坐标。新增编号用于室外导航和场馆入口，不能作为旧房间、山地或商店数组的下标。

| 地图站点 | 正式入口 | 读写位置 |
| --- | --- | --- |
| 25～27 | Ring Toss、Star Catch、Harbor Dash | `quay` 下的 `rings`、`stars`、`dash` |
| 28～30 | Pin Break、Pier Hoops、Mole Meadow | 旧 `lanes` 的下标 0～2，保留保龄球同伴奖励和联赛结算 |
| 31 | Sky Wheel | `quay.wheel` |
| 32 | Lantern Hall 内选择 Aquarium、Glass Studio、Bay Radio、Photo Gallery | `quay` 下的 `aquarium`、`glass`、`radio`、`photos` 分别记分 |

### 场馆与退出

- `lights/lights.gd` 的 `from_quay(g,id)` 复核人生模式、步行状态和当前门口，暂停街景渲染后打开一个 `Desk`。旧街机沿用 `lights/lanes.gd`。其余入口由 [Hall](scripts/features/quay/hall.gd) 按固定代号从 `res://scripts/features/quay/` 加载同名脚本，馆内只列出可加载的四项活动。测试替身放在 `tools/quay_fixture/`。
- 游戏继承 `RefCounted`，可无参创建，初始 `done=false`，`score` 为非负整数。提供 `mount(h,g)`、`draw(h)`、`tick(h,dt)`、`input(h,kind,p)`、`restart()`、`release()`。触点坐标相对顶栏下的 1000×450 游戏区。收到 `cancel` 需清除按压或拖动。暂停时停止推进，重开时清除上局临时状态。
- 完赛时先确定 `score` 再设 `done=true`。由 Hall 切到结果页后统一调用 `Passport.record`，游戏脚本不自行写档。切换场馆或退出时释放视口和信号连接。馆内项目先退回大厅，离开建筑后恢复原门口位置和镜头。

### 游园护照与升级

`lights/book.gd` 通过 `EXTRA.quay` 校验人生档的 `extensions.lights.quay`。旧档可缺省，也允许空字典。最多八个固定代号，每项仅含整数 `best`（0～999999）与 `plays`（1～999999）。首次完赛即盖章，零分也有效。后续取最高分，次数封顶，暂停、重开和中途退出不结算。镜头、触点和局内进度不入档。换代保留护照和旧街机记录。

[Passport.station(s,id)](scripts/features/quay/passport.gd) 只读进度，返回 `best`、`plays`、`stamps`、`total`。32 号馆取四项中的最高分与合计次数，地图右侧的灯港目录显示最高分和集章进度。旧街机从 `extensions.lights.lanes` 读成绩，按各项完赛次数判定印章。八站共 11 枚印章，无需再保存总数。

- 使用隔离用户目录，运行 `godot --headless --audio-driver Dummy -s tools/quay_integration_test.gd -- --smoke --coast` 检查正式场馆、两桥、结算及原地返回。`tools/quay_hall_test.gd` 单独覆盖替身和异常入口。
- [升级测试](tools/quay_upgrade_test.gd)使用同一个临时用户目录和三个独立进程。分别导入 0.30.0（`93c4959`）与当前工程的资源，用 `--path` 指定工程，用 `-s` 指定当前测试脚本的绝对路径。先在旧版传入 `-- --smoke --coast seed 34002` 生成模拟家庭档和人生档，再在新版将 `seed` 依次换成 `upgrade` 和 `cold`。每轮另选未用过的数字编号。末步会故意损坏模拟人生档的主备文件，验证主档损坏时从备份恢复，主备均损坏时禁止覆盖，家庭档和选择器逐字节不变。

## 开车去海边

- `lights/lights.gd` 的菜单直开与嵌套页面统一在 `Desk.open` 后探测 `mount(desk,g)`，返回时执行 `release()`，整页关闭还要释放上层页面。游乐节在重开、换局、退出时清理自己的场景。菜单和 HUD 沿用原交互坐标。
- `lights/live_stage.gd` 维护独立 SubViewport。按场景键创建静态批次，操作时只更新变化的网格、姿态和镜头。沿用原命中判定。改相机时用投影检查对比触点和模型位置，尤其注意正俯视时的左右方向。`build_stage.gd` 复用家庭住宅模型和原来的 9×6 网格，拖动预览只替换内存中的行。
- [街道与赛道](COAST_MOTORS.md)沿用 `extensions.lights.drive` 的六个字段。镜头、车位、影子车、临时摇杆与视口不入档。[旅行与度假村](DESTINATIONS.md)沿用行程和入住账本。`islet.use` 可缺省，记录六个设施类型最近一次体验的日期。
- [通学和家庭料理](SCHOOL.md)使用 `extensions.lights.school` 按孩子保存当日准备、带路和最近十二条记录。换代时归档。厨房的 `watched` 只附在当前任务上。公寓 `market_pantry.gd` 的摆盘预览不扣料，仍由旧的做饭流程结算。
- `lights/town_memory.gd` 内 12 个话题 ID 保持顺序不变。可选 `extensions.lights.phone.shared` 按联系人字符串 ID 存放最近的 `[day, subject]`。分享时再次核对经历、当日限额与时间。换代清理个人消息，家庭相册和已付款订单保留。家庭共同记录用 We 叙述。
- 新增回归见 `build.sh` 中从 `lights_destinations_test` 到 `market_kitchen_stage_test` 的 21 项。桌面实渲使用隔离目录和静音驱动。手动推进渲染时，先等新街景画完再切换室内，避免同一帧创建和销毁天空贴图。

## 街坊新鲜事

`scripts/features/lights/book.gd` 中的 `CITY` 登记本批十二项。新增模块沿用 Desk 的 1000×450 操作区、`extensions.lights` 字典与 `valid(d,s)`，旧档可缺字段，每项接受空字典。顺序对应 `city.gd` 的图标与提示。旧菜单和 25 处地点编号保持不变。

- `gazette` 与真实街坊档案相连。`bulletin.gd` 构建事件指示牌和公园设施，导航的 `news:` 用独立碰头点，避开菜地、约会和门口。`coast_stage.gd` 在恢复供电时重算夜灯，画质预览不改变停电状态。
- `phone` 只记录联系人编号、日期与选项。世界对话通过 NPC 编号加一读取当事人回复。照片复用散步明信片的 JPEG 校验，最多十张，满额需确认。换代后清空当事人的消息与动态，保留订单与照片。`chapters`、`letters` 随本代进入历史。
- `metro` 保存通票日期、乘车次数和最近一站。大厅与放映厅使用独立 SubViewport，进入子页暂停前景之外的大厅，返回时恢复。影院仍以 `cinema.active` 为已付款依据，重启不重扣。面包与咖啡写入原背包。
- `league` 在 `lanes`、`pool_book`、`dart_record` 和 `festival` 的卡丁车结算中按本局成绩入账。年度成绩、`drive`、`ranch`、`marina`、`craft`、`parcels` 和 `trips` 随家庭保留。新记录不回填旧赛季。
- 入口集成测试用 `tools/coast_bay29_test.gd -- --smoke --coast`。桌面实渲追加 `--visual`，平板追加 `--tablet`。使用独立测试档，角色和视口不进存档。各单项测试登记于 `build.sh`。

## 陪你长大与海湾娱乐

新目录由 `lights/explore.gd` 绘制，六项均在 `lights/book.gd` 的 `EXPLORE` 中登记，沿用 `Desk` 的 1000×450 内容区。使用 `start`、`draw`、`tick`、`input`、`back` 和静态 `valid(data,s)`。退出子页时先由模块处理返回。街机从大厅进入时回大厅，失焦暂停。周末邀请通过 `Walk.begin` 与已有的 `depart` 路径进入海岸。

进度都在 `extensions.lights` 下，缺省或空字典兼容旧档。交接时，`ties`、`childhood` 和 `cinema` 随上一代记入 `memories.lights`。子女沿用姓名标识和出生日期。已购电影票写入 active，选结局后转入最近 12 条票根。家庭共用 `lanes` 纪录、`cases` 案卷和 `islet` 度假村。两案编号固定，按证物位图、时间线、结局日期与来信状态验证。岛上保留最近 16 笔收入和过往合计，已入住客房当天不能移走。

新增回归为 `lights_ties_test`、`lights_childhood_test`、`lights_lanes_test`、`lights_outings_test`、`lights_islet_test`、`coast_bay28_test`。均已加入海岸构建。最后一组可用 `-- --smoke --coast --visual` 输出横屏图，另加 `--tablet` 区分目录。用隔离用户目录运行，安卓端另测触控、暂停和发热。

## 小店与家业

[试玩流程和桌面实渲图](SHORE_LIFE.md)。五个新入口通过 `Book.SHORE` 注册，显示顺序与登记顺序相同。各模块在 `extensions.lights` 下使用可选字典，旧档可缺省。保持原有八张图卡顺序和生活目录命令。

- `pets` 用 `nest` 保存一只幼崽的成年宠物种类、伙伴、开始日、毯子、名字、亲密度和训练记录。与原住宅共用猫狗和每日照料，`hearth_3d_family.gd` 显示跟随的幼崽。确认送养后清空当前记录，`album` 保留最近六次。
- `forecast` 保存五种天气最后结算日和最佳成绩，以及接雨开关与最近浇水日。`Climate.at_time` 为实际天气，`weather_light` 复用海岸的降水实例。`Life.advance` 同时检查跨过的降雨时段，`sleep_at` 检查新一天。预报预览不改变时间。街头 `sky_watch` 的取景圈和未完成尝试仅保留在场景中。
- `shopfront` 使用 `business.stores` 的店铺编号字符串。主商品、职员、广告、累计收益、营业日和装饰颜色沿用原店铺。三种新货品、货架、招牌、当日人数和最近八笔交易单独存。顾客按日期、店铺和接待序号确定。使用 `slot_for` 比对货架编号，避免 JSON 数字类型影响查找。
- `moving` 保存搬家提议、三件家具的位置和十二次搬家记录。货车格位 0 至 11，旋转时加 12，未装为 -1。先检查居民预约、资金和当前住址再结算。`residents` 继续持有住处编号，串门按该编号布置。换日先跑原街坊日程，再处理搬家。关闭日程不积攒搬家任务。
- `bequest` 的储蓄来自钱包，手动操作和按上一日收入自动存款都不增加总额。继承前按当前继承人和其他孩子重算赠与，`daily_legacy.gd` 在候选存档上结算并归档。校验成功后同时切换银行余额和角色，写入失败一并回滚。后续应收保存在 `left` 和 `due`，过夜只支付一次，家业与住宅按原流程保留。

新增 `lights_pets_test`、`lights_forecast_test`、`lights_shopfront_test`、`lights_moving_test`、`lights_bequest_test` 和 `coast_shore_test`。最后一组用隔离目录和 `--smoke --coast`，从开店、搬家和观察天气一路走到成家、育宠、接班、冷重启和分期到账。桌面加 `--visual` 输出 `output/shore/`，加 `--tablet` 输出 `output/shore_tablet/`。

## 家族与社区

[试玩路线](COMMONS.md)有两个入口。`lights.gd` 负责从生活目录和住宅打开家庭页、切换跟随对象、交给海岸向导带路。四个可选存档区由 `scripts/features/lights/book.gd` 的 `EXTRA` 校验，均在 `extensions.lights` 下，缺省不要求补全。

- `roots` 沿用住宅成员键。首次打开时为已有家人建立资料，启用后从 `neighborhood_book.gd` 和 `kids.gd` 的出生流程调用 `Roots.welcome`。三项 `base` 和 `source` 在生成时确定，日常只改变 `now`、三项练习和最近六次选择等。居家练习与情境选择分别按日计次。接班时旧家谱归档，继承人资料转为 `me`，原住宅性格字段仍独立。
- `routines.people` 按成员保存十二个活动编号、最后时段及完成次数。前六项是工作日，后六项是周末。住宅的 `hearth_sim.gd` 和外出的 `living_town.gd` 共用游戏日与时段戳，每人每时段最多记一次，日志上限 24 条。离家活动不替主角操作，不发薪或扣库存。
- `tensions` 按伴侣编号和同住起始日区分家庭。住宅每分钟检查冲突，完成动作时检查承诺。过夜在原有关系结算后调用 `Tensions.overnight`，日志保留最近九条。换代清除上一户的作息与分歧。
- `commons` 使用地点编号 15、16、18，顺序与 `levels`、`design` 一致。每项工作保存三位街坊、三个愿望的位掩码、三份材料、手持篮子和开场状态。`carry` 为 -1 或两倍的摊位序号加选项号。`end` 为 0 进行中、1 免费、2 营业、3 已取消。以开场日判断每日上限。取消保留各处等级和最近一次完工的设计。`commons_stage.gd` 复用海岸寻路、街坊模型与碰撞区域，海滩交货点与约会区域重叠时，只有在可操作的摊位附近才优先显示集市按钮。玩家脚下出现摊位时，先将其移到摊前可站立的交货点。关闭海岸场景时释放临时道具和引用。勿将渲染对象写进存档。

`build.sh` 增加 `lights_roots_test`、`lights_routines_test`、`lights_tensions_test`、`lights_commons_test` 和 `coast_commons_test`。最后一组使用隔离目录和 `--smoke --coast`，覆盖实际入口、配送途中重启、摊位占位、约会区域重叠、三处开场和家人连续互动。桌面加 `--visual` 输出到 `output/commons/`，加 `--tablet` 区分平板比例。

## 一起过周末

[玩法和入口](OPEN_HOUSE.md)沿用海岸版单身开局，新增状态均按需创建。

- `lights.walk.route.relay` 的四项依次为带路人序号和主角、伴侣、孩子已经带路的厘米数。每项封顶 1200。只认同住伴侣和本次同行的孩子，原路线缺省由主角带路。`escort.gd` 临时把角色交给 `coast_motion.gd`，结束时恢复主角。首次结算沿用明信片的每日限制。住宅需求按钮通过 `hearth_sim.gd` 现有队列和寻路检查。
- `lights.residents.romance` 按较小街坊编号乘 100 再加较大编号保存双方经历。常伴关系切换时在 `residents.links` 与 `lights.circles` 间转移友情，保留每日干预和既有家庭限制。只有游戏内换日且街坊日程开启才推进自主恋情。
- `lights.calls` 保存上门或接待的日期、人物、截止时间、方向、三项活动完成位和 19 位收藏标记。沿用 `VisitBook.IDS` 的顺序。跨代只留 `album`。旧公寓、住宅和门口邀请共用 `Calls.begin`。已完成的活动写入 `visits.log` 与人物记忆。走动、选择和视角只在当前场景有效。来客寻路在一层深拷贝中封闭私门，不能改原户型。
- `workday.gd` 每班三轮，练习和未完成的局不进入发薪。正式班次复核日期和班次数后交给 `careers.finish`，共享原项目与晋升。保留原工作地点的玩法。
- `build_studio.gd` 修改当层草稿，校验楼梯、房门、人物和已有队列，应用时一并保存 `build.cells` 与 `hearth` 的朝向、升级和门锁。草稿和撤销记录只在编辑期间保留，不改家具编号。

新增 `lights_calls_test`、`lights_romance_test`、`lights_workday_test`、`lights_renovation_test` 和 `coast_openhouse_test`。最后一组继承隔离临时存档检查，使用 `--smoke --coast`。加 `--visual` 运行桌面实渲并输出到 `output/openhouse/`，加 `--tablet` 区分平板图。常规构建使用无窗口回归。

## 街坊和家人的邀请

[街头与住宅的双人互动](STREET_LIFE.md)在现有人生档按需增加以下记录。所有 ID 沿用原街坊、时间和场所编号。

- `extensions.lights.circles` 保存跨组友情。键为较小人物编号乘 100 再加较大编号的十进制字符串。原有九组继续使用 `residents.links` 的信任值。`living_town.gd` 在固定配对前检查次日聚会，在固定配对后运行 `circles.gd`，最后统一结算能量。用传入的时段判定行程，长时间跳转也要保持相同结果。
- `extensions.lights.sidewalk` 保存当前或上次项目及十处印章。每处保留最近一次信息和累计场次。`street_events.gd` 管理资格、地点、角色、开场和奖励。`street_page.gd` 与 `sidewalk.gd` 分别处理入口和当面互动。`coast_duo.gd` 只存临时站位和动作。导航使用两人的会合点，沿用步行网格、门口和剧情优先级。收款复用故事托管逻辑，错过活动不补发奖励。
- `extensions.lights.hearth.together` 保存住宅邀请和双方进度。重新进入住宅按当前户型寻路，保留玩家手动安排。过夜、交接家庭或出售房屋时清理邀请。街坊关系和印章保留。
- 海岸回归新增 `tools/lights_circles_test.gd`、`tools/coast_duo_test.gd`、`tools/lights_sidewalk_test.gd`、`tools/lights_together_test.gd`、`tools/coast_sidewalk_test.gd`。最后一组使用隔离测试档，在 `--smoke --coast` 后追加 `--visual` 获取桌面实渲。加 `--tablet` 另存平板比例截图。

## 小镇里的每一天

[十项试玩清单](LIFE_STORIES.md)对应 `scripts/features/lights/`。新增存档字段按需建立，分组通过 `book.gd` 的 `EXTRA` 校验。沿用原有角色、职业、住宅和家具编号。修改后一起复核 `daily_legacy.gd` 的代际交接与旧档读取。

- `extensions.lights.stories` 由 `living_town.gd` 管理。时间推进从 `life.gd` 进入，批量跳时和逐段推进要得出一致结果。邀请和地图行程共用街坊编号，散步履约由 `walk_book.gd` 接入。`turning_points.gd` 管理事件条件、费用和后续，`stories.gd` 展示。
- `extensions.lights.bonds` 由 `bonds.gd` 管理，`bonds_book.gd` 展示。约会、拜访和家务要复用同一处履约记录，区分承诺人和实际执行者。三维住宅的自主行动和手动排队见 `hearth_sim.gd`。
- `extensions.lights.vitality` 由 `vitality.gd` 管理。身体变化、职场项目和显示分别见 `vitality_body.gd`、`vitality_work.gd`、`vitality_ui.gd`。实际出勤和工资接入 `career_progress.gd`。
- `build_rooms.gd` 和 `build_workshop.gd` 复用住宅布局。检测楼梯、门、通路和人物位置后方可应用。预览和取消不能扣费。三维同步见 `hearth_stage.gd`、`hearth_art.gd`。
- 新增回归位于 `tools/` 下的 `lights_stories_test.gd`、`lights_bonds_test.gd`、`lights_vitality_test.gd`、`lights_architecture_test.gd` 和 `coast_stories_test.gd`。最后一组加 `--visual` 可验收桌面画面。

## 英文界面与原存档

- 游戏逻辑中的源文案继续使用英文。0.31.1 起中文界面由[独立词表](#中英文界面)提供。名称和地点可以显示短名。日程、奖励和切页应使用人物与地点编号或状态字段判断。Godot 项目名和存档目录仍为 Maple Bay，安卓包名不变。
- `cn`、`zh` 一类旧字段保留原有存档和数据结构。它们现在存放的是英文提示、短标签或开关。Word Park 的第四列 `CLUE` 记录类别与拼写线索。用户自行粘贴的材料保留原文。旧小孩姓名仍作房间和行动队列的键，`legacy_english.gd` 在显示时处理旧姓名和历史消息，访客回忆判重也会比较翻译后的标题。
- `data/lookup.json` 沿用原索引并增加常见缩写。英文释义包含改编自 Princeton WordNet 3.0 的词条，[许可和免责声明](assets/wordnet-license.txt)随包分发。场景对话和练习生成器分别为 `art/dialogues.py` 和 `tools/make_expressions.py`。
- 新增文案运行 `python3 -B tools/check_english.py`，检查脚本、内置数据和应用标签。旧档回归用 `tools/english_test.gd` 和 `tools/lights_visits_test.gd`，还要实际查看英文长标题和窄按钮。下方各版本的中文字段说明保留作旧数据参考。

## 万家灯火

- 海岸注册 `scripts/features/lights/lights.gd`，由人生档的 `screen/daily` 首页进入 `screen/lights`。已购地的玩家可从时间菜单用 `hearth_fast` 连续打开这两页并回家，当日散步入口优先。街头和公寓分别停绘对应视口，返回时恢复。社团调用 `festival.from_club`，经游乐节暂停或结算回到原社团，视口一直暂停到退出万家灯火。
- `lights/book.gd` 的 `MODULES` 按入口顺序注册八个永久键。各模块提供 `start(h)`、`tick(h, dt)`、`draw(h)`、`input(h, kind, p)` 和静态 `valid(d, s)`。`desk.gd` 复用游乐节绘图工具。标题栏高 50，内容坐标 1000 × 450。宿主一次接收一个触点，切后台时取消拖动和队列执行。
- `extensions.lights` 仅允许人生档使用。缺少记录表示尚未进入。每页持有自己的字典，修改完成后调用 `h.save()`。读档先由 `years.gd` 检查成长速度时间表，再检查模块。年龄只按变更后的时间段换算，过夜更新街坊通讯、清空未执行的行动。重新打开页面不会自动消费。
- 街坊日程读取原成年 ID、约会和访客。公寓与造家访客互斥。额外住宅由 `build` 记录，床铺过夜走 `sleep_at(4)`。家庭和首胎仍用 `neighborhood.family`，其余子女进 `kids`。交接时先在候选副本归档家庭、子女和主角安排。保留成长设置、街坊、游乐节与社团奖、住宅、经营和小镇记录。
- 社团报名读取 `extensions.festival` 已结算的局数和历史纪录。只在社团领奖时增加人生现金。新住户独立使用短租编号，不能拿来索引原居民或替换主街对象。
- 海岸构建增加 `lights_life_test`、`lights_build_test`、`lights_family_test`、`lights_town_test` 和 `coast_lights_test`。均传 `--headless --audio-driver Dummy -s tools/测试名.gd -- --smoke`，最后一组追加 `--coast`。图形验证将无窗口参数换为 `--disable-render-loop --fixed-fps 30` 并追加 `--visual`，平板另加 `--tablet`。

### 三维家庭与街坊互动

- `lights.gd` 的 `SUB` 注册 `hearth` 与 `visits`。进入子页前暂停当前页，用 `trail` 保存返回路径。离开住宅要释放三维视口。亲友邀约带上街坊 ID，散步出发回到街头，旅舍探险由 `festival.with_guest` 接管。
- `extensions.lights.build` 仍是户型和家具的唯一来源。`hearth_book.gd` 管理 `extensions.lights.hearth` 中的成员、行动和居家状态。替换格子要同步处理床位、门锁和品质，撤销时一并恢复。`hearth_sim.gd` 共用游戏时钟，按成员推进队列，离家暂停，过夜清空。原计划页的计时独立。
- `visit_book.gd` 管理 `extensions.lights.visits`，`visit_stories.gd` 提供来访事件。新键缺失的旧档仍可打开，已存在的键由 `lights/book.gd` 分别校验。交接在候选副本上归档上一代关系和回忆，保留家庭住宅与经营记录。
- `grow_days.gd` 接入分龄陪伴和课堂，`career_play.gd` 负责职业实操，`career_flats.gd` 管理出租房。测试入口是 `lights_hearth_test`、`lights_stage_test`、`lights_visits_test`、`lights_growth_test` 和 `coast_hearth_test`。最后一组沿用上文的海岸图形参数，详见[家庭试玩与验收](HEARTH.md#验收)。

### 散步、合影与公共设施

- `lights.gd` 顶栏的散步入口复用 `desk.gd`，不占用八项模块的序号。`walk_page.gd` 从街坊、相伴、子女和建设页带入选择。出发回到原街景，`walk_trip.gd` 以 `together` 标志调用现有导航。到达目的地 1.5 米内可进入 `stroll` 取景，选择前需等镜头刷新。时间菜单通过 `walk_continue` 继续当天的约定。
- `walk_book.gd` 单独校验可选的 `extensions.lights.walk`。`route` 保存日期、街坊、孩子名和目的地，跨日失效。`today` 和 `passed` 分别记录最近完成和婉拒的日期。交接清空行程，保留明信片与当日奖励限制。真正结算时再次检查访客、约会、家庭关系和剩余时间。
- `cards` 的键是原目的地编号的十进制字符串，值含最近同行者、时间、选择 `pick` 和已读结局位掩码 `seen`。保持 `walk_stories.gd` 的地点和答案顺序稳定。`photos` 按最近访问顺序独立保留至多六处合影，宽 420 像素，JPEG 编码后每张 Base64 不超过 65,536 个字符。无图时按地点和人物绘制卡片。
- `escort.gd` 复用步行骨骼，同行期间隐藏对应的常驻街坊。暂停和释放街景时回收同伴。`landmarks.gd` 读取 `town.projects`，按原项目顺序对应地点 17、16、1、14、9、2。等级变化时仅重建对应设施，卸载时清除灯、指针和帆船引用。外观在 `landmarks_art.gd`，沿用现有门口和碰撞边界。
- 新增 `lights_walk_test`、`lights_landmarks_test` 使用 `--smoke`，`lights_escort_test`、`coast_walk_test` 使用 `--smoke --coast`。末组另可按上方图形参数运行，截图在 `output/together/` 和 `output/together_tablet/`。

## 海湾游乐节

- `scripts/features/festival/festival.gd` 只在海岸版注册 `screen/festival`。街头时间菜单进入大厅，正式公寓的收藏柜和白沙滩的赶海另有上下文入口。打开前暂停相应视口，返回时恢复原视口、位置和入口。不能在抛竿过程中开始赶海。
- 游戏目录和永久键见 `festival/catalog.gd`。游戏脚本提供 `start(h)`、`tick(h, dt)`、`draw(h)`、`input(h, kind, p)` 和静态 `valid(d)`。公共工具栏高 50，下面的可玩区域为 1000 × 450。位置由 `festival/stage.gd` 和宿主按可见区域换算，单根手指从按下持续到抬起或取消。切后台、失焦、暂停会释放拖动。
- `extensions.festival` 只属于人生档。每项仅含 `rounds`、`best` 和独立的 `data` 字典，数字允许 JSON 整值浮点。空旧档按需创建，游乐记录保留到下一代。对局使用副本，`h.save()` 写入收藏或交易进度，`h.finish(分数, 摘要)` 只结算一次。各游戏不动人生现金、时钟、学习记录和地图编号。
- 仓库成交时把扣票结果、货品、地点和开箱位掩码一起保存，未结清前必须继续同一仓。赶海、水族馆和收藏柜读同一份 `tide`。柜中赛车和奖杯读 `mini`，摊位纪念品读 `night`，不复制发奖。
- `build.sh` 在海岸构建时执行五个测试。无窗口传 `--headless --audio-driver Dummy -s tools/测试名.gd -- --smoke`，其中 `coast_festival_test` 追加 `--coast`。其余为 `festival_book_test`、`festival_physics_test`、`festival_races_test`、`festival_town_test`。图形验收去掉 headless，使用 `--disable-render-loop --fixed-fps 30 --rendering-method gl_compatibility` 和 `--visual`，平板组追加 `--tablet`。两组截图分别在 `output/festival/` 和 `output/festival_tablet/`。

## 海岸大道 · 自由探索小镇 0.21.4

**一张地图，25 个目的地。** 海岸大道是唯一可玩的户外场景。`coast_guide.gd` 的 `NAMES` 依次对应地图上的 25 个标签，`coast_bay_map.gd` 的 `paper()` 把街道坐标投影到地图，`goal()` 返回带路的实际落点。点选地图只带路。首日、住宿和任务通过 `navigate()` 请求自动进门。

| 地图编号 | 落点 | 交互 |
| --- | --- | --- |
| 0 | 咖啡馆露台，使用 `district.door(0)` | `coast.at_cafe()` 判定 |
| 1–14 | `coast_district.gd` 中 `ENTRIES` 登记的门口 | `district.entrance()` 判定 |
| 15 | 枫叶公园，`district.PARK + Vector2(0, 7)` | 室外，避开中央喷泉 |
| 16 | 白沙滩，`district.BEACH` | 室外，从镇上出发需过斑马线 |
| 17–19 | 花屿公园、灯塔岛、海湾机场，依次对应 `district.bay.GOALS` | 室外，机场仅开放外景 |
| 20–21 | 云顶峰、太阳金字塔，依次对应 `district.bay.highlands.GOALS` | 分别停在峰顶和前庭，旧邮局由前庭的石门进入 |
| 22 | 唐吉诃德，使用 `district.door(22)` | 独立商店页面 |
| 23 | 单词游乐场，使用 `district.Fair.GATE` | 在售票亭前由 `Fair.at_gate()` 判定，进入 `screen/word_park` |
| 24 | 娱乐中心，使用 `district.door(24)` | 校验门口后进入 `screen/arcade` |

15–21 号只用于地图。新增地点时，保留现有室内场所的 ID，分别检查地图标签、带路落点和进门条件。

**单词游乐场**　`coast_word_park.gd` 在海岸场景内创建旋转摩天轮与售票亭。保留海岸实例，`word_park.gd` 接管输入，关闭后恢复原位置。地图编号 23 不能用作 `Life.KEY` 下标。问路称呼与目的地别名见 `world_places.gd`。

- `data/word_park.json` 由玩家提供的《Oxford Picture Dictionary》第三版教学词条、索引和动词表整理而来。采用印刷页码，合并重复词义，保留不同场景下的常见义项及短语。手机运行无需 PDF。
- 原书插图在项目根目录用 `python3 art/word_park_pictures.py "$PDF"` 生成，需要 PyMuPDF。将 `PDF` 设为玩家提供的同一份扫描件路径。只补缺失文件可加 `--missing-only`，修改图框内部裁剪时要完整重跑。再用 Godot 4.5.1 执行 `godot --headless --editor --import`。源书和生成的 `assets/word_park/` 不入 Git。从 0.35.0 起，`./build.sh --coast` 用 Android Coast 预设排除原书裁图和剑桥书页。`./build.sh --verify-coast` 检查公开包无这些资源，保留 6 份自绘图集。编辑器 UID 缓存可能保留索引中的数字路径，实际资源以稀疏索引和包内文件为准。需要本机完整教材时，先恢复 4,120 张图及两册 ZIP，分别使用 `./build.sh --coast-private` 和 `./build.sh --verify-coast-private`。两个预设的产物不能混用。
- `data/word_park_pictures.json` 按词条 ID 查图。原书记录为 `[英文, 图中标记, 来源印刷页, x0, y0, x1, y1, 可选子矩形列表]`。坐标在以原页左上角为原点的 1.15 倍预览上测量，PDF 零基页序等于来源印刷页码加 6。同页同框共用纹理。词条所在页与来源页可不同，放大后分别显示。
- 补画记录为 `[英文, "art", 图集编号, 格子序号, 可选横跨格数]`，对应 `assets/word_cards/编号.png`。每张图集 4 × 4 格，从左到右逐行按 0–15 编号。数字和符号采用 `[英文, "number" 或 "symbol", 展示文本]`，由界面直接绘制。学习页和错词预习只加载本轮图片，进入挑战即释放。
- 完整图库导入后，运行 `godot --headless --audio-driver Dummy --resolution 1000x500 -s tools/word_park_test.gd --quit-after 1800 -- --smoke --coast --with-pictures`，再用 `1544x696` 复测。逐关检查所有图卡和点按区域，确认结尾有 `failures=0`。无原书图时省去 `--with-pictures` 可检查索引、补画图集、符号和基本流程。
- 前 12 个主题共 4,671 词、540 关，最后的动词加练 195 词、21 关。每个主题有 `title`、`icon` 与 `levels`。每关的 `words` 为 5–10 个 `[固定 ID, 印刷页码, 英文, 中文]`。已有 ID 和关卡分组保持不变，改释义时不要重排编号。增加词条请另建新关。
- `word_park_book.gd` 延迟载入词库。`extensions.word_park` 保存已答对 ID 集合 `known`、错词集合 `missed` 和上次开始关的首个词条 ID `last`。旧档可缺省。按 ID 重算完成进度，答对最后一个未学词时一次性发放新词和通关奖励，与 `cash`、`pay` 一起保存。复习可以补齐未学词。原先的英语足迹、职业班次和账本编号不变。
- 修改后运行 `tools/word_park_book_test.gd` 和 `tools/word_park_test.gd`，前者覆盖全词库、跨关错词与读档防重复结算，后者从街区地图模拟触摸直至退出。用 `python3 art/font.py` 重建中文字库并通过 Godot 导入。

**剑桥词汇两册**　入口在单词乐园首页。两册沿用通关、双向练习和错词回练逻辑，进度独立存于 `extensions.viu_e` 和 `extensions.viu_i`，字段与 OPD 一致。寻物继续使用原 OPD 词卡。

- 在项目根目录执行 `python3 tools/viu_import.py`，默认读取下载目录的两本 2017 年版 PDF，也可传入目录。需要 PyMuPDF。仅补本机书页用 `--pages-only`，仅重建英文词库用 `--catalog-only`。不要把 PDF 或本地生成的两个书页压缩包推送到仓库。原书页位于 `assets/viu_e.zip`、`assets/viu_i.zip`，只有 Android Coast Private 预设收录两份原书页。若更换工作树，需另行复制或重建这两份资源。缺少书页仍可使用词卡和挑战。
- 解析书签和索引得到 1,506 和 2,659 条索引记录，保留同词跨单元归属。已核对正文并校正部分误标单元。初级 44、45 单元另取课文中的 5 条表达补全短关，8 条原索引缺音标的词由脚本补充。两册合计 4,760 张词卡，545 关。书页按印刷页码定位。160 个单元共含 320 页课文与练习、67 页参考答案，练习采用自行对照答案的方式。
- `data/viu_e.json` 和 `data/viu_i.json` 的每个区域对应一个单元。卡片结构为 `[ID, 课文页, 英文, 拼写提示, 英式音标, 词性, 高亮框]`。高亮框用 PDF 点坐标，末尾附 1 时指向下一页练习，空数组表示只定位单元。中文提示和标题在 `data/zh/` 的同名文件里，按固定 ID 和单元号匹配。更改词条、词性或单元后务必核对中文键和旧进度。音标使用 Noto Sans 子集，授权见 `assets/OFL-IPA.txt`。
- 用 `python3 tools/check_language.py` 检查字形、中文提示和编号。运行 `godot --headless --audio-driver Dummy -s tools/viu_test.gd -- --smoke --coast --zh --pages` 检查全词库、图片解码、跨页答案、触摸、读档及奖励。去掉 `--zh` 可验证英文界面。没有本地书页时可去掉 `--pages` 测试独立的词卡功能。

**门面与橱窗**　咖啡馆由 `coast_stage.shops()` 组合原模型、露台花园与 `coast_cafe.gd`。其他房屋通过 `coast_district.house()` 挂接 `coast_trim.gd` 和 `coast_displays.gd`。立牌和陈列都在建筑局部坐标中生成，正面朝 +Z。若修改 `art/houses.py` 的窗框、商品或遮阳篷，同时核对 `SIGNS` 的中心与宽高，以及 `_clear_stock()` 的筛选范围。此处只调整场景实例的索引，保留资源库和室内共用的原网格。住宅落点不配置店名。

`coast_batch.gd` 负责合批和立体文字。随距离隐藏的细节应挂在对应楼体下，使用现有遮挡逻辑。门口的两盏补光灯由 `storefront()` 在近处复用，离开时渐暗。新增柜台、盆花和吊灯不要挡住门口、交互按钮或相邻的通路。用 `tools/coast_explore_test.gd` 和[昼夜实渲](HANDOFF.md)复核。

**海岸和桥梁**　`coast_bay.gd` 统一维护岸线、桥面端点 `SPANS`、导航落点和可通行边界。调整海岸时核对 `open_grid()`、人物与车轮碰撞和 `coast_bay_map.gd` 的标签位置。改变街道弯度时同步修改 `assets/coast/ground.gdshader` 的路面偏移。桥梁由 `coast_spans.gd` 生成，花屿公园与灯塔由 `coast_island_life.gd` 生成，机场由 `coast_airport.gd` 生成。复查桥头、护栏、地标遮挡和夜间照明可用 `tools/bay_gallery.gd`。

**松岚大陆**　`coast_highlands.gd` 定义北部岸线、山路中心线 `TRAILS`、坡道高度 `GRADE`、峰顶和前庭。改动后执行下方烘焙命令，一并提交 `assets/coast/highlands.scn`。场景内是地形网格、逐米高程和树木、岩石、花草的实例数据。烘焙只需无窗口模式。地面材质读取 UV 中的路心距离与岸线距离。新增山路时要确认半米导航网格覆盖可走区域，桥面与山脚交接处高度为 0.15 米。

```sh
"$GODOT" --headless --audio-driver Dummy -s tools/coast_study/pack_highlands.gd
```

`coast_stage.ground_height()` 按地形三角形插值，人物、自行车两轮、镜头避障和点地射线共用同一高度。路标和观景点由 `coast_trail.gd` 布置，塔身与双碑由 `coast_pyramid.gd` 布置。用 `coast_bay_test` 检查烘焙高度、山路双向通行和斜坡点选，用 `coast_cycle_test` 检查轮胎接地和下车站姿。

**新店先选地块。** `coast_district.gd` 使用 X、Z 平面，向东 X 增大，向北 Z 减小。四条横街的基准 Z 为 12、−18、−48、−78，实际 Z 需加上 `Bay.bend(x)`。纵向通路的 X 为 9、32、68、104、140。玩家和镜头仍由 `coast_stage.gd` 控制。街区与海岸共用同一个视口、天气、主角和时钟。

1. 从 `district.plots` 选择 `id == -1` 的记录。每个地址包含 X、横街 Z、街侧，−1 代表北侧，1 代表南侧。枫叶公园占用 4 个位置，余下 52 个地块中已有 16 处室内入口、36 个预留门面。加上原咖啡馆和 17 栋外围布景，全镇共 70 栋建筑。
2. 已有花店在 `ENTRIES[10] = [23., -18., -1.]`。迁址时保持 ID 不变，修改地址，`door()` 生成落点，`entrance()` 检查距离，`house()` 建立墙体和遮挡。新增场所仍需遵循下文室内模型、商家、场景和场所注册约定。勿复用已发布编号。扩充可进门的场所时也要更新 `coast_guide.gd` 的地图标签和各户外地点的本地目标编号，避免重叠。
3. 进店经 `coast._enter()` 调用游戏原有的 `enter()`。出门由 `display("")` 统一恢复海岸位置、角度和缩放。公交与自驾使用 `arrive_outside()`，任务自动进门调用 `navigate()`，地图选点只带路。同一个场所追加活动时用 `add_action`，沿路事件可监听 `entered`、`door_exit` 和 `neighbor_chat`。保持选择和支付在原有确认流程里。
4. `coast_guide.gd` 按需建半米网格，用建筑与道具碰撞框规划路段。主路两端由 `coast_town.gd` 的信号灯状态机衔接。带路和摇杆最终都经 `stage.walk()`，骑行同时检查前后轮。加街道时同步检查 `contains()`、网格边界和开口、地图投影、地面着色器以及 `coast_explore_test` 的巡检范围。
5. `coast_neighbors.gd` 从 `neighbors.gd` 读取日程、地点和原居民 ID，按视距使用人物骨骼。街上选择答案时再次校验距离，使用原有每日结算和隔日回忆。街头对话使用 `coast_neighbor_portrait.gd`，室内沿用原舞台。

**预留门面速查**　表内列出开发版已建好外观的 36 个空闲地块。要在商业街花店对面开店，可选 `[23., -18., 1.]`。要在车站旁边开店，可选 `[116., -48., -1.]`。扩建前请用 `district.plots` 确认地址仍可用。

| 横街 Z | 北侧空闲 X（−1） | 南侧空闲 X（1） |
| --- | --- | --- |
| −78 | 23、56、80、92、116、128 | 23、44、56、92、116、128 |
| −48 | 23、80、92、116 | 23、44、56、116、128 |
| −18 | 无 | 23、92、128 |
| 12 | 23、44、56、80、116、128 | 44、56、80、92、116、128 |

**资源重建**　有修改时从项目根目录运行对应命令。公园和沙滩通过带图形设备的 Godot 烘焙，保留花丛实例变换、灯光和碰撞信息。合批后的场景随包分发，手机不需要在每次出门时重建花朵和遮阳伞。

```sh
python3 -B tools/coast_study/make_rowhouses.py
python3 -B tools/coast_study/make_shop_garden.py
python3 -B tools/coast_study/make_neighbors.py
python3 -B art/bicycle.py --coast
"$GODOT" --rendering-method gl_compatibility --audio-driver Dummy -s tools/coast_study/pack_district.gd
"$GODOT" --headless --audio-driver Dummy --import
```

海岸构建包含六组街区回归。用 `coast_bay_test` 核对海岸边界、双向过桥和跨岛连通性， `coast_explore_test` 核对触控往返、买花和 17 个入口，`coast_guide_test` 核对 25 个目的地、带路与接手，`coast_cycle_test` 核对关节和踏板，`coast_travel_test` 核对购车、速度、画质和重启，`coast_neighbors_test` 核对日程、街聊和奖励。参数为 `-- --smoke --coast`，图形设备可追加 `--visual`。街区导览截图留在 `output/coast_guide/`，早期街景截图在 `output/coast_0214/`。

**扩建后检查所有路线**　可单独运行下面的全镇通行测试。每次只设置起点，之后按正常的角色移动、镜头、车流与信号灯逻辑逐帧推进。开发版有 25 个目的地，步行、跑步和骑行各需检查 600 条有向路线，共 1,800 条。耗时较长，未列入日常构建。可在命令末尾加 `walk`、`run` 或 `bike` 单测一种方式。

```sh
"$GODOT" --headless --audio-driver Dummy --quit-after 500 -s tools/coast_routes_test.gd -- --smoke --coast
```

## 安卓镜头 · 0.21.3

安卓兼容渲染器的海岸视口使用单采样，流畅、高清、极致宽度分别为 1152、1920、2340 像素。散步时不做景深模糊，特写时先核对中心深度和预定焦距。更改深度读取时同步更新 `tools/coast_focus_test.gd` 的注入点。该测试需要图形设备，使用 `--disable-render-loop --fixed-fps 30 --rendering-method gl_compatibility --audio-driver Dummy -s tools/coast_focus_test.gd -- --smoke --coast`，比较同一机位有无镜头效果时主体的边缘清晰度。

## 街角咖啡馆 · 0.21.2

- 海岸人物用 `tools/coast_study/make_mini_actors.py` 和 `mini_detail.py` 生成。保留 `coast_motion.gd` 的 12 根骨骼名称、身高比例和手部锚点，街坊的手持物跟随前臂。眼睛用曲面局部坐标，材质编号和眨眼逻辑对照 `assets/coast/actors.gdshader`。小镇人物在 `town_art.gd` 处理，常规版不能依赖海岸目录。
- 从项目根目录运行 `python3 tools/coast_study/make_garden.py` 重建花园，运行 `python3 tools/coast_study/make_mini_actors.py` 重建人物。仅在修改对应造型时需要。随后用 Godot 重新导入。路灯来自 `tools/cafe_study/lamp.glb`，茶桌模型见 `tools/cafe_film/tea.py`。移动物件时同时检查碰撞、灯光和远近模型。
- 桌子节点由 `coast_stage.gd` 注册。`coast.gd` 的散步输入先判断按钮、摇杆、拖动和双指手势，再把点按换算为子视口像素。`coast_closeup.gd` 从场景射线选择角色和桌子，使用角色位置或茶桌局部坐标取景。近景状态 `detail` 隐藏界面、暂停行走和计时，离开时恢复视角。新增观察点应保留这些行为，结算交易仍走店内确认流程。
- 高清与极致启用独立的 `terrace_lens.gdshader`，流畅档跳过。深度换算依赖相机裁剪面 0.075 米和 530 米。观察镜头只作用于主视口，镜像相机排除镜头效果。运行 `tools/terrace_test.gd` 检查昼夜、单人状态、两侧桌位、视角恢复和画质切换。

## 人生的起点 · 0.21.1

- 海岸版通过 `life_slots.gd` 的 `open_life()` 启动。原存档名和在 .json 前加 -second 的存档名都要检查，各自有 .bak。桌面海岸用 maple-coast-v1，独立安卓包沿用 maple-bay-v1。只读取旧版 .active 来决定检查顺序，不再提供换档。优先续玩任一位置的有效人生档。只有家庭档时在空位新建人生，原家庭档、备份及选择记录不改写。
- `Life.new(use_disk, slot, offer_start)` 的第三参为 true 时，仅空档可初始化。读取结果 `source` 可为 new、primary、backup、blocked。空档调用 `choose_start("solo")` 后立即保存。没有可用人生档且存在损坏文件（含孤立 .writing）、两份均为家庭档或初始化落盘失败时，进入 `save_recovery.gd`，暂停保存并允许重试。有效备份恢复后首次写入不要把坏主档轮换到备份。
- `extensions.life_path` 的 start 保存起点 solo 或历史值 family，partner 为 single 或 unspecified，parent 表示育儿，companion 为 none 或 ruby，groceries 表示第一天已用英语买到餐包或食材包。旧档没有 life_path 时按原家庭记录读取。玩法用 `sim.with_ruby()` 判断实际同行，用 `sim.has_child()` 开放家庭活动。不要从开局方式推断婚姻状态。
- 散步时复用 `quiet_ui.gd` 的 `clock_button`、`stick` 和 `action_button`，最多显示一个附近动作。海岸由 `coast.nearby()` 统一触屏、键盘和手柄的动作。新功能走菜单或场景互动。小镇用 `add_app` 注册的扩展可在 `SECTIONS` 指定分组，未分组应用自动进「更多」。店内用 `add_action` 注册，次要操作放在「更多」。
- `town_life.sync` 在首次同步或家庭成员变化时发出 `household_changed`，载荷为 parent。故事目录按此筛选，保留全部历史 ID。海岸角色通过 `coast_stage.set_companion` 切换，镜头、交通和避让都使用实际同行范围。单人状态用成人对话替换部分问题和干扰项，`learning_solo.gd` 保持场所和题号不变。
- `first_day.gd` 复用职业、租房、商店和日记，只记录面包房或超市确认后发出的 `english_purchase`。新场所操作可用 `add_action` 的末尾可选参数 primary 设为首选，注意保留原菜单和任务入口。首日建议不发奖，不限制出行。
- `life_path_test` 覆盖主备档和异常，`first_day_test` 走完整首日、重启、旧档封存和恢复页，`coast_solo_test`、`town_solo_test`、`trade_solo_test` 分别检查人物、场景和英语购物。均可用 `--headless --audio-driver Dummy -s tools/测试名.gd -- --smoke --coast`。实渲示例为 `godot --audio-driver Dummy --disable-render-loop --fixed-fps 30 --resolution 1560x720 -s tools/first_day_test.gd -- --smoke --coast --visual`。
- 跨版验证用 `tools/upgrade_path_test.gd`。先用旧版本游戏资源包 `--main-pack` 和绝对脚本路径执行 `-- --smoke seed 唯一数字`，再用相同数字在新版执行 `-- --smoke read 唯一数字`。脚本限定隔离文件名，检查旧主档和备份逐字节不变、人生档独立续玩，读回后清理该样例。不得传入玩家存档。

## 英语改变世界 · 0.20.0

- `coast.gd` 与 `learning.gd` 共用 `trade.gd`。海岸的「逛街」在原画面上打开 `shops`，选店后释放海岸视口，通过 `enter` 进入实际房间。亲子挑战沿用学习页的输入框、离线语音、取消和返回流程。练习和「到店试试」不能自动提交或付款。只有明确确认才能调用结账。
- `trade_guards.gd` 和 `trade_parser.gd` 从玩家文字区分闲聊、取消、菜单、价格、购买和澄清。`conversation.gd` 只处理已支持的意图。模型回复不能作为命令，也不能改变报价。`trade_english.gd` 仅用于练习和已完成交易的学习归类。
- `trade_follow.gd` 只在同一位店员刚报完价或玩家选择修改订单后解析追问，沿用未更改的数量和饮品属性。`examples` 生成当前可用短句。引用仅在对话内存中保留，不写存档。`checkout.revise` 先撤销待确认的订单，再把原请求副本交给输入框。新请求必须重新走报价和确认流程。
- 六个房间沿用原编号 0、2、4、7、10、11。`trade_catalog.gd` 集中管理商品、数量、规格和价格。`trade_checkout.gd` 维护本次会话的待确认订单，每次结账重新报价并核实房间、店主、钱包和单车所有权。消费成功先清空订单，再发出 `english_purchase`，字段为 item、qty、paid、day。上层完成记忆与学习记录后保存。新增商店时同步检查原商店价格、背包效果、`trade_art.gd` 和 `trade_directory.gd` 的卡片布局。
- `trade_phrases.gd` 按场所组织心愿。每条保留永久 id、Ruby 中英文提示、标准购买句和译文、两个不同的干扰句、两个等义变体。标准与变体必须得到相同的实际报价。记录标准表达使用 `shop-心愿id`，不保存玩家原始录音作为练习内容。
- `trade_coach.gd` 读取 `extensions.errands_en[心愿id]`。level、due、last、lapses、weak、seen 分别记录复习等级、到期日、上次练习日、失误次数、是否待重练和是否独立答对。缺字段按新题处理。旧题库仍由 `learning_book.gd` 按原字段筛选到期项，`trade_priority.gd` 只负责排序。不得重排已发布的数字表达 ID。
- 运行 `./build.sh --coast`。单独复测可用 `godot --headless --audio-driver Dummy -s tools/trade_test.gd -- --smoke --coast`。去掉 `--headless`，在 `--` 前加 `--disable-render-loop --fixed-fps 30 --resolution 1560x720`，末尾加 `--visual` 导出画面。另有 trade_parser、trade_follow、trade_phrases、trade_coach、trade_checkout、trade_english、trade_priority 七个独立测试脚本，名称均以 `_test.gd` 结尾。

## 会生活的小镇 · 0.19.0

- 海岸入口仍由 `coast.gd` 管理。`coast_town.gd` 在街道重建时通过 `attach` 重建居民节点，离开时通过 `detach` 释放引用。路线只在内存中运行。活动范围、时段和雨天停靠点由 `coast_route.gd` 定义。运行 `python3 -B tools/coast_study/make_residents.py` 后重新导入模型，沿用 12 骨架，右手持物，左手挥动。
- `coast_stories.gd` 的 PEOPLE 与 EVENTS 按居民分组，每人四条，顺序为 any、morning、evening、rain。保留既有居民索引和故事 id。新增分组需同步提供模型、路线、`coast_badges.gd` 图标和 `coast_album.gd` 卡片布局。光线预览影响事件池，实际游戏时钟控制居民作息。选取和去重独立在 `coast_events.gd`。
- `extensions.streetlife[故事id]` 保存首次完成的游戏日，旧档缺键视作未完成。首次完成调用 `learning.earn`，表达键为 `coast-故事id`。已学过的句子也会保存故事进度，不重复发奖。首次答对发出 `coast_encounter`，载荷包含 id、resident、day、total。复习、答错、取消、路过均不发送。
- `coast_junction.gd` 控制车行绿灯、黄灯、全红清空、行人放行和清场。`coast_traffic.gd` 以不超过 0.05 秒的步长更新车辆，`coast_signals.gd` 同步两侧灯面。自动过街需要行人绿灯余量充足且没有车辆占用。调整路宽或步速时也要重新核算过街时间。站位与接话按钮在 `coast_town_ui.gd`。
- `godot --headless --audio-driver Dummy -s tools/coast_town_test.gd -- --smoke --coast` 验证路线、事件池、触控、存档、复习和双向过街。实景验证时去掉 `--headless`，在 `--` 前加 `--disable-render-loop --fixed-fps 30`，在末尾加 `--visual`。打包用 `./build.sh --coast`。
- `godot --headless --audio-driver Dummy -s tools/coast_traffic_stress.gd -- --smoke --coast` 可单独跑 36 组交通长测。它使用占位网格，检测车身间距、过街保护、灯面参数、绿灯恢复和车辆行程。
- `tools/coast_route_test.gd` 在 72 组天气、时间、街坊和站位组合下，检查居民能否绕过站在停靠点的亲子并继续活动。该项已加入海岸打包流程。

## 温馨的家 · 0.18.0

- 入口在 `coast.gd` 的 `home` 命令。进入时释放街道视口，保留在海岸的落脚点、相机和时段。出门后重建街道，家中坐标和预览光线只在室内有效。复用 `coast` 导出特性与独立包名，正式包沿用原有场景。
- 交互状态在 `scripts/features/coast_home.gd`。新增活动时在 `coast_home_book.gd` 的 ACTS 末尾追加稳定 id 和两套以上问答，沿用问句、中文、正确回答、中文、两个干扰项的顺序。同步补全 SPOTS 中的目标、两人站位、动作指令，`coast_home_stage.gd` 的 LAYERS 模型对，`coast_home_tokens.gd` 的图标和列表布局。修改家具位置时更新 `coast_home_nav.gd` 的碰撞区。
- `extensions.hearth[活动id]` 只记最后完成的游戏日，缺失即未做。每个表达按 `hearth-活动id-轮次` 交给 `learning.earn` 去重并保存。不得重排旧轮次或改用新 id 重发奖励。答错、只答对、拖错和取消都不发奖励。首次完成当日活动后会发送 `home_activity` 事件，地点 home，数据包含 id、day 和 total。
- 运行 `python3 -B tools/coast_study/make_home.py` 重建室内和居家版 Alex，再用 Godot 4.5.1 导入。三个区域分别由同目录的 `home_kitchen.py`、`home_lounge.py` 和 `home_bedroom.py` 生成。公共骨架和室内自由手臂的动画在 `coast_motion.gd`，室内材质在 `assets/coast/hearth.gdshader`。
- `godot --headless --audio-driver Dummy -s tools/coast_home_test.gd -- --smoke --coast` 运行模拟触控、寻路、旧档、三日轮换和复习回归。去掉 `--headless`，添加 `--disable-render-loop --fixed-fps 30 --resolution 1440x720` 和用户参数 `--visual` 即可输出游戏截图至 `output/coast_018/game/`。打包用 `./build.sh --coast`。
- `godot --headless --audio-driver Dummy -s tools/coast_traffic_stress.gd -- --smoke --coast` 可单独跑 36 组交通长测。它使用占位网格，检测车身间距、过街保护、灯面参数、绿灯恢复和车辆行程。
- `tools/coast_route_test.gd` 在 72 组天气、时间、街坊和站位组合下，检查居民能否绕过站在停靠点的亲子并继续活动。该项已加入海岸打包流程。

## 海岸大道 · 0.17.1 测试分支

- `scripts/extensions.gd` 在导出特性 `coast` 或用户参数 `--coast` 存在时加载 `scripts/features/coast.gd`，通过场景注册表接管独立页面、输入和更新。普通包不包含该模块和海岸资源。游戏本体仍能通过 `./build.sh` 构建 0.16.1。
- `coast_stage.gd` 持有自己的 SubViewport 和 World3D。离开后释放视口并恢复主世界渲染。海岸点位不写入 `s.home`。画质偏好独立保存到 `user://coast-preview.cfg`，Mac 试玩使用 `user://maple-coast-v1.json`，安卓通过包名隔离原存档。新增街区可复用 `door_exit` 事件识别玩家主动出门，自动导航仍由原地图处理。
- `coast.gd` 的 `STOPS` 保存地点名、Alex 的 XZ 坐标、人物朝向、镜头方位和亲子题号。新增站点也要安排 `coast_ui.gd` 的按钮空间、检查两人的落脚点。亲子题沿用第 15 组对话、`sim.mastered`、`sim.mistake` 和 `reply` 事件。咖啡馆交易必须进入房间 0。其他商店按 0.20.0 的规则核实房间并二次确认。
- 新模型放在 `assets/coast/mesh/`。通过 `coast_stage.gd` 中的 `model` 放置道具。在 `REDUCED` 配置切换距离时同步提供 `far_` 前缀网格。视口三档宽度为 896、1280、1920，后两档使用镜像相机。步行动画、牵手和避让在 `coast_motion.gd`，车流及避让在 `coast_traffic.gd`。桌面用 Forward+ 启动时，极致档额外启用间接光、环境光遮蔽、反射探针和辉光。安卓默认兼容渲染器。
- 在项目根目录执行 `python3 -B tools/coast_study/make_actors.py` 可重建 `assets/coast/actors/` 的四个 GLB，然后用 Godot 重新导入。头型与表情、发型、服装和手部分别在 `faces.py`、`hairstyles.py`、`wardrobe.py`、`hands.py` 中生成。替换模型时沿用 `coast_motion.gd` 的 12 个骨名和握点，每个角色使用一张蒙皮网格和一个材质。UV.x 编码材质类别，UV.y 编码眼睑或发梢的位移权重，编码和解码分别见 `make_actors.py`、`assets/coast/actors.gdshader`。
- `tools/coast_study/portraits.gd` 从运行中的海岸场景截取八个检查机位。预先创建目标目录，按 `-- --smoke 输出目录绝对路径 --coast` 传参，桌面运行使用 `--resolution 1280x720 --fixed-fps 30 --disable-render-loop`。将两组图分别写入 `output/coast_cast/before`、`output/coast_cast/after`，执行 `python3 -B tools/coast_study/compare.py --actors` 生成对比页和带原图的离线包。
- 运行时只需要已导入的 `assets/coast` 和共享模型。美术源文件与[贴图许可说明](tools/coast_study/README.md)在 `tools/coast_study`。重制时运行 `godot --headless -s tools/coast_study/pack.gd`，按需运行同目录下的 `make_actors.py`、`distant.py`、`distant_plants.py`、`distant_vehicles.py`，随后运行 `godot --headless --import`。
- 从项目根目录运行 `./build.sh --coast` 构建并校验测试包，`./build.sh --verify-coast` 只复验。快速回归用 `godot --headless --audio-driver Dummy -s tools/coast_test.gd -- --smoke --coast`。截图用 `godot --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 30 --resolution 1440x720 -s tools/coast_test.gd -- --smoke --coast --visual`。测桌面帧率用 `godot --no-focus --audio-driver Dummy --resolution 1280x640 -s tools/coast_bench.gd -- --smoke --coast`，不要固定帧率。

## 小镇镜头与天空 · 0.16.1

- `city.gd` 的 `camera_move` 使用 `orbit`、`desired_pitch`、`desired_zoom`。俯仰角使用弧度，正数朝下。进入临时街景预览时保存并还原这三项，室内独立取景。镜头和天空不写存档。
- `scripts/features/horizon.gd` 的 `install` 创建天空、云层和远岛，`follow` 每帧跟随镜头，`apply` 读取现有气候参数并更新天空与海面材质。改美术布局后运行 `python3 -B art/horizon.py`，再用 Godot 导入 `clouds.glb` 和 `hills.glb`。海岸和岛屿固定在世界坐标里。
- 新的户外前景道具可以调用 `track_foreground(node, Vector3(半宽, 高度, 半深))`，以底部中心为原点，节点为 `world` 的直接子节点。该接口在近景时控制可见性，节点离树时自动注销，不影响碰撞和交互。
- 运行 `godot --headless --audio-driver Dummy -s tools/horizon_test.gd -- --smoke` 验证触控、遮挡和视角恢复。运行 `godot --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 30 --resolution 1170x540 -s tools/horizon_gallery.gd -- --smoke` 在 `output/horizon_*.png` 查看各时段和镜头限位，两个脚本均使用内存存档。

## 生鲜超市 · 场所 2

- 入口挂在 `market_store.gd`。人生模式下 `market_floor.gd` 管理碰撞和寻路，`market_stock.gd` 负责模型陈列和单品预览。原任务调用 `suspend` 与 `resume` 切换旧场景。调整卖场布局须同步 `art/market_hall.py` 的坐标和导览顺序。
- `data/market.json` 的 12 个分区各 8 个商品。分区 0–11 对应店内 01–12 号货架，寻路索引 12 和 13 分别是收银台与服务台。商品编号一经发布应保持稳定。资源按[场所归档](assets/venues/README.md)。
- `market_catalog.gd` 统一计价、计数和库存校验。每天每款补至 12 件。可退货的共享厨房食材保留原价。未付款购物车按当日暂存于内存，到收银台确认后重新检查报价、营业时间、库存和余额，扣款后发出 `market_purchase`。收银班、导购问答、旧英语食材包订单分别处理。
- 存档的 `extensions.market` 可缺省。`day` 是上次购物的游戏日，`sold` 记录该日每款已售数量，`bag` 为跨天持有量。旧 18 种食材优先各放一份到 `s.food`，多余的留在 `bag`，与未付款的任务推车 `s.cart` 分开。清单退货和烹饪后自动补位，备餐中已取出的食材不能重复使用。
- `market_guide.gd` 在回答前读取实际货架、库存、价格和购物车，返回可选的 `aisle` 与 `product`。带路由玩家点击触发。公寓菜谱在 `market_recipes.gd`，购物袋与做菜共用 `screen/market_pantry`。

## AI 世界感知 · 小镇实况

- `world_context.gd` 的 `answer` 每轮读取实况，返回双语内容、地点编号和可选商品信息。只在当前会话沿用预算与目标。切换人物、话题或退出后清空。实况问答优先于交易解析，不创建订单、改写未完成饮品或触发每日好感奖励。
- `world_places.gd` 复用 `coast_guide.gd` 的 22 个目的地、街区和斑马线。附近按含过街点的估算距离排序，真正带路继续用地图寻路。营业状态来自 `coast_night.gd`，天气来自 `climate.gd` 的游戏时钟，忽略画面预览。
- `world_shop.gd` 使用真实报价、菜单和现金上限。咖啡馆的推荐可打开单品预览。饮品结账后，`learning.observe` 从 `english_purchase` 和 `menu_purchase` 更新 Mia 原有的 order 字段。买点心不覆盖饮品，图文点单不计入英语独立点单。
- `world_player.gd` 只读当前职业、班次、体力、背包、存款、任务和交情。只选择与话题有关的事实，不传完整存档、日记或玩家坐标。客人会话编号 16–18 在内存中对应客人 0–2，不写入街坊记忆表。
- `conversation.gd`、`cafe_voice_turn.gd` 和 `cafe_guest_chat.gd` 共用实况查询。交给模型的内容由 `hint` 和 `chatml` 组合，限制文本长度，优先保留当前问题和事实，再放最近两轮。模型输出只作为对话文本。只有确定的游戏数据可生成路线或菜单按钮。没有新增存档字段。
- 需要复查时可运行 `godot --headless --audio-driver Dummy --script res://tools/world_context_test.gd -- --smoke --coast`。使用内存档，不打开麦克风或本机模型。

## 玩遍枫叶湾 · 0.24.0

- 时间菜单和街坊档案调用 `learning.socialize`。聊天编号从 0 开始，比 `Life.PEOPLE` 小 1。单身档显示 15 位居民，Ruby 的资料仅供家庭角色使用。散步招呼按游戏日和人物在内存中去重，不打开麦克风或模型。
- `social_persona.gd` 提供人设、开场和预设回复，`social_english.gd` 只识别限定表达，`social_chat.gd` 负责追问、好感档位和语句难度。自由闲聊绕过订单解析，普通点单仍走原流程。最近两轮原文留在会话中，不写入存档。
- `extensions.learning.people` 沿用姓名、喜好和点单，新增可选的 job、event、plan，活动和计划各带对应的游戏日。`chat_progress` 存放每日获得好感的日期、手动难度模式及自动难度分数。自动模式参考回答长度和识别到的错误，不是考试分级。清除某人的记忆不会重置每日奖励。
- `dart_invite.gd` 复用街头对话界面与学习页输入。接受后只把投掷区手势交给 `dart_board.gd`，`dart_art.gd` 绘制标准分区和准星。双方第三镖落定后才调用 `dart_record.gd` 结算。`extensions.darts` 保存邀约对象与日期、选择、上次对手、成绩、最高分和首胜日期。奖品沿用背包的 coffee 字段。旧档允许缺少以上新增字段。

## 不眠之夜 · 营业与夜间手记

- `coast_night.gd` 以游戏日内分钟为准，开店时刻含、关店时刻不含。`HOURS` 仅影响商业街四店的顾客交易。时间菜单、挂牌、地图、快捷购买、英语确认、超市收银和食材配送共用同一份时间表。画面预览不改变营业状态。
- `coast_night_lines.gd` 的四幕按开始分钟升序排列。居民沿用原编号，`neighbors.gd` 与 `coast_neighbors.gd` 同步更新活动和街边位置。`coast_night_walk.gd` 处理偶遇、跳时确认与回听。夜间和 Ben 的支线共用 `street_dialogue.gd` 的角色近景、输入框、语音核对、提示及选项。带路标记 `night:序号` 和 `ben` 随路线取消而清除。
- `extensions.night_walk` 可缺省。每幕按固定字符串 ID 保存首次完成日 `day`、选择序号 `pick` 和独立回答标记 `solo`。首次完成时记录日记、给对应居民增加 2 点友好度并收录新表达。重听和再练不改最初选择，不重复发奖。
- `coast_night_lights.gd` 挂在四家店原有模型下，按分钟刷新。`coast_night_table.gd` 挂在餐厅立面下，17:00 后显示，读四个选择生成桌上的物件。场景重建时重新挂载，不保存节点或坐标。

## 城市的秘密 · 全镇最短的一单

- `short_ride_lines.gd` 定义两轮英语及其等义表达。首轮序号 0、1、2 分别对应排练、步行和乘车，每条路线有两个细节。已发布的顺序不可改动。识别结果只写进输入框，发送后按当前轮匹配，不由闲聊模型决定剧情。
- `short_ride.gd` 使用 `learning.gd` 的输入框、语音和返回逻辑。直接选择或查看英文提示后，本轮按借助提示计。到花店时新收录的表达加入复习。重逢时按原选择绘制 `short_ride_ticket.gd` 的纪念票和图章。
- `short_ride_book.gd` 读取可缺省的 `extensions.short_ride`。字段 `branch`、`detail` 逐轮写入，`solo` 是独立回答次数，`arrived` 是花店到达日，`reunited` 是后续重逢日。后者须晚于前者。首次重逢给 Ben 加 3 点友好度，后续查看车票只读。存档中不保存录音、输入内容或人物轨迹。
- `coast_guide.gd` 的故事路线与普通进店导航分开。沿路结伴期间 `coast_neighbors.gd` 复用居民 15 的骨架和玩家的步行轨迹。打断导航后可从时间菜单继续。车站和花店仍可正常进门，角色日程在故事结束后恢复。

## 场所图片

店铺和室内场景的专用图片放在 `assets/venues/<场所标识>/<用途>/<品类>/`，场所标识与 `data/venues.json` 一致。按名称复用已有资源。分类、命名与图集替换方法见[场所图片说明](assets/venues/README.md)。

## 约朋友出门

- 海岸版在 `scripts/extensions.gd` 加载 `friend_plans.gd`。入口是时间菜单、闲聊名单、街坊资料、日历和约定场所的 `outing` 动作。使用 `g.navigate`，收到 `entered` 时按目的地、日期、余额和活动窗口复核。手动进店也能赴约。活动中返回只退出搭配界面，原约定仍保留。
- `friend_book.gd` 管理可缺省的 `extensions.friend_plans`。只接受人生档。好友编号按 `Life.PEOPLE` 取 1–15、17–20。活动编号 0、1、2 分别对应餐厅、花店、美术馆，场所编号 11、10、13。每次 45 分钟。日历按需显示待赴约的记录，不往 `social.inbox` 复制消息。
- `pending` 存一条约定的 `who/kind/day`，玩家主动邀请和接受回邀共用这个位置。第一次搭配错误后增加 `retry` 标记，重进或改期保留。过期按游戏日判断，读取不改档。完成时检查房间和原预约，支付、增加好感、写日记并清空预约。每游戏日限完成一次。首次配对正确才按情境调用 `Learning.lock_in`。
- `records` 按好友编号字符串存最近一次的 `day/kind/clean`、总次数 `visits` 和分活动次数 `counts`。用该活动次数与人物编号确定下一组情境，回忆页回退一组。保持 `friend_cases.gd` 每项三组情境及选项的编号和顺序，避免改变存档回放。`friend_game.gd` 负责组合、提示和成品插图，`friend_plans_ui.gd` 与 `coast_neighbor_portrait.gd` 绘制邀约和合影。合影由场景和存档数据重现，不另存图片。
- `friend_lines.gd` 提供 19 人的爱好和回忆。`neighbors.gd` 在次日资料页显示，`social_chat.gd` 在次日首次闲聊时使用。`world_player.gd` 只把 0–14 的聊天编号映射到好友 1–15，排除 Ruby 和独立的顾客编号。
- 规则和九组搭配分别运行 `tools/friend_book_test.gd`、`tools/friend_game_test.gd`，都传入 `-- --smoke`。问答和触控流程使用 `tools/world_context_test.gd`、`tools/coast_friend_plans_test.gd`，传入 `-- --coast --smoke`。后者使用隔离存档，图形模式加 `--visual` 会在 `output/friend_plans/` 输出横屏截图。

## 朋友主动回邀

- `friend_book.gd` 的 `offer(s)` 根据当天之前两天的最近一次主动出门记录生成回邀。当天已完成出门、有待赴约、已答复或上次是回邀时不再发信。打开信才写入 `seen`，发送才写入 `answered`。旧档可省略两个字段。取消约定不撤销已答复标记。
- `friend_return_lines.gd` 根据人物、上一项活动和当时的情境生成邀约与答谢。接受时把 `previous/index` 写入 `pending`，完成后随该好友的最新 `records` 记录保存。两字段分别指上次的活动和上次的情境，当前情境仍按当前活动次数计算。保持 `next_kind` 对应关系与情境次序稳定，旧记录按这两项校验。
- `friend_schedule.gd` 读 `data/neighbors.json` 的工作日或周末日程。优先同一场所，再考虑在家或休闲的时间。改期时重算，开始和完成时检查时段。原主动邀约沿用场所开放时间。只有已经接受、当天尚未到开始时间且现金够用的回邀可以快进，快进后更新时钟事件。
- `social.gd` 在消息列表、未读数和日历用同一条 `outing` 记录，普通的 15 分钟邀约单独结算。双方接受和改期时检查同一天同一个人的已约行程。问答只读。回邀界面、回复试听和纪念卡见 `friend_return_ui.gd`。Lily 的插花回邀按前一束花的情境从 `friend_cases.gd` 选专属题，`friend_canvas.gd` 在选画、成品和纪念卡上画同一幅海湾，英语按 `friend-art-配色编号` 去重。
- 规则测试 `friend_schedule_test.gd`、`friend_return_lines_test.gd`、`friend_return_test.gd` 用 `-- --smoke`。触控测试 `tools/coast_friend_return_test.gd` 用 `-- --coast --smoke`，加 `--visual` 生成 `output/friend_return/`。问答和新旧搭配另见 `world_context_test.gd` 和 `friend_game_test.gd`。

## 朋友的故事

- `friend_story_book.gd` 使用可缺省的 `extensions.friend_stories`。按人物编号字符串保存 `opened`（首次读信日）、`choice`（未回信为 −1，回复为 0 或 1）、`day`（回复日）、`read`（读后续日）与 `kept`（收礼日）。未发生的事件日期为 0。`Life.valid` 在出门记录通过后校验故事的编号、日期顺序与选择。旧档保留原有编号，家庭档不生成故事。
- `phase` 根据已有出门记录和好感判断第一封信。完成第二次出门的次日、好感至少 6 才能开启，已有更多出门经历的旧档可直接查看。首次读信后，剧情独立于最近一次出门记录。只读查询不写档。`respond` 只接受打开过的来信，英语按 `friend-story-人物编号-选项` 记录，回复日加两天可读后续。`collect` 校验已读后续、实际房间和时间，23 时起暂停，见面不占主动出门次数。
- `friend_stories.gd` 注册海岸版页面、各见面地点的次要动作和导航到达事件。`social.gd` 将待回复和待见面的故事显示在消息列表中，沿用故事的已读状态。未加入日历，不写入普通邀请收件箱。多人在同一地点时先选人。支持自由闲聊的 15 位街坊只回答自己的故事问题，问答和晨间开场都不标记已读。
- `friend_story_lines.gd` 和 `friend_keepsakes.gd` 共用人物编号和选项顺序。修改旧剧情时保留对应关系。`friend_story_ui.gd` 使用 5 × 4 头像图集，按 1–15、17–20、Alex 排列。变更角色外观时用 Godot 图形模式运行 `art/friend_portraits.gd`，再导入 `assets/coast/friend_portraits.png`。修改中文后运行 `python3 art/font.py` 再导入。
- 纯数据和存档测试 `tools/friend_story_lines_test.gd`、`tools/friend_story_book_test.gd` 用 `-- --smoke`。问答和模拟触控测试 `tools/world_context_test.gd`、`tools/coast_friend_stories_test.gd` 用 `-- --coast --smoke`。后者图形模式加 `--visual` 会在 `output/friend_stories/` 生成截图，其中 `art.png` 是 38 件纪念品的美术检查图。

## 我的生活

跨天回归入口为 `tools/coast_life_day_test.gd`，使用独立测试档预设婚后生活，覆盖穿搭、遛狗、钓鱼、冷藏、洗澡、配偶回家、共进晚餐、睡觉和重启后的早餐。运行参数与下方家庭测试一致。加 `--visual` 时，截图保存在测试目录的 `user://life_day/`。

- `extensions.gd` 注册日常、街坊和兴趣模块，`venues.gd` 保留各自的屏幕控制器。街上通过 `coast_ui.gd` 的时间菜单进入，在已入住的公寓也可以打开。退出时回到原场景。棋牌仍然只在港湾旅舍房间内触发。
- `daily_book.gd` 读写单人档的可选 `extensions.daily`。查看时沿用默认值，时间首次推进或玩家做出选择才创建状态。`Life.advance` 按跨过的整分钟边界计算饱腹、卫生、如厕、社交和娱乐变化。精力继续读取 `s.energy`。上班、用餐、跑步、骑行、打牌、约会和家具互动调用 `benefit`，睡醒调用 `rested`。体力满但仍有需求时可以进食或使用日用品。
- `daily_events.gd` 用季节存档种子和日期固定当天来信，逢五岁生日优先选生日聚会。记录回复日、来信编号与选项，同一天交接后仍可回看。`daily_skills.gd` 每门技能有两个练习和一份委托。英文步骤顺序完成后复核时间、精力和当日委托，再一次性结算。等级阈值为 3、7、12、18、25。心愿按编号去重，同一代每项只奖一次。
- `daily_legacy.gd` 保留上一代关系与技能的快照。70 岁且没有未成年孩子或待迎接的宝宝，二次确认后才可交接。先验证候选状态，再修改现有字典，存盘失败时还原。保留 `life_path.start=solo`，重置 `partner`。在 `first_date_book.gd` 入口和读档时均核对亲缘编号。JSON 会将数字解析为浮点数，亲缘和心愿判定要同时覆盖两种数字类型。
- `tools/coast_daily_test.gd` 使用 `-- --coast --smoke` 检查角色、需求、事件、委托、主动交接、拒绝交接、无子女家庭以及读档。加 `--visual` 输出到 `output/daily/`。测试须使用独立用户目录。

### 街坊生日野餐

- `daily_events.gd` 沿用来信编号 4，已答复的旧信仍能回看。新信从 `daily.gd` 转到 `picnic.gd`，原来的单击结算入口关闭。改到次日的请柬通过单独的按钮进入。若次日又抽中街坊生日，当天普通信改为分享面包，玩家本人的生日仍优先。
- `picnic_book.gd` 只在回复后创建 `extensions.picnic`。用 `sent` 限定最迟可约到次日，`day` 保存约定日，`who` 沿用 1 至 15、17 至 20。礼物编号依次为手写卡片 0、向日葵 1、草莓蛋糕 2，未选为 -1。改约次日不得覆盖当天的普通信。过期后保留各人最近一次收礼记录。代际交接时归档。
- `coast_guide.gd` 的 `PARK` 仍为公园导航终点。只有到达后才可开始，现场能切换到菜园。`picnic_stage.gd` 在独立视口内复用街坊模型、主角穿搭和动作，`picnic_decor.gd` 生成桌面、草地与礼物。`picnic_ui.gd` 用相机投影换算三支蜡烛的触点。吹到最后一支时复核日期、时间和现金，统一结算。当天回看合照时用已存的寿星和礼物重建场景。
- `neighbors.gd` 的 19 位街坊和 `social_chat.gd` 的 15 位闲聊对象共用礼物记忆。已有外出安排与昨日对话优先。仅打开档案或听英文不会消耗记忆，聊完才标记 `recalled`。
- 隔离用户目录下用 `--headless --audio-driver Dummy` 运行 `tools/picnic_book_test.gd` 和 `tools/picnic_chat_test.gd`，用户参数为 `-- --smoke`。`tools/coast_picnic_test.gd` 用 `-- --coast --smoke`，测试档种子 6 可在首日收到 Lily 的邀请。图形模式去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30` 和用户参数 `--visual`，截图保存在 `output/picnic/`。

### 街坊与家庭

单人档新增可选 `extensions.neighborhood`，保存访客、离开时间和每日互动记录。`family` 以 `who` 关联原约会对象，阶段依次为 `living`、`engaged`、`married`，记录婚期、预产日、生日、姓名和亲密度。保留 `life_path.partner=dating` 与旧合影，继承后禁止和父母约会。未写入此扩展的旧档仍有效。街坊外出结伴和熟悉程度按日期、时间推演。配偶通常 19:00 至次日 09:00 在家，共同活动后留家两小时，临时访客优先显示。

隔离回归脚本位于 `tools/`，包括 `coast_neighborhood_test.gd`、`coast_first_date_test.gd`、`coast_neighbors_test.gd`、`coast_crowd_test.gd` 与 `world_context_test.gd`。

## 兴趣爱好与衣帽间

- `pastimes.gd` 负责地点判定、计时、结算及 `extensions.pastimes` 校验。钓鱼与收菜增加 `meals`，节拍仅按点击计分。`pastimes_walk.gd` 负责室内外跟随，骑车暂停，满 50 米每天结算一次。
- `wardrobe.gd` 沿用 `extensions.wardrobe.style`。街景和室内调用 `apply_coast`，为主角单独复制材质，配饰绑定骨骼。六套衣服、四款发型、四种发色、五种配饰选项共 480 种组合，60 岁起逐渐灰发。
- `tools/coast_pastimes_test.gd` 和 `tools/coast_wardrobe_test.gd` 用 `-- --coast --smoke`，加 `--visual` 截图。衣帽间加 `--all` 可遍历所有搭配。

## 娱乐中心 · 抓娃娃

- 商业街北侧 `[128., -18., -1.]` 的空铺改为娱乐中心。地图 ID 24 只用于海岸导航，沿用原有 `Life.KEY`。街上的入口和室内的 Play 分别检查门位与机台距离，`arcade.gd` 接管独立页面和室内漫游，离开时还原街上位置与镜头。
- `arcade_stage.gd` 生成大厅、机台和抓爪，`claw_art.gd` 生成机内、公寓和目录共用的玩偶。`claw_round.gd` 用同一套 X/Z 坐标驱动俯视瞄准和三维动画，按水平偏差判定抓空、滑落或夹稳。进入出奖口并落到托盘高度才转为 landed。未完成的回合只存在内存中。
- `claw_prize.gd` 在首次落盘时写入 `extensions.claw_prize = {"fox":true}`，未获奖的旧档可以没有此字段。Take it 只提取展示并开启对话。问句与两种回答分别按 `arcade-where`、`arcade-fox-0`、`arcade-fox-1` 收录，沿用英语足迹的文本去重。
- `Layout.catalogue(s)` 在原有 34 件目录末尾按所有权追加 `maple_fox`。公寓室内、目录和词卡使用同一份清单。玩偶不能用钱购买，位置与旋转保存在 `home_layout.items`。读档时检查奖品、摆放和词卡进度，防止凭空解锁。
- 在隔离用户目录中运行 `godot --headless --audio-driver Dummy -s tools/coast_arcade_test.gd -- --smoke --coast`。另跑 `coast_home_prize_test.gd` 检查摆放和练习，`coast_guide_test.gd` 检查地图与问路。实渲参数同下方 Room English，输出依次在 `output/arcade/`、`output/coast_home_layout/`、`output/coast_guide/`。

## 娱乐中心 · 街坊八球

- `pool_furniture.gd` 生成三维球桌。大厅共用一套拾取范围、桌边站位与绕行逻辑。通过 `arcade.at_pool(g)` 检查后，`screen/arcade/pool` 打开 `screen/pool`。保留大厅，返回时仍在原处。海岸地图沿用娱乐中心 ID 24。
- `pool_table.gd` 使用 1000 × 500 的桌面坐标，白球编号 0。每秒 90 步，每步按发生顺序处理球与球、库边和袋口接触。`trace` 同时用于瞄准线和对手选球。`pool_match.gd` 在出杆前记下合法目标，全部球停稳后判定进袋次序、犯规和胜负。开球入黑重摆，之后无需报袋。
- `pool_ai.gd` 按目标、袋口和白球的接触点选择线路，等级影响选球、偏角和力度。重赛时根据已完成局数改变开球，同一杆的预览保持稳定。`pool.gd` 负责回合、暂停和输入，`pool_ui.gd` 与 `pool_art.gd` 共用触点和绘图坐标。暂停时停止物理和对手倒计时。
- `pool_book.gd` 仅在完整结算后写入 `extensions.pool_matches`。键为街坊 ID 字符串（Lily 20、Kai 3、Ben 15），记录最近比赛日 `day`、总场次 `played`、胜场 `wins` 和最快获胜的双方总杆数 `best`（未胜为 0）。旧档可缺此项，家庭档不写入。每人每天首次完赛给好感并写日记。英语问句和所选答句用 `pool-ask`、`pool-break-0` 或 `pool-break-1` 去重。未完局只存在内存。
- 在隔离目录用 `godot --headless --audio-driver Dummy -s tools/coast_pool_test.gd -- --smoke --coast` 检查进出门、触控、整局、自由球和读档。物理、规则与对手、存档分别运行 `pool_table_test.gd`、`pool_match_test.gd`、`pool_book_test.gd`，加 `-- --smoke`。四组均已加入海岸版构建检查。图形模式在用户参数追加 `--visual`，图像写入 `output/pool/`。

## 隐藏支线 · 退休球王

- `legend.gd` 控制相遇、邀约、带路和决赛回忆。`legend_actor.gd` 生成两张可复用网格，头部能独立转动。原有公园 ID 15 和娱乐中心 ID 24 不变。导航到公园仍可照看菜园。点老人或台词后走近，距离不足 1.46 米才可交谈。邀请后离开对话会移除公园障碍并清除寻路缓存，下一次进入娱乐中心时 Walter 在球桌旁等候。
- `screen/legend` 在公园复用海岸视口，在大厅复用室内镜头。玩家走近球桌后从 `screen/pool` 的名单进入支线。`legend_shots.gd` 提供三套单杆题面，沿用八球的击球、触控与固定步长物理。`pool_table.rails` 每杆清空，逐次记录球号和库边方向。按白球是否落袋、首次碰球、目标袋口和指定碰库顺序判定结果。辅助瞄准仍需玩家亲自出杆。
- `legend_book.gd` 在 `extensions.pool_legend` 保存最近推进日 `day` 和按顺序通关的 `cleared`。缺字段为尚未邀约，空数组为已相邀。每关记录首次通关那轮的尝试数 `shots` 和提示标记 `assisted`。未完的一杆不写入存档。三条记录即解锁蓝色巧粉、复练与故事回看。仅首次通关增加运动技能和纪念日记。邀请和三条击球提示分别用 `legend-invite`、`legend-shot-0` 至 `legend-shot-2` 收录，普通八球的 `pool_matches` 独立。
- 隔离用户目录下，运行 `godot --headless --audio-driver Dummy -s tools/coast_legend_test.gd -- --smoke --coast` 验证从公园到结局的实际交互，包括中途退出、重启后续关和重温。存档和物理分别跑 `legend_book_test.gd`、`legend_shots_test.gd`，加 `-- --smoke`。图形模式去掉 `--headless`，在用户参数追加 `--visual`，输出在 `output/legend/`。

## 隐藏支线 · 消失的富翁

- `donki_floor.gd` 在 `screen/donki` 内增加 `handover` 对话。三人随店铺进出，独立于 `Life.PEOPLE` 和职业编号。店内 `dest` 先保留原商品分区，后面三项对应收银台 Reed、熟食区 Tess 和旅行杂货区 Finn。点击人物或导览只会走向他们，走近才能触发。店员占位计入原寻路网格，对话退出恢复 Alex 和店内镜头。
- `handover.gd` 只接受当前页面上的选项，切换页面时清理旧触点。`handover_lines.gd` 管理证言、误答提示和两种结局。`handover_staff.gd` 每人缓存身体与头部两张网格，近景用独立材质柔化货架阴影。`handover_ui.gd` 和 `handover_art.gd` 绘制双语对话、便当与折纸船。
- `handover_book.gd` 在接受调查后才写入单人档的 `extensions.handover`。证言 `deli` 和 `travel` 顺序不限，两者齐全才可推理。`ending` 为 -1 表示未选，0 为柜台留餐，1 为送到码头。游戏日期超过选择日 `day` 才能收下谢信和纸船。回看不重复记录，存盘失败时恢复原状态。交接时随当代个人记录归档。支线只记日记和英语表达，不改工资、工作次数和商品。
- 使用隔离用户目录运行 `godot --headless --audio-driver Dummy -s tools/handover_book_test.gd -- --smoke`。海岸完整流程用 `tools/coast_handover_test.gd` 和 `-- --smoke --coast`，覆盖店内通行、两种收集顺序、重启续查和次日回信。桌面实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30` 和用户参数 `--visual`，输出到 `output/handover/`。商店原有功能另用 `tools/store_door_test.gd` 和 `tools/donki_test.gd` 验证。

## 隐藏支线 · 午夜末班车

- 海滨车站保留场所 14 和导览点 4，`art/visit_town.py` 与 `data/visits.json` 给列车模型增加 `activity=midnight`。与棋牌室共用 `venue_visit.at_activity` 检查场所、展品和距离。只有海岸版注册 `screen/midnight`。退出回到原展品旁。
- `midnight.gd` 处理选票、步行、收集线索和召车。`midnight_ui.gd` 绘制车票、双语线索和钟楼。点地名只带路，走近后才能互动。模型内的坐标、寻路目标、灯光和时钟独立于车站。`midnight_stage.gd` 在独立的 SubViewport 中复用海岸角色骨架及衣着，`midnight_town.gd` 合并街景和亮窗网格，`midnight_train.gd` 按行驶距离转动车轮和连杆。结束或中途离开时释放视口。
- `midnight_book.gd` 只在第一次答对广播后写入人生档的 `extensions.midnight`。上车时用季节种子和游戏日确定邮戳 `stamp` 和敲钟次数 `rings`，重启和跨天不重抽。依次记录 `boarded`、任意顺序的 `post` 和 `cafe`、`called`、`home`。召车后重开直接乘车，返程后重开查看纪念票。每步首次完成才记日记和英语表达。写入失败回滚，交接下一代时归档，旧存档可无此字段。
- 在隔离用户目录执行 `godot --headless --audio-driver Dummy -s tools/midnight_book_test.gd -- --smoke`。完整流程使用 `tools/coast_midnight_test.gd` 和用户参数 `-- --smoke --coast`。桌面实渲去掉 `--headless`，加入 `--disable-render-loop --fixed-fps 30 --resolution 1544x696` 和用户参数 `--visual`，输出到 `output/midnight/`。展品导览、棋牌室和司机班另用 `visit_test.gd`、`coast_bay_games_test.gd`、`coast_taxi_test.gd` 回归。

## 隐藏支线 · 神秘邻居

- 海岸版注册 `screen/dawn`。`dawn.gd` 在公寓 1、白沙滩 16 和灯塔岛 18 的导航终点旁按进度放置 Nell、Gus 或 Rowan，每次只放一人。三人独立于 `Life.PEOPLE`。换人时更新碰撞并清掉旧寻路网格。地图的金色地名复用 `route:`，对话的带路按钮复用 `guide.start`。仍需走近人物才能对话。
- `dawn_people.gd` 复用店员的近景头部骨架，归还徽章时更换 Rowan 的身体网格。`dawn_ui.gd` 绘制对话、可转动的素描及观鸟卡。`dawn_flock.gd` 在独立的 SubViewport 中渲染清晨的海面、灯塔与海鸥，提示序号跟随海鸥的屏幕坐标。离开对话释放视口，户外时钟无需调到清晨。
- 人生档可选字段 `extensions.dawn` 由 `dawn_book.gd` 校验。`stage` 从 0 到 5 依次表示未接、接下徽章、看到素描、认出灯塔岛、归还徽章、拿到观鸟卡。接下徽章时根据季节种子和游戏日确定 `birds`（3 至 5），跨天和重开保持不变。`choice` 完成前为 -1，结局 0 为素描，1 为记数。每步首次完成才写入日记和英语表达。存盘失败回滚，交接下一代时随个人记录归档。
- 在隔离用户目录运行 `godot --headless --audio-driver Dummy -s tools/dawn_book_test.gd -- --smoke`，换用 `tools/dawn_flock_test.gd` 验证三种海鸥布局。完整流程使用 `tools/coast_dawn_test.gd` 和用户参数 `-- --smoke --coast`。桌面实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696` 和用户参数 `--visual`。改用 `1024x768` 验证另一结局。截图输出到 `output/dawn/`，再次运行会覆盖同名截图。

## 隐藏支线 · 金字塔密室

- 海岸版注册 `screen/sun`。咖啡馆 0 在「更多」提供 `ext/cafe/tin` 和 `ext/cafe/wall`，云顶峰 20 与太阳金字塔 21 沿用原有停靠点和附近动作。地图里的「明信片」和「神秘邻居」可同时显示，各自调用原有带路功能。旧邮局只有一个场景，退出后回到前庭原位。
- `sun.gd` 借用海岸摄影机，按 `SunPyramid` 节点的实际位置加 20.5 米找到金色塔尖。把投影坐标换算到 UI 尺寸，落在瞄准圈内才允许拍照。拖动与左右按钮共用水平转角。回到街头时恢复人物和跟随镜头。`sun_ui.gd` 管理双语提示、回信和收件人确认，`sun_art.gd` 绘制缺角、完整卡面和纪念邮戳，存档无需保存图片。
- `sun_dial.gd` 画出两个独立的石盘，每转一次加 90 度，金线朝内时中心对应的半边点亮。`sun_room.gd` 与 `sun_room_art.gd` 在独立 SubViewport 中渲染旧邮局。首次开门后才能点柜台，重进跳过开门。室内暂停海岸主视口和水面倒影，离开时释放室内视口并恢复街景。
- `sun_book.gd` 校验人生档可选字段 `extensions.sun`。`stage` 从 0 到 5 依次为未接、读到提示、补全照片、打开石门、交出明信片、收到邮戳。阶段 2 保存 `left` 和 `right` 的四分之一圈数，初值为 1 和 3，两边为 0 方可开门。确认收件人后写入 `day` 和 `choice`，0 为咖啡馆，1 为登山客。游戏日大于投递日且来到对应地点才能首次领取。阶段推进才记日记与英语表达，转动与重读不重复记。保存失败回滚，交接时归档。
- 在隔离用户目录执行 `godot --headless --audio-driver Dummy -s tools/sun_book_test.gd -- --smoke`，再换成 `tools/sun_room_test.gd`。完整流程用 `tools/coast_sun_test.gd` 和用户参数 `-- --smoke --coast`。桌面实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696` 和用户参数 `--visual`。宽屏从石门回山顶，寄回咖啡馆。换为 `1024x768` 从咖啡馆直接出发，留给登山客。截图写入 `output/sun/`，两条路线共用文件名。

## 海边观星与星座收藏

- `stars.gd` 注册海岸版 `screen/stars`。只能从露营合影或四季相册进入。沿用 `Camp.today`、营地编号 17 和 18、`camp.here` 的 2.25 米范围。露营界面释放营地视口，在星图打开时继续暂停街景与倒影。回到相册仍暂停，退出或带路时恢复。
- `stars_patterns.gd` 用编号 0–2 表示风筝、茶杯、郁金香，3–5 表示帆船、鲸鱼、灯塔。路径按连线顺序排列，完成时再补轮廓。相对方向分八种，下一颗星的方向与颜色组合在所有未连星及三颗干扰星中必须唯一。触屏、鼠标和手柄共用 52 × 52 的选区。`stars_scenery.gd` 缓存天空、海岸和营地三层网格，`stars_ui.gd` 叠加亮星、连线和流星雨。
- `stars_book.gd` 校验人生档的可选 `extensions.stars.entries`。按发现顺序保存 `{who,id,day}`，同一天限同伴和岛屿各一。每对同伴与星图只记第一次，最多 114 条。相册会换照片，星图独立保留，交接时不归入 `DailyLegacy.PERSONAL`。按星图和同伴分别取第一条记录，英语足迹使用 `stars-shape-<id>`、`stars-tale-<who>` 去重。
- 当日营地内可以主动等待到 19:30。在 19:30 至午夜前或清晨 6 点前完成。新组合在连完最后一点时结算 10 分钟，存盘失败回滚。重复连线、回看、流星雨均免费。未完成的连线只保存在当前界面。流星雨按六幅星图是否收齐解锁，不新增存档字段。
- Godot 4.5.1 隔离用户目录下执行 `godot --headless --audio-driver Dummy -s tools/stars_book_test.gd -- --smoke` 和 `godot --headless --audio-driver Dummy -s tools/coast_stars_test.gd -- --smoke --coast`，后者加 `--winter` 换灯塔岛。桌面实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696 --rendering-method gl_compatibility` 及用户参数 `--visual`。冬夜组使用 `1024x768`。截图在 `output/stars/` 与 `output/stars_winter/`。从围炉合影直接进入观星的路径在 `coast_camp_test.gd -- --smoke --coast --winter` 覆盖。

## 海底探索与海洋生物图鉴

- `dive.gd` 注册海岸版 `screen/dive`。从兴趣爱好进图鉴，或从白沙滩的钓鱼面板直接下水。沿用 `CoastGuide.BEACH`（16）和钓鱼的地点判定，带路时、抛竿后都不能下水。从公寓出发时先退出房间，再走海岸路线。
- `dive_book.gd` 的 `ZONES`、`ROWS` 与 `dive_animals.gd` 的模型编号一一对应。0–2 在珊瑚花园，3–5 在海草林，6–8 在沉船湾。可自由换区，每区按编号找下一种。线索只描述外观，拍摄后才按 `dive-photo-<id>` 把带名称的完整例句写入英语足迹。
- 人生档的 `extensions.dive` 可缺省。`dates` 是九个首次拍摄日，`compass` 是领取罗盘的日期，0 表示未取得。同一区的日期按拍摄顺序递增或相同，领取日不早于任何照片。每张新照片用时 5 分钟，最晚于 23:59 拍完。开箱免费，存盘失败回滚。交接时保留全家图鉴，勿加入 `DailyLegacy.PERSONAL`。已领罗盘可重听练习，切换海域即结束，练习状态不存盘。
- `dive_stage.gd` 使用独立的正交视口，鱼群位置、触点和取景框使用同一坐标换算。`dive_decor.gd` 生成海床、水光、珊瑚、沉船和宝箱动画。`dive_ui.gd` 绘制双语线索、图鉴和罗盘。查看图鉴时只渲染一次透明缩略图，退出时恢复街景与水面倒影或公寓视口。
- 隔离用户目录下用 Godot 4.5.1 跑 `godot --headless --audio-driver Dummy -s tools/dive_book_test.gd -- --smoke` 和 `godot --headless --audio-driver Dummy -s tools/coast_dive_test.gd -- --smoke --coast`。完整流程实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696 --rendering-method gl_compatibility` 与用户参数 `--visual`。换成 `1024x768` 并追加 `--tablet` 检查平板。截图分别写入 `output/dive/` 和 `output/dive_tablet/`。

## 海岛露营

- `camp.gd` 注册海岸版 `screen/camp`。从时间菜单约人，预览不写进度。两个营地沿用地图编号 17 和 18，通过 `guide.start` 走到原有落点。带路结束后，在约定落点 2.25 米内才可操作。灯塔岛的 Rowan 在近身时优先，地图上的故事按钮保持原位。
- `camp_book.gd` 校验人生档的可选字段 `extensions.camp`。有约时 `pending` 记录 `who`、`site`、`day` 和 `step`。0 到 4 依次表示等待支杆、铺布、放烤串、取烤串和围炉聊天。每次正确操作独立存盘。火候指针、临时选项不存盘。可跨天，临近午夜不足 90 分钟时隔天继续，取消只清当前计划。
- 确认回答时把 `pending` 换成相册记录，保存失败则恢复结算前的状态。`album` 用「地图编号-完成日季节序号」做键，每格保存 `who`、`site`、`day`、`minute`、`choice`。同一天只能出现一张。学习记录使用 `camp-gear-0` 至 `camp-gear-3` 和 `camp-reply-人物编号-回应序号`。交接时把相册和行程归入上一代，保留英语记录。
- `camp_lines.gd` 按 `Life.PEOPLE` 编号查找 19 位街坊的故事。原有 `choices` 与 `replies` 的索引一一对应，改词时保留顺序。`camp_ui.gd` 把实际烤架的投影换算到画面触点。`camp_stage.gd` 和 `camp_decor.gd` 在独立视口渲染营地，光照按预计合影时间选白天、黄昏或夜晚。重看时使用保存的季节与时刻，角色穿搭沿用当前造型。全屏期间通过 `CoastStage.set_rendering` 暂停街景和水面倒影，离开时恢复。
- 用 Godot 4.5.1 在隔离用户目录运行 `godot --headless --audio-driver Dummy -s tools/camp_book_test.gd -- --smoke` 及 `godot --headless --audio-driver Dummy -s tools/coast_camp_test.gd -- --smoke --coast`。后者追加 `--winter` 可带 Lily 去灯塔岛，同时检查 Rowan 的入口。桌面实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696 --rendering-method gl_compatibility` 与用户参数 `--visual`。冬日用 `1024x768`。两组截图分别在 `output/camp/` 和 `output/camp_winter/`。

## Room English · 在家学英语

- `coast_home.gd` 的 `words` 状态复用布置镜头、模型和目录图集。使用 `home_words.gd` 处理点击、翻页、听词、猜谜和复习，`home_words_ui.gd` 投影当前家具的包围盒并摆放字母标记。图卡保留为遮挡、小物件和未摆放物品的备选操作。退出练习时恢复房间镜头和光照。
- `home_word_lines.gd` 中的每项对应 `Layout.catalogue(s)` 里的稳定编号。单词统一从 `Layout.english` 获取，内容依次为例句、中文译文和第一人称线索。新增物品时补齐三项并检查字号和换行。
- 可选的单人存档 `extensions.home_words` 以物品编号保存进度。位 1 为听词独立答对，位 2 为猜谜独立答对，位 4 为待复习。首次点错或看答案标记复习，下次首次独立答对后清除。例句经 `Learning.lock_in` 按 `room-word-<id>` 去重。样板间仅使用内存记录。进度与家庭资产一样保留到下一代。
- 使用隔离用户目录执行 `godot --headless --audio-driver Dummy -s tools/coast_home_words_test.gd -- --coast --smoke`。实渲时去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696` 和用户参数 `--visual`，输出到 `output/home_words/`。

## 海景公寓 · 改造与起居

- `coast_home_layout.gd` 沿用原布局，在 `extensions.apartment` 保存扩建、配色、冷藏及家电。扩建前验证通路，确认后扣款一次。编辑、寻路和碰撞同步扩至 38 × 36 格，保留原坐标。
- `home_living.gd` 管理改造和家具互动。`Daily.benefit` 更新需求与技能，过夜调用 `sleep_at(1)`。样板间不能消费或结算。
- `tools/coast_home_living_test.gd` 配合 `coast_home_layout_test.gd` 覆盖改造、互动、访客和读档，参数用 `-- --coast --smoke`。实渲追加 `--visual`。

## 海景公寓 · 自由布置

- 入口由 `coast.gd` 的 `enter_home(g)` 统一处理。单人档从时间菜单的「家与住宿」或 `housing.gd` 的 `furnish` 进入，入住后还开放 `ext/home/furnish`。进屋前清空导航，释放街道视口，出门重建街道。只在 `sim.is_solo()` 时生成自由布置模型，旧家庭档沿用 `coast_home_book.gd`、原有碰撞区和亲子活动。
- `coast_home_layout.gd` 管理 `extensions.home_layout.items`，以物品稳定 id 为键，值为左上角列、行和顺时针转过的 90 度次数组成的三元数组。默认 38 × 24 格，扩建后 38 × 36 格，每格 0.30 米。三处固定占地见 `FITTED`。地毯可以和活动家具叠放，不加入行走障碍。厨房、门口和初始站位要留空，提交和 `life.gd` 读档时均用 `coast_home_nav.gd` 检查从 `ENTRY` 到 `GALLEY`、`EXIT` 的完整路径。
- 未入住的样板间使用 `DEFAULT` 的深拷贝，只改本次室内预览。入住后优先读 `home_layout`，缺失时按 `decor.placed` 转换旧装修网格，避开新增固定设施，放不下的物品留在收纳里。读取时不回写，租约到期也保留布局。旧版装修挑战的三套方案、位置和进度仍由 `decor_layout.gd` 管理，两边共用 `decor.owned` 和 `decor.theme`。
- 自由布置目录、选中名称、摆放和收纳反馈、房内互动统一从 `Layout.english(id)` 取英文名。选中物品后点喇叭才调用 `g.speak`，不改变布置、金钱或时间。英文卡片遇到较长的双词名称会按空格换行。
- `coast_home_editor.gd` 的 `pick`、`cursor` 和拖动手指编号仅在本次编辑中有效。`put`、`store` 通过 `Layout.apply` 先核对入住资格、占地和通路，再按所有权决定是否调用 `sim.pay`。首次买入时把所有权和新位置一起保存，取消、预览、摆放失败和取出已购物品不扣款。成功后按实际摆放重建寻路网格。如果 Alex 被挡住则回到入口。做饭与休息见 `coast_home.gd` 的 `nearby` 和 `use_item`，使用 `meals` 与 `advance`，不沿用亲子活动的每日奖励。
- 新增家具时补齐 `decor_layout.gd` 的 `FURNITURE`、`decor_room.gd` 的模型和 `Layout.PAGES`。厨具用 `KITCHEN`、`size_for` 与 `coast_home_furniture.gd` 的 `_unit`。每件物品合并成一份网格，房间与一次渲染的目录图集共用。浴缸、马桶、电脑桌和跑步机另见 `Layout.EXTRA`。当前图集为 5 × 7，四个分页各最多 9 件，扩容时同步检查图集行列、目录命中区、全部旋转方向和手机横屏布局。
- `godot --headless --audio-driver Dummy -s tools/coast_home_layout_test.gd -- --coast --smoke` 覆盖试摆、触控、购买、收纳、通路、旧档、重启和室内行为。旧家庭档与原装修挑战另跑 `coast_home_test.gd` 和 `decor_test.gd`。实渲去掉 `--headless`，加 `--disable-render-loop --fixed-fps 30 --resolution 1544x696` 和用户参数 `--visual`，输出到 `output/coast_home_layout/`。

## 街头英语 · 和路人打招呼

- `coast_neighbors.gd` 只在单人档更新 `coast_crowd.gd`。12 条步行环线共 108 个临时路人，沿用海岸大道原有行人流和具名居民的日程。临时编号只用于当前人群的 `passer:<id>` 命令，不写入街坊目录、好感、学习记录或存档。
- `LOOPS` 每行记录未弯曲街道网格上的两个对角、人数和带方向的速度。按路程取样后统一用 `Bay.along` 贴合路面。改路线时避开机动车道、入口和固定障碍，同步检查 `tools/coast_crowd_test.gd` 的全路线采样。人流按游戏内分钟和雨天调整，早晚干燥时部分角色使用跑步姿态。近处优先给 Alex、具名角色和已有行人让路，挡住镜头时临时隐藏。
- 每隔约 0.18 秒按距离和视锥筛选，远处只推进路程。三档画质分别最多复用 6、10、14 个新增骨骼，远处降低更新频率。复用 `coast_motion.gd` 和两个 `mini_walker` 模型。`assets/coast/actors.gdshader` 的 `street_coat` 与 `street_hair` 只在新路人的材质上赋色，原角色保留默认颜色。调整 `CAP` 时检查颜色表和最大同屏数量，释放街景时清掉骨骼引用。
- `coast.gd` 的 `nearby()` 最后才检查步行状态下 2.35 米内的可见路人。`coast_ui.gd` 的按钮、键盘和手柄共用 `primary(g)`，打开前再次检查当前动作，保留导航、过街、门店、棋牌桌、剧情和街坊的优先级。首次交谈时安装 `coast_crowd_chat.gd` 的 `screen/coast_passer`，复用街景镜头与原路人，返回时恢复主角、镜头和暂时隐藏的模型。
- `MEETINGS` 的每行依次放双语提问、合适的回答、干扰项、路人的回应和中文提示。前 8 组按路人编号与天数轮换，另有落日和雨天各 1 组。增加情境时同步改 `open` 的选题范围和测试。选项按实际位置核对，字幕开关只影响本次对话，点按钮才发音，重复提交不结算任何奖励。
- `godot --headless --audio-driver Dummy -s tools/coast_crowd_test.gd -- --coast --smoke` 检查每 0.125 米的路面、三档角色上限、天气与时段、触控重试、互动优先级和返回后存档不变。按家居测试相同参数开启 `--visual` 后输出到 `output/coast_crowd/`。另跑 `coast_neighbors_test.gd` 和 `coast_test.gd` 确认具名街坊与旧家庭互动。

## 港湾旅舍 · 棋牌室

- `art/visit_town.py` 的 `game_lounge` 将棋桌、棋子、座位、地毯和木隔断一起生成到旅舍的 `visit.glb`。`data/visits.json` 在 `inn` 原有五项之后增加 `activity` 为 `bay_games` 的参观点。每次调整位置须同时核对站位、通路、碰撞与近看镜头。
- `venue_visit.gd` 复用室内点物、步行和导览。只有近看旅舍棋桌、主角确实在桌边时，才显示「坐下玩一局」并允许进入 `screen/bay_games`。时间菜单、街区地图和公园均无独立棋牌入口。`bay_games.gd` 只在对局页推进电脑回合。打开玩法和暂停页都要冻结，退出未完对局不结算。离桌调用 `resume_walk`，原地恢复人物和旅舍大厅。
- `bay_board.gd` 管理五子棋和黑白棋的合法落点、胜负、自动跳过及电脑选点。悔棋恢复玩家落子前的完整状态。`bay_games_ui.gd` 绘制棋盘、翻子动画和最后一手，终局回看用最终颜色。`bay_mahjong.gd` 处理四家摸打、响应优先级和杠后补牌，`bay_mahjong_rules.gd` 判胡、算听牌并给出弃牌建议。`bay_mahjong_art.gd` 和 `bay_mahjong_ui.gd` 负责牌面与触控。
- `bay_game_book.gd` 校验可选的 `extensions.bay_games`。三种游戏的稳定键为 `gomoku`、`reversi`、`mahjong`。分别保存总局数 `played`、胜局 `wins`、和局 `draws`、最近游玩日 `day` 和最近获胜日 `won`。结算只执行一次，分别推进 10、15、20 分钟。每种游戏每天第一次完成写日记，每天首胜给 5 经验。搬进旅舍后战绩和旧日记保留，英语表达沿用 `park-game-<kind>` 去重。无现金输赢。
- 规则测试 `bay_board_test.gd`、`bay_mahjong_test.gd` 用 `-- --smoke`。室内交互与完整对局用 `godot --headless --audio-driver Dummy -s tools/coast_game_table_test.gd -- --coast --smoke` 和 `tools/coast_bay_games_test.gd`。前者检查旧公园入口失效、进门点桌、近看、返回原位和前台不误触。后者覆盖从街区地图步行到旅舍、沿室内导览入座、暂停与放弃、落子与悔棋、四家麻将、终局回看、再玩一局和读档。按家居测试相同参数开启 `--visual` 后输出到 `output/bay_games/`。

## 第一次约会

- `first_date_book.gd` 负责存档和关系变更。只对人生模式、未育且无随行人的 Alex 开放。成年角色编号固定为 1–15、17–20，保留 Ruby 的 16。增加街坊时须明确加入 `ADULTS` 并提供两条中英文分支。先完成对应的朋友故事并收下纪念品，好感达到 15 才能约会。只读查询不创建扩展数据。
- 可缺省的 `extensions.first_date` 包含一份 `active`、各人最近选择做朋友的日期 `friends`、首张合影 `memories`。后两者按人物编号字符串索引。未决定时允许中途退出。只有 `decide(true)` 才能从约会结束后的 `decide` 进入 `dating`，并同步 `life_path.partner`。取消、保持友情或结束关系后，次日可再次表达心意。`Life.valid` 校验角色、收礼日、邀请日、约会日、相框及关系是否相符。旧家庭档不产生新数据。
- `first_date.gd` 注册 `screen/first_date`。双方同意后进入 `accepted`，选今天或明天进入 `booked`。日历从当前约定生成一行，不写入普通来信。16:00–18:30 可在白沙滩开始。只有带 `first_date` 标记的导航到达时自动打开，自己走到时显示一个附近动作。约会与普通出门记录相互独立。
- `first_date_lines.gd` 按人物编号和选项顺序提供对白与照片标题。`finish` 检查地点、日期、时间和选项，拍照才推进 30 分钟，记录 `first-date-人物编号-选项` 英语和日记。首次与该角色拍照加 3 点好感。首张照片只存 `day`、`choice` 和 `frame`，由 `first_date_stage.gd` 与 `first_date_ui.gd` 重绘，不向系统相册写图片。重约不会覆盖首张照片。闲聊编号 0–14 映射到人物 1–15，只能回答本人的关系、约定和首张合影。
- 数据与存档测试 `tools/first_date_lines_test.gd`、`tools/first_date_book_test.gd` 用 `-- --smoke`，英语问答和模拟触控测试 `tools/world_context_test.gd`、`tools/coast_first_date_test.gd` 用 `-- --coast --smoke`。最后一项以图形模式追加 `--visual`，截图在 `output/first_date/`。修改中文后运行 `python3 art/font.py` 再导入。

## 每日特饮 · 0.25.0 开发中

- `cafe_special_board.gd` 在 `screen/cafe_paths` 内展示上架和反馈。条件是已完成人生模式的研发班。解锁、选款、切换方向相互独立。店外从职业中心执行 `go_special`，抵达后重新打开特饮页，由玩家确定是否上班。
- `cafe_special_book.gd` 维护可缺省的 `extensions.cafe_special`。上架时记录 `day`、配方 `index` 和当时的接待班序号 `start`。同日首杯售出前可以替换或撤下，撤下的索引为 −1。读取时按日期判断是否在售，过期不写档。`sold` 只统计当日结算的接待杯数。数组 `sales` 和 `perfect` 按原四款研发情境顺序累计销量和首次做对杯数。增加配方需兼容已有数组与编号。
- `cafe_special_lines.gd` 根据第一单的顾客和特饮编号生成订单副本。保留原点心和额外要求，配方引用 `cafe_lab.gd`。不向普通商品表写入新 ID。`cafe_special_order.gd` 在接待班原计薪回调中先更新交班本，再按 `start + sold + 1` 校验接待班序号并记一杯。`last` 保留最近售出的配方编号、日期、顾客、补救类型和接待班序号。仅在序号与当前交班本一致时还原特饮订单。首次做对的试喝评价以 `cafe-special-编号` 收录，额外表达和班前练习分别去重。
- `world_player.gd` 让 Mia 回答当日菜单、销量和最近评价。`world_context.gd` 识别完整特饮名称，`learning.gd` 只在店内显示仍有效的预览链接。特饮在 `cafe_menu.gd` 通过独立的 `tab:3` 核对上架日、配方、房间、营业时间及余额。手动确认后每杯 $7，发出 `menu_purchase`，增加一杯随身饮料。自购不增加接待销量，不替换常规饮品偏好，不计独立英语点单。
- 用 `tools/cafe_special_book_test.gd -- --smoke` 验证存档、锁款和班次去重。用 `tools/coast_cafe_special_test.gd -- --smoke --coast` 检查七个游戏日的触控流程，图形模式追加 `--visual` 后截图在 `output/cafe_special/`。问答及购物回归见 `world_context_test.gd`、`trade_test.gd` 和 `trade_solo_test.gd`。

## 咖啡馆晋升方向 · 0.25.0 开发中

- `cafe_paths.gd` 注册 `screen/cafe_paths`。只向已入职且达到咖啡师职级的单人人生开放。咖啡馆、职业中心和首次晋升的接待班工资单共用入口。店外通过职业中心的 `go_paths` 导航，到店后仍需手动开班。关闭进行中的班次会丢弃临时选择，关闭成果册回到已选方向。
- `cafe_path_book.gd` 负责可缺省的 `extensions.cafe_paths`。首次选择才创建记录。切换只保存 `active`，`lab` 和 `lead` 分别累计完成班数 `shifts` 和一次全对班数 `perfect`。旧档没有 `careers.barista` 时按三单一班折算，满九单可选方向。旧家庭档不开放。
- `last` 在首次完成前为空。完成后写入 `path`、从 0 开始的情境编号 `index`、游戏日期 `day`、咖啡馆总班次序号 `serial` 和按三步排列的重试标记 `issues`。各方向按自身班数轮换四个情境。成果册从班数推导解锁项，不单独存配方。保留 `cafe_lab.gd`、`cafe_lead.gd` 和 `cafe_path_lines.gd` 的对应顺序，扩充时同步调整轮换、成果册、校验和测试。
- 最后一项提交后通过 `settle_shift` 结算一次，三个步骤各计一项。工资、职级、体力和每日名额共用 `barista`。保存前执行 `Book.finish`，三项首次通过额外奖励 Mia 好感 1 点。第二项首次通过按 `cafe-path-方向-编号` 收录表达。原接待交班本、商品编号、点心袋和购买记录保持独立。
- `social.gd` 用班次序号区分同日复盘，区分接待班和方向班。仅 Mia 回答晋升方向相关问题。最近的方向班与咖啡馆总班次序号一致时，普通提问复盘这班。明确询问 `service shift` 时读接待班交班本。
- `tools/cafe_path_book_test.gd` 和 `tools/cafe_path_tasks_test.gd` 使用 `-- --smoke`。模拟触控的 `tools/coast_cafe_paths_test.gd` 和问答测试 `tools/world_context_test.gd` 加 `--coast`。图形模式下给晋升方向测试追加 `--visual`，截图保存在 `output/cafe_paths/`。

## 和 Rosa 处理工单 · 0.25.0 开发中

- 公共图书馆编号 9，Rosa 好感编号 10。`venue_visit.gd` 的 `JOBS` 表把图书馆、旅舍、车站大厅的按钮接入原职业中心。程序员的职业键是 `developer`。单人人生在 `developer.gd` 中创建 `developer_support.gd`，共用英语选项、求助确认与工资单，原家庭路径仍按旧工单工作。
- `data/tickets.json` 的原八张工单保持不变，按职业已完成班数轮换。编号从 101 开始。`developer_lines.gd` 的 `CHANGES` 以同一顺序给出每张工单的新门槛和英语题。确认变更后在副本上应用新规则，编辑器从原门槛开始。测试包括新门槛、两侧相邻数值和旧门槛，按数值去重。金额按分、行李按半千克取相邻值。增加工单时要保留旧编号与轮换进度，先调整读档校验及对应测试。
- `extensions.developer_coaching` 可缺省。只在交付后用 `developer_coaching.gd` 写入日期 `day`、有记录的班数 `shifts`、最近工单索引 `ticket`、是否考核 `exam`、累计通过次数 `passes`、去重的重试步骤 `issues` 和三项求助标记 `help`。重试键按流程为 `brief`、`change`、`edit`、`review`、`report`，求助位置依次对应变更、编辑和评审。已上过开发班的旧档从原职业进度继续。
- 接单、测试、上线说明按原三项结算。考核五步均独立首次通过时，程序员职业积分额外 +1。考核通过，或上一班重试、求助后本班独立全对，Rosa 额外好感最多 +1。独立首次答对变更、评审、上线说明时按 `developer-ticket-索引-步骤` 收录表达。复盘消息优先练习第一次出错的步骤。`developer_ui.gd` 提供考核说明、工资单、工单回看，`world_player.gd` 只让 Rosa 回答这份工单的相关问题。
- `tools/developer_book_test.gd` 和 `tools/developer_rules_test.gd` 用 `-- --smoke` 验证读档、积分和规则。模拟触控的 `tools/coast_developer_test.gd` 和问答测试 `tools/world_context_test.gd` 加 `--coast`。图形模式下给开发班测试追加 `--visual`，截图在 `output/developer_coaching/`。

## 和 Ben 出车 · 0.25.0 开发中

- 海滨车站编号 14，Ben 好感编号 15。`taxi.gd` 在单人人生中创建 `taxi_dispatch.gd`，同 `service_dialogue.gd` 和 `service_ui.gd` 共用英语选择、求助确认和工资单。普通班按职级接 1 或 2 单。考核班调用 `start` 时传入第四个参数 `assessment=true`，固定三单，顺序为改道、加站、赶火车。
- 载客开完第一段路，清除预选方向，停车听请求。`target` 是当前导航点，`destination` 是最终下车点。改道替换终点，加站在 `via` 停靠后恢复导航，乘客留在车内。赶车时 `limit` 为已走路段数加当前路口到车站的最短路段数。接客路程和停留时间不计入。
- `extensions.taxi_coaching` 可缺省，整班完成才由 `taxi_coaching.gd` 写入最近日期 `day`、已记录班数 `shifts`、本班是否考核 `exam`、累计通过次数 `passes` 和最近一班的 `trips`。每单记录 `kind`（`change`、`via`、`train`）、`variant`、`pickup`、`original`、`stop`、`steps`、`limit`、`help` 和去重的 `issues`。问题键 `request`、`update`、`late`、`reply` 分别表示重选目的地、途中重答、绕路超限、下车重答。保持 `taxi_lines.gd` 中的情境键和题目索引稳定，供 `taxi_ui.gd` 回听及 `world_player.gd` 问答使用。
- 常规成绩每单只计上车和下车两题。考核全程无求助、无失误，`score("taxi")` 额外加 1 分。通过考核可额外获得 1 点 Ben 好感。上一班出错或求助过、本班独立全对，也能获得这点好感。两项奖励不叠加。途中请求首次答对且该单未求助时，`Learning.lock_in` 用 `taxi-ride-情境键-题目索引` 去重。
- `tools/taxi_book_test.gd` 和 `tools/taxi_routes_test.gd` 用 `-- --smoke` 测读档、积分、表达和路线。出车流程 `tools/coast_taxi_test.gd` 及问答 `tools/world_context_test.gd` 加 `--coast`。图形模式下给出车流程追加 `--visual`，截图在 `output/taxi_coaching/`。

## 和 Olivia 值前台班 · 0.25.0 开发中

- 旅舍大厅 `visit_job` 复用 `ext/inn/jobs`。职业中心按原排班规则启动 `hotel.gd`。单人人生启用 `hotel_support.gd`，旧家庭路径保留原分房玩法。正常完成三单才调用一次结算，退出不写记录。
- `hotel_lines.gd` 的固定键由 `hotel_coaching.gd` 的 `GROUPS` 分为入住、预订变更、投诉换房。每组抽取一个情境，避开最近一班。最佳回复放在首位，显示时随机打乱。新增情境时保持原键稳定，并同步对应的原单、房态与讲解。
- `original` 是接待当下的原单副本。改订预填当前房号、晚数、房卡和早餐。换房保留原床型、景观、价格及入住信息。成功换房后原房移交清扫或维修，新房标记入住。房号和房态仅在当前接待中有效，不改变玩家住处。
- `extensions.hotel_coaching` 可缺省，包含日期 `day`、累计记录班数 `shifts`、三组情境键 `cases`、问题 `issues`、求助 `help`、本班是否为考核 `exam` 及累计通过次数 `passes`。空串、`reply`、`room`、`both` 分别表示首次通过、英语重答、房单更正、两者皆有。只有房单更正影响每位客人的 $3 奖金。求助、重答或改错都会失去当班考核加分。首次独立答对的英语句子用 `hotel-desk-情境键` 去重。
- 与收银班共用 `service_dialogue.gd` 和 `service_ui.gd` 处理对话、求助、考核说明和工资单。各职业通过 `career_progress.gd` 的 `ASSESSMENTS` 和 `careers.gd` 的 `COACHES` 分别注册存档与界面。考核在工资核算后、晋升和写档前计分，`score("hotel")` 只加旅舍通过次数。Olivia 对应场所编号 3、好感编号 4。复盘消息按班次保存，问答只读最近一班。
- `tools/hotel_book_test.gd` 和 `tools/hotel_rooms_test.gd` 运行参数为 `-- --smoke`。触控流程 `tools/coast_hotel_test.gd` 及问答 `tools/world_context_test.gd` 加 `--coast`。图形模式下给前台流程追加 `--visual`，截图在 `output/hotel_coaching/`。

## 和 Kai 上收银班 · 0.25.0 开发中

- 生鲜超市的单人人生收银班使用 `cashier.gd`、`cashier_support.gd`、`cashier_lines.gd` 和 `cashier_ui.gd`。职业中心在已录用、人在超市、距下一职级 1–3 分且排班允许时，才可用第四个参数 `assessment=true` 开考。普通班和旧入口默认关闭考核。
- 小票、钞票、帮助提示、待答问题和待记的表达只存在本次班中。问题类型为 `missing / extra / coupon / short / over`。每位顾客每类最多触发一次英语对话，正确回答后仍由玩家修正交易。题库将最佳回复放在首位，显示时打乱，情境题按扫码、收款、找零各抽一道。新题追加在对应组末尾，保持已有序号稳定。
- `extensions.cashier_coaching` 是可选记录，旧档无需补写。完成班次后，`day` 记最近日期，`shifts` 记启用该功能后的班数，`issues` 和 `help` 各按顺序保存最近三笔的问题列表与求助标记。`exam` 为本班情境题首次答对数，普通班为 −1。`passes` 是累计考核通过次数。
- `career_progress.finish` 先用原职级结算工资，再调用 `before_save`，最后计算晋升并存档。原始 `points = shifts + perfect` 保持不变，收银员通过 `score("cashier")` 另加累计考核通过次数。三笔无误、三道题首次答对且全程独立才通过。通过考核或上次有失误而这次独立全对，Kai 额外好感最多 +1。未求助时首次答对的回复通过 `Learning.lock_in` 去重，标识以 `cashier-repair-` 或 `cashier-exam-` 开头。
- `social.gd` 用当班首个问题生成复盘留言，`world_player.gd` 只让 Kai 回答收银复盘。存档和工资测试用 `tools/cashier_book_test.gd -- --smoke`，触控流程和问答测试用 `tools/coast_cashier_test.gd`、`tools/world_context_test.gd` 加 `-- --smoke --coast`。图形模式下给收银测试追加 `--visual`，截图在 `output/cashier_coaching/`。

## 和 Mia 搭班 · 0.25.0 开发中

- `cafe_shift.gd` 沿用 `screen/cafe_shift`，从第二次接待起先进入可跳过的班前练习。首次升职后可以换技能。每类订单避开上次的客人。工资单与职业中心可打开只读的 `screen/cafe_journal`。练习和交班本由 `cafe_coaching_ui.gd` 绘制。
- 只在人生模式的接待班写入 `extensions.cafe_coaching`。旧档允许没有该字段。`day`、`shifts`、`together` 分别是最近接待日、接待班数和搭班成功次数。`guests`、`issues`、`hits` 按点单、改口、售后排列，保存上班客人名、补救类型及累计一次成功数。空字符串表示一次通过，`reply`、`tray`、`both` 区分英语回应、配餐和两者都需补救。客人名同时是 `cafe_coaching_lines.gd` 的稳定键。扩充订单时同步维护 `GUESTS`、`CASES`、头像和练习，保留旧键。
- `career_progress.finish` 核对资格并计算工资后，在保存和发出事件前调用可选的 `before_save`。接待班在这里写入技能记录。班前答对且对应订单一次成功才给 Mia 额外好感和英语足迹，表达以 `cafe-coach-客人名` 去重。职业积分仍是班数加满分班数。原配方班没有此回调。
- `world_player.gd` 只让 Mia 读取交班记录，问答不写档。`social.gd` 按接待班次区分补救留言。测试见 `tools/coast_cafe_coaching_test.gd` 及 `tools/world_context_test.gd`，均使用 `-- --smoke --coast`。

## 咖啡馆店内活动 · 0.24.0

- `art/coffeeroom.py` 生成室内 `room0.glb`。移动家具时同步调整 `cafe_floor.gd` 的坐标和行走边界。摇杆碰撞和点地寻路复用同一套判断，实景任务保持原吧台镜头。空闲页和收起更多菜单的场所页都可以移动。
- `cafe_store.gd` 负责场内入口。`cafe_items.gd` 通过 image 字段引用 `assets/venues/cafe/menu/` 下的具名资源，饮品在 `drinks/`，点心在 `pastries/`。菜单、点心袋和接单托盘共用图片，商品编号与图片位置独立。饮品 0–6 复用交易报价和背包 coffee 数量。点心 7–11 使用 `extensions.cafe_pastries` 的字符串键和份数，每种 0–999。图文付款只发 `menu_purchase`，不触发英语学习奖励。Mia 聊天中看图会保留未发送的草稿。
- `cafe_guest_chat.gd` 与 `cafe_guest_book.gd` 使用 `extensions.cafe_guests`。键 0–2 对应 Lars、Nina、Miles，存游戏日 day 和建议 pick（−1、0、1），不写聊天原文。陌生客人与原街坊的记忆独立。旧档可缺少两项新字段。
- `cafe_shift.gd` 从 9 份订单中按情境各取一份。托盘仅在本班有效，不消耗个人背包。完成 3 单后调用一次 `settle_shift`，和配拿铁班次共用工资、晋升与每日上限。

## 咖啡馆连续语音 · 0.24.0

- `cafe_voice.gd` 只在咖啡馆内、Mia 柜台页、玩家主动进入时接管语音。准备阶段只请求权限和预热识别。跟踪本轮系统朗读 ID，播报结束或被跳过后留 260 毫秒静音，再启动单轮识别。失焦、切页、暂停、退出和请求取消时停止收音。连续两轮空结果暂停，单轮录音上限 12 秒。
- `MapleVoice.java` 提供 prepare_mic、listen_cafe 与 partial_text。安卓实时字幕只用于显示。Mac 语音助手的 --prepare 只请求授权，--cafe 做单句停顿检测。都不保存录音文件。语音输入仍与手动单句录音共用同一个取消和轮询入口。
- `cafe_voice_turn.gd` 用既有规则识别点单、追问、改口和取消。堂食或带走只影响复述和核对页，不改变报价。只对模型发送未被规则处理的闲聊，最多等 8 秒。模型输出不能修改订单。口头确认不调用 commit，付款继续使用既有手动购买入口。语音交谈不写入个人偏好，成功购买仍保存上次的饮品。
- `cafe_voice_ui.gd` 绘制语音近景。`story_stage.gd` 的 voice_turn 仅在连续语音期间覆盖角色的默认交替说话动画。

## 咖啡馆多轮点单与跨店复习

- `cafe_dialogue.gd` 只保留当前饮品草稿。咖啡馆的购买请求通过 `trade_parser.gd` 的可选参数保留缺失的杯型与冷热。询价、修改和普通练习沿用报价逻辑。冷萃只接受冰饮。场景练习可比较咖啡请求的实际内容，不创建订单。
- `conversation.gd` 记录本轮展开的提示和整单使用过的最高级别。重听问题不加提示。中文、关键词和完整例句依次为 1、2、3，独立作答为 0。语音识别结果和例句只进入输入框。订单通过 `trade_checkout.gd` 在相应店内确认，独立完成后按最终收据匹配练习卡。
- `extensions.learning.cafe` 可缺省。只保存次数、游戏日、帮助级别和复习进度。第一次在咖啡馆结账后，从面包房到花店再回到咖啡馆轮换。独立完成按 1、3、7、14、30 个游戏日拉开间隔，借助提示在次日重试。未到期或其他店里的订单不推进复习。
- `tools/cafe_dialogue_test.gd`、`tools/cafe_progress_test.gd`、`tools/cafe_flow_test.gd` 分别覆盖语句、存档和完整操作。使用 `--headless --audio-driver Dummy -s tools/cafe_flow_test.gd -- --smoke --coast` 跑流程，录音步骤用模拟识别结果，不访问麦克风。

## 英语足迹、旅行和资产

沿用原来的场所菜单和手机分页。街景只保留原有操作按钮，学习入口放在游戏手机和表达手册里。新场所通过 `venue_actions.gd` 接入，`scripts/features/learning.gd` 负责注册场所动作和返回路径，`learning_ui.gd` 绘制学习页面。从旅行进入当地练习时保留目的地，退出练习后先回现场。

| 模块 | 内容和状态 | 可监听的事件 |
| --- | --- | --- |
| `learning_book.gd` | `data/expressions.json` 的 25 个场景与 `extensions.learning` | 通过 `learning.earn` 记录额外表达，沿用去重和奖励检查 |
| `estate.gd`、`estate_book.gd` | `extensions.estate` 保存地契、布置、菜地、宠物、餐厅和寻宝进度 | `estate_unlocked` 携带 `deed, count`，`estate_served` 携带 `dish, cash, served` |
| `journey.gd`、`journey_stage.gd` | `data/journeys.json` 与 `extensions.journey.log`，每条印章存首次完成日和独立完成标志 | `journey_completed` 携带 `region, task, id, clean` |
| `wardrobe.gd`、`wardrobe_style.gd` | `extensions.wardrobe.style` 只在确认穿着时写入，`soundscape.gd` 读取 `s.soundscape` | 更改场景后按保存的外观重建人物 |

保留旧版 `s.book` 的编号。新题在 `known` 下用字符串编号 0 至 4999 存第一次掌握的游戏日。规则为「地点索引 × 200 + 题目索引」。发布后保持地点、题目顺序和每地容量不变。扩充新内容时先准备新编号或迁移逻辑。修改 `tools/make_expressions.py` 后重新生成，再运行 `python3 -B tools/check_expressions.py` 对照旧问答去重。

自定义表达、Ruby 和旅行的额外奖励用 `bonus` 保存英文、中文和游戏日。学习状态还包括 `custom`、`reviews`、`saved`、`people`、`bookdays`。在 `Life.valid` 和对应模块内校验新增字段，允许旧存档缺少新字段。地契只能向上提升，避免因为内容更新导致已领资产消失。

`conversation.gd` 处理角色记忆、意图和订单。模型只能输出对话文本。新增交互时在游戏逻辑中复核场所、价格、库存并让玩家确认。不要把模型生成的文字作为指令执行。`maple_voice.gd` 在 Android 调用 `MapleVoice`，在 Mac 使用包内的 `maplechat` 和 `voice/maplelisten`。退出、切换角色和中断录音时要取消未完成请求。

### 安卓海岸版离线模型

0.23.0 引入单独安装的 Qwen3-4B，至 0.30.0 仍随 APK 提供 Qwen2.5-0.5B 备用。**0.31.0（35）起，安卓海岸版只读取本应用私有目录中的 Qwen3-4B。** 普通安卓包和 Mac 版沿用原有小模型流程。

- 手机已有模型时，使用包名 `com.ubes.maplebay.coast` 和原签名的 APK **覆盖安装**。不要卸载或清除数据。模型路径为 `no_backup/Qwen3-4B-Q4_K_M.gguf`，大小 2,497,280,256 字节（约 2.5 GB）。应用通过 `getNoBackupFilesDir()` 访问，不能共用其他应用的私有目录。旧版残留的小模型不会被读取或删除。
- 通过本机脚本升级前，先退出游戏，将目标 ADB 序列号写入本机 `.tools/install-device`。运行 `./安装海岸版.command` 时，脚本检查手机上的模型摘要。摘要一致时无需电脑端权重，也无需重复传输。脚本备份存档、覆盖升级并核对 APK 和存档。仅备份用 `--backup-only`，不操作模型。
- 手机缺少模型或摘要不符时，先运行 `python3 -B native/fetch.py --model-only`，在 `.tools/voice/` 准备并校验固定版本的权重。已安装 0.23.0 及以上、支持 `run-as` 的海岸调试包可执行 `./安装海岸版.command --model-only` 单独补装。脚本通过 SHA-256 核对手机端临时文件后才改名替换，传输中断保留原文件。
- `MapleVoice.ask` 检查文件存在、可读且长度匹配。检查不通过时返回 `model_missing`，界面提示安装 Qwen3-4B。低内存或生成失败返回 `model_error`，按对话场景使用预设回复或提示暂时不可用。空回复会释放模型并等待 60 秒才允许重试，取消请求不重试。切后台或闲置 90 秒释放推理模型。
- `./build.sh --coast` 不下载聊天权重，保留 Vosk 英语识别和本地推理库。`native/package.py` 拒绝含 `.gguf` 的海岸构建输入，`./build.sh --verify-coast` 复验成品包无 GGUF 并核对语音资源。权重不进 Git。
- `native/dialogue.cpp` 按完整文件名识别 4B，在 ChatML 末尾加上 Qwen3 的非思考前缀。使用 CPU 4 线程、768 个上下文 token，每轮最多生成 48 个 token。更换权重时同步更新下载、安装、Java 与原生代码中的文件约定。

### 构建和复测

- `./build.sh` 使用 JDK 17、SDK 36、构建工具 35.0.0、NDK 28.2.13676358 和 CMake 3.22.1。[Godot Android 宿主](https://docs.godotengine.org/en/4.5/tutorials/platform/android/android_library.html) 和语音插件在 `native/`。首次构建由 `native/fetch.py` 下载固定版本并校验摘要。缓存位于 `.tools/voice/`。`native/package.py` 把游戏资源和模型放进宿主，按 16 KiB 对齐并沿用本地调试签名。
- `./build.sh --verify-apk` 复查现有成品的签名、资源、权限、模型和包内数据，成功后写入 APK 同目录的 SHA-256 文件。保留缓存中的原始 Vosk 模型供逐文件比对。正式版覆盖升级只用 `dist/MapleBay-0.16.1.apk`。
- `./mac.sh` 调用 `native/macvoice.sh` 和 `native/compile.sh mac` 生成助手，导出并签名，再用隔离存档启动。对话推理程序使用构建机器的处理器架构。
- 基础测试在 `tools/learning_book_test.gd`、`learning_test.gd`、`estate_test.gd`、`journey_test.gd`、`wardrobe_test.gd`。在本机准备好模型后运行 `godot --headless --audio-driver Dummy -s tools/learning_test.gd -- --smoke --all --model` 可以覆盖键盘对话、一次真实推理、确认购买、自定义练习和奖励解锁。音频样本测试无法覆盖现场噪声和系统权限交互。
- 可用旧存档副本运行 `godot --headless -s tools/upgrade_learning_test.gd -- --smoke /旧版备份目录/maple-bay-v1.json`。测试对原文件只读，使用隔离槽位学习 5000 条表达，逐档重载，并检查主存档损坏后的恢复。

## Ruby 的成长之路

`scripts/features/growing.gd` 注册 `screen/growing`、公寓和旅舍菜单。日常入口走 `screen/ruby/grow`。界面在 `growing_ui.gd`，逻辑在 `growth_book.gd`，加载时由 `Life.valid` 调用 `GrowthBook.valid`。新玩法可监听下面两个事件，不需要改动现有街景界面。

| 事件 | 数据 | 何时发送 |
| --- | --- | --- |
| `birthday_celebrated` | `age, wish, tag` | 点完三支蜡烛并吹灭，记入成长册后 |
| `growth_story_completed` | `age, story, tag, clean` | 第一次拼好整句并点「告诉 Ruby」后 |

- `data/growing_up.json` 以年龄字符串为键。每章有标题 `title`、开场 `opening`、两种 `wishes` 和同下标、同兴趣的两个 `episodes`。选项和故事下标都从 0 开始。存档键如 `4-0`，已发布的年龄、下标和含义必须保持稳定。
- 心愿包括 `en, zh, tag, reply, diary`。故事包括 `title, tag, ask, say, meaning, reply, tomorrow, diary`。双语台词用英文、中文组成的数组，日记用爸爸口吻的英文整句。按年龄，4 至 6 岁用 3 块、7 至 9 岁用 4 块、10 至 12 岁用 5 或 6 块英文短语，空格拼接后是一句完整的回应。
- 两种记录都可加 `memory`。其中 `requires` 必须指向更小年龄的已有故事，`reply` 是完成该故事后启用的双语回应。生日结束时固定当时的 `echo`。回放仍使用原来的回应，重练故事则可提到后来补玩的内容。
- `extensions.growth` 下的 `birthdays` 按顺序记录日期、选择和回忆标记，`party` 保存未完成的年龄、选择及点亮步数，`lessons` 保存故事首次完成日及是否曾独立答对。成长星和兴趣分从已有记录计算。添加新来源在 `GrowthBook.sources` 实现。只读浏览不会初始化存档。
- `birthday_stage.gd` 的 `ORDERS` 规定每年的点灯顺序，步数与物理位置分离以便恢复。主持台和肖像共用一个独立视口，离开时释放。`RubyLook.dress` 和 `pin` 可重复应用到 `person(16,parent)`。固定机位调用 `style_ruby(actor,原机位比例)` 保留道具空间。
- 运行 `python3 -B tools/check_growing.py dist/MapleBay-0.16.1.apk` 验证数据和包内副本。逻辑测试在 `tools/growth_book_test.gd`。完整模拟点击可运行 `godot --headless --audio-driver Dummy -s tools/growing_test.gd -- --smoke --all`。截图版使用 `godot --no-focus --disable-render-loop --fixed-fps 25 --resolution 1170x540 --audio-driver Dummy -s tools/growing_test.gd -- --smoke --visual --all`。测试创建独立存档，不会推进玩家进度。

## 四季场景和活动

- 游戏内天数从 1 开始。季节、周末、每日预报和时段天气统一由 `scripts/features/climate.gd` 提供。预览只改当前的 `sky` 实例。逻辑和日历从真实的日期与时间取值，避免预览触发事件。日照、窗灯、节日灯饰和植被材质由 `city.lighting()` 定期更新。另有 `weather_fx.gd` 处理飘落效果。新增模型可在 `canopy.gd` 或 `facades.gd` 的 `attach` 中按资源名匹配，只影响室外主场景。
- `data/season_events.json` 用稳定 ID 关联地点和季节。每个故事有一条找物请求、三个物件、一条追问和两组回答。每组含英文和中文、Ruby 的双语回应、第一人称日记。物件数组首项是正确模型，运行时重新打乱顺序。增加物品时需同步 `season_visit.gd` 的 `NAMES`、模型和校验器。首日固定使用 `window_blooms`。
- `season_book.gd` 管理活动顺序、存档检查与结算。每季有 3 个平日故事、1 个雨雪故事、1 个周末庆典。调整数量时同步修改日程分配、相册布局与测试。已发布 ID 和分支顺序应保持稳定。存档 `extensions.seasons` 的 `seed` 决定日程，`pending` 和 `item` 保留当天递物进度，`album` 用 `first`、`paths` 和 `last` 记录首次日期、两条分支的位掩码及上次选择。
- `seasons.gd` 注册 `screen/season`。场所按钮复用 `add_action`，手记入口复用手机标题与日历。活动结束发出 `season_completed`，数据含 `id`、`branch`、`fresh` 和 `unlocked`。当天首次参与时 `fresh` 为真，回放解锁新回应时仅 `unlocked` 为真。回放不会替玩家完成当天任务。
- 用 `python3 -B tools/check_seasons.py dist/MapleBay-0.16.1.apk` 校验数据。逻辑测试为 `tools/season_book_test.gd`，完整图形验证使用 `godot --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/season_test.gd -- --smoke --visual --all`。测试用临时存档。

## 只加一段任务

13 个普通任务场所读取 `data/errands.json`。找到目标场所的数字编号，在 `jobs` 里追加一条即可。下面是咖啡馆的示例，未加入正式任务。

```json
{
  "id": "cafe.morning_receipt",
  "title": "早餐小票",
  "steps": [
    [1, "Print the breakfast receipt.", "打印早餐小票。", "The receipt is ready."],
    [2, "Bring it to the round table.", "送到圆桌。", "Thanks for bringing it over!"]
  ],
  "carry": ["prop_slip"],
  "end": "I brought a breakfast receipt to the round table."
}
```

每步依次列出物件下标、英文指令、中文提示和完成反馈。`carry` 可选，第一个元素是在完成第一步后拿起的模型名，空字符串表示空手。模型文件放在 `assets/models/`。增加物件时，在 `spots` 末尾追加英文名、中文名和三维坐标。请保留已有物件的下标。

- 已上线的任务 ID 保持唯一且稳定。调整显示顺序或改标题不改变 ID。彻底不同的任务用新 ID。
- 进度按任务 ID 保存，界面按当前任务数统计。改变中途步骤后，保留相同的已走路线，最后一步需要实际执行。移除又恢复同一任务时保留首通记录。
- `scripts/household.gd` 中的 `LEGACY_JOBS` 是 0.2.0 当时的任务顺序，供旧档转换使用。日常加任务不修改它。
- 超市和厨房沿用各自的购物与烹饪规则。两处也能通过下节接口加独立物件和场所操作。

## 增加职业、消息或独立玩法

`data/venues.json` 用 `Life.KEY` 中的名称关联 15 个场所，记录室内模型、互动类型和固定菜单项。已有动态菜单在 `scripts/venue_actions.gd`。独立玩法写在 `scripts/features/`，实现 `register(venues)`，再把预加载脚本加入 `scripts/extensions.gd` 的 `FEATURES`。子模块由父模块调用 `venues.install(instance)`，避免重复安装。每个游戏实例单独初始化。

| 需求 | 接口 | 用法 |
|---|---|---|
| 场所按钮 | `add_action(place,id,label,run,enabled)` | 回调接收 game，可选条件在显示与触发时都会检查。超过 5 项自动分页。 |
| 可点击物件 | `add_object(place,id,en,zh,point,run,enabled)` | point 为室内 Vector3 坐标。进入实景时生成标签，走到物件旁才调用回调。 |
| 居民问候 | `add_greeting(place,id,provider)` | 按注册顺序优先使用第一对非空的中英文，返回空数组保留后续问候。数组中英文在前。 |
| 手机应用 | `add_app(id,label,icon,run,enabled)` | icon 使用 assets 下的 SVG 或 PNG 文件名，省略后缀。手机、地图和自由活动页可用 `venues.launch(game,id)` 打开已注册应用。 |
| 未读角标 | `add_badge(app_id,count)` | count 接收 game 并返回待读数量，允许零。 |
| 专用控制 | `tick(game,dt)` 和 `capture_input(game,event)` | 每帧主相机更新后调用 tick。输入回调先于通用输入执行，只有消费了事件才返回 true。 |
| 户外提示 | `world_draw(game)` | 自由活动时在室外地点标记之后绘制。参考 motors.gd 的上车按钮，检查相机前后、屏幕边距和交互距离。 |
| 独立页面 | `add_screen(id,paint,close,command)` | 用 `game.display("screen/"+id)` 打开。自定义按钮用 `screen/功能名/操作名`，返回键交给 close。 |
| 英语语音 | `add_voice(id,run)` | 接收 game 和英文句子。已接管播放时返回 true，否则继续调用后续提供方及系统朗读。 |
| 时间与行为 | `occurred.connect(callback)` | 回调依次接收 game、场所键、事件名、详情。默认取当前房间，室外为空串。发送时可显式传入场所编号。 |

注册 ID 使用短英文名称，如 `jobs.barista`，避免斜杠和冒号。同一入口的重复注册会返回 false。可见条件、问候和绘制函数可能每帧执行，保持轻量，结算和奖励放在操作回调里。坐标或说明改变后用横屏检查触控区域。

### 手机与页面

0.16 共有 **15 个注册应用**。`venue_actions.gd` 的 `PHONE` 提供 6 个基础入口，其余按注册顺序为职业中心 `jobs`、居民消息 `messages`、日历 `calendar`、手机银行 `bank`、我的家园 `rent`、食材配送 `shop`、我的车库 `motors`、小镇故事 `stories` 和海风小铺 `stall`。`interface.gd` 的 `PHONE_CAPACITY` 为 15，第 16 项自动进入下一页。所有应用均可注册角标。完整模式用 5 列 3 行显示注册应用。简洁模式在手机侧栏按 4 列排布，固定显示 4 个家庭与任务入口以及今日建议。这 5 个入口不占用注册应用的分页名额。

### 简洁界面与观景

- 旧存档缺少 `compact` 字段时沿用 `life.gd` 的默认值 true。设置页切换后立即保存。观景、问候气泡、物品标注和场所菜单的展开状态只在当次使用期间有效。
- 新场所操作继续使用 `add_action`。简洁模式展示 `choices_for` 的第一项，完整操作自动进入「更多」，仍可翻页。手机应用继续使用 `add_app`，新功能无需另画街道按钮。
- 扩展的 `world_draw(game)` 在两种街道布局中都会调用。简洁模式将常驻入口留在手机里。需要即时操作时，参考 `motors.gd`，检查距离和寻路状态，再调用 `game.quiet.dock(game,98,"上车","quick:motors","cab",game.GOLD)`。观景模式不绘制操作区，也不保留点击区域。
- 在项目目录运行 `godot --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/quiet_ui_test.gd -- --smoke --visual`。把脚本名换为 `tools/explore_ui_test.gd` 可复验购物、厨房和各场所的物件标注。两套测试使用隔离进度。

按 `R` 或手柄右肩键会向当前扩展页发送 `listen`。朗读用 `game.speak(text)`。记住打开页面的来源，返回时恢复原相机并释放临时节点、视口和回调。场所、手机和页面命令分别受当前场所或页面约束。

参考正式模块 `scripts/features/meal_greetings.gd`，以及完整测试示例 `tools/sample_shift.gd`。后者关联了咖啡馆按钮、窗边排班表、Mia 的回应、手机页面和存档，仅在测试时注册。要开发新地图或全新的交互方式，仍需要相应模型、地图布局、寻路和玩法代码。

## 职业、来信和生活服务

1. 在 `data/careers.json` 追加稳定的职业 ID，字段参考 cashier。place 是场所键，ranks 是四个职级。面试的每行依次为英文问题、中文翻译、回答意图、正确答案和两个干扰选项。应用会打乱后三项。咖啡师另保留原场所入口。
2. 在 `scripts/features/` 实现班次模块，向 `careers.gd` 的 SHIFTS 加入预加载脚本。模块自己在 register 注册 `shift.<职业ID>` 页面。职业中心调用 `start(game,rank,on_finish)`，级别范围是 0 到 3。完成时调用一次 `on_finish.call(game,correct,total)`，由职业中心统一结算和发事件。取消时清掉回调和临时相机，返回 `screen/jobs`。参考 cashier.gd 或 taxi.gd。
3. `career_progress.gd` 统一处理班次上限、精力、底薪、晋升和旧版咖啡订单。经验存在 `extensions.careers`，每项保存完成班数、满分班数和积分。换职业或调整列表顺序时保留记录。hired、shift_completed、promoted 事件都包含 job。后两者另有 correct、total、wage、bonus、level、promoted。
4. 在 `social.gd` 的 COLLEAGUES 中配置同事，在 `data/followups.json` 里添加班后复盘。普通邀请在 `data/social.json`，依次写发送者、场所、主题、中英文邀请（英文在前）、中英文反馈（英文在前）、英文日记和可选条件。支持 friend、cooked、bike、rented、rain、evening。消息按收到时的文本存档，social_visit 事件包含 sender 和邀请 ID。
5. 新增配送、租约、银行功能时复用 `services.gd` 和既有账户、食材、存档接口。新资产图标放在 `assets/`。新增本地数据文件放在 `data/` 第一层，构建会检查打包版本是否与源文件一致。

## 轿车、亲子出行和相册

`motors.gd` 安装展厅、驾驶和亲子出行模块，`outings.gd` 再安装相册。手机车库和车行共用同一份车辆记录。

- **加车型**。在 `showroom.gd` 的 `catalog` 使用稳定模型名，参考 `auto1` 填入英中名称、价格、优惠额、颜色、里程及车况和议价台词。模型放在 `assets/models/`。展厅、预览、街边停车、驾驶和相册统一用 `drive_street.gd` 的 `private_car(game,parent,model,point,scale_factor,angle)`。相册从展厅目录读取可用车型。新增车型时检查 `preview.gd` 对 `auto` 前缀的判断和展厅卡片宽度。
- **加入驾驶**。车库 `screen/motors` 经 `screen/roads` 选址，`motors.begin(game,destination,family)` 检查车辆、距离和重复出发。`drive.start(game,origin,destination,model,on_finish)` 打开 `screen/drive`，起终点相同时自由兜风。回调 `on_finish.call(game,place,segments)` 给出实际停靠编号和已走路段数。取消返回 `-1`，零路段也不结算。由 `motors.finish` 统一更新角色、停靠点、时间和存档。扩展街道时同步检查 `city.gd` 的 `GRID`、`taxi_street.gd` 的路网和两套地图。
- **加一站**。在 `data/outings.json` 追加稳定 ID。`place` 为场所键，`ask` 和 `question` 各用 `[英文, 中文]`，`reply` 依次为中文意图、正确英文回答、两个英文干扰项，`diary` 是英文日记。保留全部 15 个场所的覆盖。猜对地点后进入 `ride`，收到目标地点且路段数大于零的 `parked` 事件才进入 `reply`。每站首次完成获得 15 XP 和 3 点 Ruby 好感。
- **相册**。车库的相册按钮打开 `screen/album`。相册按完成 ID 和首次记录的日期、车型重建明信片，建筑、台词和日记来自当前内容。复习不会替换首张记录。更改已上线条目会影响旧相册，另一个故事请用新 ID。

## 房产和装修

`services.gd` 安装 `housing.gd`，由后者安装 `decor.gd`。我的家园沿用 `screen/services`，签约用 `screen/deed`，布置房间用 `screen/decor`。

- 用 `game.sim.housed()` 判断能否入住和装修，用 `owns_home()` 判断产权。报价由 `apartment_quote()` 计算押金、未住租金和现金、存款分摊。签约时传原报价给 `buy_home(quote)` 复核。租期结束仍保留家具和方案。
- 在 `decor_layout.gd` 的 `FURNITURE` 添加家具 ID，字段依次为英文、中文、价格、宽、深。`BASE` 定义初始家具。位置为 12 × 9 网格上的 `[左侧格, 后侧格, 顺时针旋转次数]`，每次 90°。用 `clear()` 检查边界和重叠，地毯允许叠放。试摆不扣款，确认摆放才购买。
- 在 `decor_room.gd` 的 `_furniture(id)` 实现模型，配色需同步 `THEMES` 和 `PALETTES`。加方位题要同步 `LESSONS` 与 `matches()`，检查 `hint_for()` 能找到解。家具每页 6 件，页数、末页按钮、缩略图图集和方位题总数都随内容自动变化。当前 21 件家具会生成 4 页，末页有 3 件。配色与存档槽各显示 3 项，扩充这两项时仍要调整 `draw_plans()`。

## 小镇故事

追加故事时复制 `data/stories.json` 中的 `newfriend`，替换故事键和两条路线。故事书每页 3 篇，纪念柜每页 12 件。按 ID 而非显示顺序保存进度。已上线的故事键、路线键和居民编号请勿复用或随意更换。新的故事可沿用其他篇的道具和路线名。

| 字段 | 作用 |
|---|---|
| `title, en, start, who, intro` | 中英文标题、起点场所键、开场人物的 `Life.PEOPLE` 编号、人物开场白。双语字段均为英文在前。 |
| `routes` | 恰好两个稳定的分支键。两条路线的决定、取物地点和目标物都要不同。 |
| `choice, find, clue, items` | Alex 的决定、取物地点、线索、三个不同的模型名。正确物品放第一位，运行时自动打乱。模型用 `prop_*` 或 `food_*`，线索需与实际形状或颜色相符。 |
| `end, to, ask, say, zh` | 目的地、收件人编号、对方的问题、玩家依次拼出的 3 或 4 个不同短语、回答中译。短语按一个空格连接，保留大小写和标点。每条路线的三站必须不同。 |
| `reaction, after, diary` | 收件人的反应、下次去目的地时当地店员的问候、Alex 的第一人称英文日记。 |

`stories.gd` 负责入口、寻路与接话，`story_book.gd` 校验阶段和场所后结算。独立物件台 `story_table.gd` 只返回确认或取消。对话用 `story_stage.gd` 的独立三维场景。复习和陈列用 `keepsakes.gd`。更新剧情会同步改变对应旧收藏中的台词。三维界面退出时释放视口，浏览和问候不修改游戏进度。

## 海风小铺

在 `data/stall_orders.json` 里复制一条订单并使用新的英文键。前三单由 `stall_ledger.gd` 里的 `START` 固定，共用开张赠送的六件货物。已开始的订单优先，其余按接待次数从少到多排列，次数相同时先选已解锁的较高等级。新增订单可直接参加排队。保留已发布的键和商品含义，避免旧玩家正在接待的顾客突然换单。

| 字段 | 约定 |
|---|---|
| `who` | `Life.PEOPLE` 顾客编号，Alex 和 Ruby 在柜台工作。 |
| `tier` | 1 至 3 级，每单总件数为该级或比该级多 1 件。第三级含改口、条件或按人数分配。 |
| `line, ask, thanks` | 下单、追问、致谢各为英文和中文两个字符串。追问用问句，价格和找零由收银台生成。 |
| `basket` | 最终装袋清单，键为 `apple, banana, bread, milk, juice, cake` 之一，每种 1 至 2 件。改口的要逐句核对最后数量。 |
| `reply` | 依次填写中文意图、正确英文、两条不同的干扰项，进入问答后再打乱。 |

`scripts/extensions.gd` 注册 `stall.gd`，入口有游戏手机、完整界面的街头、海滨车站和开店后的生鲜超市。`stall_ui.gd` 绘制柜台和账本，`stall_stage.gd` 负责三维摊位。页面 `screen/stall_pack` 用 `stall_packing.gd` 独立处理货架点选、拖动和提示。首次提示或装错提交时发出 `assisted`，主模块即时记下本单需要复习。其余界面归 `screen/stall`。返回时清理临时视口，保留订单阶段。

进货单经 `quote` 和 `purchase` 核对库存版本、价格和可用现金。结算由 `stall_ledger.gd` 的 `settle` 核对阶段、订单键、累计单数、营业时段、库存和找零。实际接单限在车站，复习走临时订单，收入、库存与时间均不变。扩展商品时同步维护 `GOODS`、装袋台的 `IDS` 和 `UNITS`、商品模型、图标、货架与补货页布局。加一种配色需要同步两个配色表和账本里的 `THEMES`。

## 海风外送

小铺安装 `deliveries.gd`，复用同一个账本和装袋台，独立注册 `screen/delivery`、`screen/drop_table`。居民消息通过 `link_orders` 接入动态订单入口、标题与未读数。订单不占日常消息的 48 个会话名额，在小铺和消息页打开同一单时共享进度。每个场所都有 `delivery` 动作，通过地点与当前阶段判断是否展示。

### 新增一张外送单

复制 `data/deliveries.json` 的 `school_snack`，在末尾加新键。以键保存进度，已发布的键、场所、清单、放置点要保持兼容。按接待次数最少、同次数按配置顺序发单。第一单保留学校的示例，便于新玩家用两件赠品完成。集邮册每页 10 单。新增订单沿用现有地点就能自动得到插画、对话、复习和场所入口。

| 字段 | 约定 |
|---|---|
| `title, place, who` | 中文短标题、送达地点键、`Life.PEOPLE` 收件人编号。海滨车站只负责打包。 |
| `line, basket` | 双语点单和最终清单，沿用小铺商品键，单件数量 1 至 2，全单不超过 4 件。 |
| `spot, drop` | 桌面目标和双语放置指令。`left` 花左、`front` 花前、`between` 花与书之间、`behind` 书后、`right` 书右。每种方位至少 6 个样例。 |
| `ask, say, zh, thanks` | 双语问题、按正确顺序排列的 3 至 4 个不同英语短语、合句中译、双语回应。双语字段为英文在前的二元数组。 |

`drop_table.gd` 只处理选点、拖动和确认。在独立的三维场景中用同一组坐标投影摆件和触控区，`paper_bag()` 缓存的网格同时用于街头人物、自行车和交接动画。复用 `story_stage.gd` 可以直接向实例的 `props` 注册自定义网格。增加地点时在 `parcel_art.gd` 增加邮票图案，增加放置方式时同步调整 `SPOTS`、圆垫布局、反馈和 `tools/check_deliveries.py`。

`delivery_book.gd` 处理报价、库存优先级、扣费和结算。`start` 不扣钱，`seal` 再核对库存版本、预算与体力，打包成功才划走库存。批发补齐的缺货直接装袋。只有在目标地点才能从 `travel` 转到 `reply`。结算核对订单键、阶段、场所和累计单数，复习只更新对应邮票记录。营业账本的 `sold, clean` 仍为柜台订单数，`delivered, perfect_drops` 是当天实际外送和独立完成数量，旧存档按零处理。

## Ruby 的日常和街坊

`town_life.gd` 登记到 `FEATURES`，通过 `venues.people` 供街道、场所菜单和通讯录调用。在 `clock_changed`、`day_started`、`lease_signed`、`home_purchased` 时检查日期、时段和住房，更新街上人物的目的地。个人见面不改变柜台营业和传统问答。不要在其他模块直接改写街上人物的位置。通讯录、进店筛选和寻人使用同一份日程。

### 写一段亲子日常

`data/ruby_days.json` 按稳定的故事 ID 保存。当前为 7 天乘 3 个时段。可参照 `red_socks` 修改文案，每句双语台词是英文在前的二元数组。保持已发布的 ID 和房间对应关系，以便读回进度。

| 字段 | 用法 |
|---|---|
| `day, room, title, item` | 周期内第几天、房间键、短标题和物件键。卧室 `bedroom`、活动室 `classroom`、起居室 `lounge` 各有七件物品。 |
| `ask, hint, say, zh` | 求助、提示、按顺序拼成正确回答的短语数组以及合句中译。方位要和三维摆放一致。 |
| `question` | 找到物品后 Ruby 的追问。 |
| `together, solo` | 每条路线都有爸爸的 `line`、Ruby 当场的 `reaction` 和下一天的 `later`。选择改变亲密、快乐和独立。 |

`ruby_book.gd` 负责选活动、地点、进度、成长和存档校验。开局第几天由首次实际开始的日期决定。时段从 08:00、12:00、18:00 开始。当日先看未完成进度，再看已完成记录，最后按周轮换。完成按实际完成日计，每个房间每天只结算一次。

`ruby.gd` 处理导航、输入和事件，`ruby_ui.gd` 负责日程、位置回答、接话和成长册。独立房间 `ruby_room.gd` 通过 `start(game,row,callback,language)` 进入，回调接收游戏对象、是否完成和是否独立完成。用提示时立即发出 `assisted` 信号。添加物件时同步更新 `ITEMS`、`NAMES`、`prop()`、对应房间的 `_put()` 及 `tools/check_ruby.py` 的位置校验。成长册和对话桌复用同一网格。扩充到第二周时需同步调整周期、分页、统计分母和校验。

### 给街坊加新话题

`data/neighbors.json` 的键是 `Life.PEOPLE` 中的编号字符串。Alex 和 Ruby 不在此表中。每人有性格 `trait`、双语喜好 `like` 和六个 `agenda` 条目。先写工作日早、午、晚，再写周末早、午、晚。每项为场所键和活动短句。

在 `events` 末尾追加唯一话题键和双语 `ask`，再加 `a`、`b` 两个分支，每条含玩家的 `say`、对方的 `reply` 和第二天的 `after`。保留旧键，按配置顺序轮换。一天内每人可聊一次。相同话题和选择的组合只在首次奖励，发放额外奖励前检查事件里的 `first`。昨天的聊天优先于昨天的送货致谢。旧的固定英语问答可通过通讯录内的「随口练习」进入。

## Ruby 的小剧场

`town_life.gd` 安装 `playhouse.gd`，公开 `game.venues.people.playhouse`。它只注册一个独立页面 `screen/playhouse`。游戏手机、剧场所在的美术馆、亲子日程、成长册和日记共用同一个控制器。美术馆首演使用场所编号 13。导航途中取消行走会清除待开演剧目。重演和回放直接打开独立舞台。

### 剧本和场景

`data/plays.json` 中的键同时标识布景、戏票和存档。每句双语台词均为英文在前的二元数组。剧目顺序与 `playhouse_book.gd` 的 `PLAYS` 以及 `playhouse_stage.gd` 的 `THEMES` 一致。保留已发布的键、幕序和结局顺序。

| 字段 | 约定 |
|---|---|
| `title, name, intro` | 中文剧名、英文剧名和双语导语。 |
| `together, solo` | 根据最近七天日常中的选择决定开场和玩法。未体验过亲子日常时用独立开场，不提过去。 |
| `cues` | 三幕各一条。每条含物品键 `item`、落点 `spot`、双语指令 `ask`、三个有序的 `reply` 短语及其合句中译 `zh`。三件物品不能重复，左、中、右分别为 0、1、2，三个位置各用一次。 |
| `question, endings` | 收尾问题和两种结局。每种分别写爸爸的 `line`、Ruby 的 `reaction` 和次日的 `later`。 |

`playhouse_stage.gd` 使用独立的三维视口。调用 `compose(game,theme,items,placed,selected,finished)` 更新舞台，`placed` 为物件键到落点的字典。三处垫子的中心位于画幅宽度的 22%、50%、78%，高度约 78%。三维摆件和可拖动图标共用 `RubyRoom.prop()`。静态布景按层合并，活动纸偶单独驱动，谢幕彩纸使用 MultiMesh。离开时释放舞台和道具视口。

同一剧目修改台词只需更新剧本。扩剧时还要实现新布景、在 `art/play_posters.py` 新增戏票图案并生成 SVG、维护 `PLAYS` 和 `THEMES`、校验解锁阈值，给目前单行七格的剧目单增加分页并调整统计分母。增加道具时同时维护房间道具表、网格、短名以及 `tools/check_plays.py` 用的词表。

### 进度和回放

`playhouse_book.gd` 独立处理解锁、开场角色、存档检查和首演结算。七日内每段亲子日常取最近一次正式选择，两种数量相同时按历史累计次数决定，再平手默认共同导演。剧目进度按 ID 分开保存。每幕对应一位星标，低位为第一幕。提示或确认错误会清除本幕星标，重演时合并新获得的星标和结局。仅首演会增加经验、亲密和游戏时间。

回放按剧本和已收集结局重建舞台。导演和首演选择从存档读取，首演次日及之后才展示对应的后续。角色模式在轮到玩家时停止朗读，按「听听原句」后才显示台词或在只听模式下播放。回放不会变更游戏进度。

## 事件与存档

用 `game.venues.emit_event(game,event,details,index)` 发送事件。`details` 默认为空字典，省略 `index` 时取当前房间。小铺事件固定归入车站，在状态变更后、自动保存前发出。

| 事件 | 场所 | 详情字段 |
|---|---|---|
| `play_started` | museum | `id, cast`，每出戏首次开演时发送 |
| `play_cue` | museum | `id, act, clean`，首演完成一幕，幕号从 1 开始 |
| `play_completed`、`play_replayed` | museum | `id, ending, first, new_ending, cast, stars, gained, xp, bond`，星标为三位掩码，gained 为补到的星数。回放不发送这些事件。 |
| `ruby_started` | 旅舍、公寓或学校 | `id`，正式开始时发送一次 |
| `ruby_found` | 活动所在地 | `id, item`，交对物品 |
| `ruby_answered` | 活动所在地 | `id`，拼句成功 |
| `ruby_completed` | 活动所在地 | `id, branch, first, clean, xp, bond, joy, independence`，成长项为本次实际增量 |
| `ruby_reviewed` | 该活动对应地点 | `id, branch, clean`，成长册重练不会覆盖原选择 |
| `neighbor_chat` | 约见地点 | `who, topic, path, first`，每名街坊每天最多一次 |
| `delivery_accepted` | station | `id`，第一次开始装袋时触发，续单跳过 |
| `delivery_packed` | station | `id, cost, spent`，整袋成本和本次补货支出 |
| `delivery_placed` | 送达地点 | `id, spot`，只在实际交付时发出 |
| `delivery_completed` | 送达地点 | `id, clean, first, price, cost, fee, tip, cash, total`，到账金额为 cash，total 为累计送达次数 |
| `delivery_reviewed` | 订单目的地 | `id, clean`，仅复习，无营业收入 |
| `stall_opened` | station | 首次领取库存时触发，详情为空 |
| `stall_stocked` | station | `cart, cost, revision`，含核价时的库存版本 |
| `stall_sale` | station | `id, amount, cost, tip, clean, sold`，单次营业额、成本、小费和累计单数 |
| `stall_upgraded` | station | `level`，已升到的等级 |
| `stall_reviewed` | station | `id, clean`，只记录练习结果 |
| `story_chosen` | 起点 | `story, branch` |
| `story_item` | 取物地点 | `story, branch, item`，确认收下后触发 |
| `story_completed` | 目的地 | `story, branch, item, first, clean`，额外奖励请检查 `first` |
| `story_reviewed` | 当前场所 | `code, clean`，仅复习，不重复结算旅行 |
| `car_negotiated` | garage | `model, price, saving` |
| `car_purchased`、`car_selected` | garage | 购车为 `model, price`，提车为 `model` |
| `parked` | 实际停靠场所 | `from, to, segments, model`，其中起终点为数字编号 |
| `outing_completed` | 出行目的地 | `id, first`，复习也会触发 |
| `lease_signed` | home | 当面签约和我的家园共用 `game.sign_lease()`，成功才发送 `through`（租期截止日） |
| `home_purchased` | home | `deposit, unused, price, cash, bank` |
| `decor_challenge` | home | `id, first`，仅首通发送，奖励 5 XP |

其他事件可搜索 `venues.emit_event` 和 `update_clock`。时钟按游戏内小时变化推送，长动作可以跨过多个小时，用 `from` 和 `to` 判断跨过的时间段。

用 `game.sim.extension_state("功能名")` 取得独立字典。仅保存 JSON 数据，数字作下标前转为整数。旧档缺少新字段时给默认值，需要约束数据时同步更新 `life.gd` 的 `valid()`。确认操作后调用 `game.sim.save()`，避免在绘制或试摆期间写盘。展厅在保存后才发送事件，监听方若新增进度，需自行保存。

| 存档分区 | 保留内容 |
|---|---|
| `extensions.playhouse` | `order` 按首演次序记录剧目键。`pending` 保存活动的 `id, i, phase, stars, cast, started, language, debut`。三个阶段为 `prop, say, end`。`record` 保存首演日期、结局、导演和首次体验标记，以及已收集的星标、结局和演出次数。 |
| `extensions.ruby` | `anchor, total, solo` 是首个活动日、完成总次数、独立尝试总次数。`pending` 按房间保存阶段、语言和独立完成状态。`record` 按活动保存上次正式选择、日期、次数、重练次数、独立完成和待练状态。 |
| `extensions.neighbors` | 按人物编号保存 `day, visits, topic, path` 和 `saved`，后者按话题与分支组合保存首次选择日期。 |
| `extensions.deliveries` | `day, count, total, seen` 记录日期、当日与累计送达、已读订单。按订单键保存 `record` 下的最近一次送达成绩、日期、次数、复习次数与待练状态。`pending` 保留当前单的键、阶段、提示状态和语言选择，打包后还包括售价、成本和补货支出。 |
| `extensions.stall` | 等级与配色、星星和单数、`stock, free, revision`、最近七个交易日的 `days`、每单接待次数与复习标记 `record`。进行中的 `pending` 只保存订单键、阶段和是否独立完成。 |
| `extensions.stories` | `pending` 按故事保存 branch、found，`current` 跟踪最近路线，`collected` 按 story.branch 保存 day、clean、reviews，`last` 记录最近结局，`echo` 按地点记录最近问候。 |
| `extensions.motors` | `owned, haggled, active, parked, journeys`。停车编号属于当前使用的车辆。 |
| `extensions.outings` | `id, phase` 保存未完成阶段，`last, completed, memories` 保存进度和各站的 `day, car`。 |
| `extensions.residence` | 产权 `owned, day, price`。租期仍在 `s.rent`，`s.home` 是户外坐标。 |
| `extensions.decor` | `owned, placed, theme, completed, plans`。A、B、C 方案只保存布局与配色。 |

### 示例 · 在美术馆停车后开放问路练习

将以下脚本保存为 `scripts/features/museum_parking.gd` 并在 `FEATURES` 中预加载。事件回调收到的 `place` 是场所键。`motors.finish` 在发送 `parked` 后立即保存，因此这次解锁会随本次停车一起写盘。

```gdscript
extends RefCounted
const ID="museum_parking"

func register(v):
 v.occurred.connect(observe)
 v.add_action("museum",ID,"停车后问路",ask,available)

func observe(g,place,event,_details):
 if event=="parked" and place=="museum":
  g.sim.extension_state(ID)["visited"]=true

func available(g):
 return g.s.extensions.get(ID,{}).get("visited",false)

func ask(g):
 g.speak("Where is the entrance to the museum?")
```

## 验证

在项目目录下将 `GODOT` 设为本机 Godot 4.5.1 可执行文件路径。已导入资源后可先跑无头测试。`ownership_test` 覆盖真实入口、购车议价、取消与取车、亲子相册、租金抵扣房款和重读存档。无头测试按 `outings.json` 中的故事数量遍历并检查每一站。

```sh
python3 tools/verify.py
python3 tools/check_stories.py
python3 tools/check_stall.py
python3 tools/check_deliveries.py
python3 tools/check_ruby.py
python3 tools/check_neighbors.py
python3 -B tools/check_plays.py
for suite in extensions_test showroom_test drive_test decor_test ownership_test story_stage_test story_table_test stories_test stall_stage_test stall_packing_test stall_ledger_test stall_test drop_table_test parcel_art_test delivery_book_test deliveries_test ruby_book_test ruby_room_test neighbors_test town_life_test playhouse_book_test playhouse_stage_test playhouse_test; do
  "$GODOT" --headless --audio-driver Dummy -s "tools/$suite.gd" -- --smoke || exit 1
done
```

故事图形测试默认覆盖第一篇的两条分支，加 `--all` 走完所有路线并检查重复通关。图形测试可检查横屏触控、相机恢复及窗口边距。完整构建用 `./build.sh`，还会校验配置、模型和 APK 内资源，执行旧版流程、存档兼容、任务增删和调序测试。

```sh
"$GODOT" --no-focus --audio-driver Dummy --resolution 1170x540 -s tools/ownership_test.gd -- --smoke --visual
"$GODOT" --no-focus --audio-driver Dummy --resolution 1170x540 -s tools/stories_test.gd -- --smoke --visual --all
"$GODOT" --no-focus --audio-driver Dummy --resolution 1170x540 -s tools/careers_test.gd -- --smoke --visual
"$GODOT" --no-focus --audio-driver Dummy --resolution 1170x540 -s tools/extensions_test.gd -- --smoke --visual
"$GODOT" --no-focus --audio-driver Dummy --resolution 1170x540 -s tools/scene_touch.gd -- --smoke --quick
```

若后台窗口暂停刷新，原有场景点击测试还可以在每个断言前主动绘制。以下命令使用相同的 90 次触摸流程。

```sh
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/scene_touch.gd --quit-after 4500 -- --smoke --quick --draw-steps
```

小铺测试默认从手机和街头进入车站，经过两次扩建，接待到店亭的第一位顾客，验证复习、续单、误触、批发、跨日和返回原场所。加 `--all` 可遍历全部订单。

```sh
"$GODOT" --headless --audio-driver Dummy -s tools/stall_test.gd -- --smoke --all
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/stall_test.gd -- --smoke --visual
```

外送测试默认实际寻路到前三个地点，覆盖消息入口、读档续单、只听、重复提交、错误提示、集邮册和复习。加 `--all` 可跑满全部订单。图形测试额外模拟触摸，检查边界和同点连击。

```sh
"$GODOT" --headless --audio-driver Dummy -s tools/deliveries_test.gd -- --smoke --all
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/deliveries_test.gd -- --smoke --visual --all
```

家庭日程测试覆盖通讯录、原有练习、旅舍和学校的自动导航、等待确认、错误提示、读档、回忆、复习和相机恢复。加 `--all` 走完七天。测试使用独立临时存档。只用 `--smoke` 时不发出设备语音。

```sh
"$GODOT" --headless --audio-driver Dummy -s tools/town_life_test.gd -- --smoke --all
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/town_life_test.gd -- --smoke --visual --all
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1000x500 -s tools/neighbors_test.gd -- --smoke --visual
```

小剧场默认测试第一出戏的完整首演和重演，`--all` 验证七出戏和全部结局。测试还覆盖拖动、错放、存档中断、语言切换、分角色回放及次日记忆。图形模式在 `output/v09_*.png` 留下截图。

```sh
python3 -B tools/check_plays.py dist/MapleBay-0.16.1.apk
"$GODOT" --headless --audio-driver Dummy -s tools/playhouse_test.gd -- --smoke --all
"$GODOT" --no-focus --audio-driver Dummy --disable-render-loop --fixed-fps 25 --resolution 1170x540 -s tools/playhouse_test.gd -- --smoke --visual --all
```
