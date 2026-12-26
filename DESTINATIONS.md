# 三维目的地与珍珠岛

**Sky Tickets** 在 My Life → Town Life → More in town → Around Town。**Pearl Island** 在 More in town。在三维场景拖左下摇杆自由走，或点地面、场所标牌和底部目的地寻路。Vista 切换远景，Close view 回到近景。到达后才会出现相应操作。

## 机票和九条体验路线

售票、行李安检、选座、飞行沿用原流程。落地后可以在场地里随意游览，选一个首站，按三步提示走到标记旁动手，再去另一处完成收尾。三地各有三种收尾选择，每次走完消耗约 50 分钟。行李、座位、印章和最近六段回忆沿用原记录。

| 地点 | 首站和动手内容 | 收尾 |
| --- | --- | --- |
| Cedar Hot Springs | 柚子池备果，木桶浴舀水，花园足浴备巾 | 牛奶、花草茶、山景速写 |
| Clover Valley Farm | 给羊梳毛、喂鸭、收鸡蛋 | 苹果派、干草车、摸山羊 |
| Frostpine Ski Trail | 在林间、山脊或雪鞋路线穿过山坡上的标记 | 可可、壁炉、堆雪人 |

点 Itinerary 可回原行程页，点 Walk the grounds 可重新步行。两种操作方式共用已付费的行程、三步检查点和每日奖励上限。重新打开时从当前活动附近继续，离开场景不会把玩家在海岸大道上的位置移走。

## 珍珠岛经营

开业后从布局图左下点 Walk island。三维地块对应原图 A1 至 C4。Plot map 可以选地块带路，到现场点地块号即可建造、升级或清理。选 Move or swap 后走到目标地块确认移动。现有等级、建造费用、最后一间客房和已入住保护均沿用经营规则。

到 Reception 接待当天三位客人。选定房价和客人，带着客人走去空闲茅屋或别墅，查看订单后交钥匙。记录沿用原账本，房价、小费和评价仍受天气、房间、设施与邻接关系影响。点 Resort plan 随时回经营界面。

茶室、棕榈林、皮艇码头、睡莲池、兰圃和观景台各有一个十分钟体验。每类每天可获一次收益，移动或重建后仍按设施类型计数。仅在首次体验后新增可选的 `extensions.lights.islet.use` 六个日期。旧机票、岛屿和收据均直接兼容。视口、路径、人物姿态和镜头保留在内存中。

## 回归入口

- `tools/lights_destinations_test.gd` 检查四地寻路和碰撞、九条体验、奖励防重、跨日与换代。
- `tools/coast_destinations_test.gd` 从游戏内入口触控出发，验证摇杆、重进、入住、场景同步、视口释放和冷启动。带 `--visual` 时截图进入隔离目录的 `user://destinations/`，平板另加 `--tablet`。
- `tools/lights_trips_test.gd` 和 `tools/lights_islet_test.gd` 保留原流程。所有测试用 `--audio-driver Dummy` 和 `-- --smoke --coast`，在独立测试目录运行。
