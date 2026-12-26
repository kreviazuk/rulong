# 枫叶湾 · 万家灯火开发清单

海岸开发分支 `coast-only` 使用英文界面。在街头点左上角时钟，或从公寓打开 **My Life → Town Life**。下列内容在安卓 0.27.0 发布后加入。

## 英文菜单速查

![Town Life 的八张场景卡和下方两排快捷入口](docs/screenshots/bay28/town.png)

| 想做什么 | 从 Town Life 进入 | 试玩指南 |
| --- | --- | --- |
| 报纸、手机、人生篇章、投资、地铁、驾驶、旅行、故事、联赛、马场、海钓和工坊 | More in town → Around Town | [街坊新鲜事](BAY_029.md) |
| 关系、成长册、街机、电影、案件和度假村 | 顶栏 More in town | [六项玩法](BAY_028.md) |
| 回家操控家人、接待客人或去朋友家 | Home Life、Visits & Memories | [家庭生活](HEARTH.md) · [串门和装修](OPEN_HOUSE.md) |
| 约人散步、继续行程或查看明信片 | 右上角随进度显示 Walk invites、Keep walking 或 Walks & Postcards | [一起散步](#一起散步) |
| 找街坊、安排一天、加入社团或建房 | Neighbors、My Day、Clubs & Parties、Build a Home | [第一排场景卡](#逐项试玩) |
| 一起生活、陪孩子成长、找兼职或参加节庆 | Life Together、Family Tree、Jobs & Shops、Town & Festivals | [第二排场景卡](#逐项试玩) |
| 回复邀请、聊感情、照顾健康或上班 | Life Stories、Heart to Heart、Health & Work | [两天试玩](LIFE_STORIES.md#先玩两天) |
| 看家谱、排作息、调解分歧或共建集市 | Household、Bay Commons | [家族与社区](COMMONS.md) |
| 养育幼崽、看预报、进货收银、帮忙搬家或存钱 | Pet Families、Bay Weather、Shop Counter、Moving Day、Family Fund | [小店与家业](SHORE_LIFE.md) |

**两组容易混淆的入口**　已有店铺可以在 **Jobs & Shops** 管理员工和广告，再去 **Shop Counter** 逐单接待，两边共用库存和营业日。**Family Tree** 可以指定成年子女为继承人，**Family Fund** 用来预览资金分配，最终交接要回到 **My Life → Family Album** 确认。

## 一起散步

- [x] **约朋友或带家人出门**　点右上角的[散步来信](docs/screenshots/together/invite.png)。每天有一位街坊推荐一处地点，优先推荐还没集齐明信片的地方。可以婉拒，也能在 [19 位街坊](docs/screenshots/together/friends.png)中另约一位。在「街坊人生」或「相伴与家务」选好人再点「约对方散步」，就会带入当前人选。「成长与家谱」里可以选一个满三岁的孩子，点「全家出门」与伴侣[一起沿街走](docs/screenshots/together/family_walk.png)。
- [x] **走到现场，自己选结局**　出发后会带路，也能用摇杆或点地面接手。中途打开时间菜单或到达后选「稍后」，当天可从[时间菜单继续](docs/screenshots/together/resume.png)，重启后也有效。在「继续同行」里可以取消约定，过夜后约定自动失效。到达后可换三种取景角度，再选一种回应。每次用时 25 分钟，每天首次完成加 2 点好感，恢复社交、娱乐并练习一项技能。
- [x] **收集 25 张明信片和 50 个结局**　回到散步页点「明信片」，点开[大图](docs/screenshots/together/card.png)翻看。每处地点有两个圆点，再去一次换个回答就能点亮另一个。相册为最近六个不同地点各保留一张实景合影，其余卡片用插画和头像展示，已经发现的结局都会留下。
- [x] **看小镇一点点变样**　在「节庆与建设」里选项目，点「去现场看看」就会选好目的地。每个项目有两级外观。去花屿公园看[海风花园](docs/screenshots/together/garden.png)，白沙滩看[帆船码头](docs/screenshots/together/pier.png)，公寓看[新月公寓的露台](docs/screenshots/together/terrace.png)，车站看[海鸥钟楼](docs/screenshots/together/clock.png)，图书馆看[松树书屋](docs/screenshots/together/library.png)，超市看[夜市灯廊](docs/screenshots/together/market.png)。

## 逐项试玩

- [x] **一 · [街坊人生](docs/screenshots/lights/residents.png)**　首次进入 Neighbors、Life Stories、入住或打开已购住宅的 Home Life 时开启自主日程。19 位街坊各有工作、积蓄、住处和小秘密。下午去街上看他们结伴，点两人喝茶、调解或牵线。过夜再看[街坊通讯](docs/screenshots/lights/news.png)，可以发现升职、转行、添置东西、搬家、争执、恋爱、婚礼和新生儿。右上角可关闭自主日程。
- [x] **二 · [我的一天](docs/screenshots/lights/queue.png)**　从 [30 种性格](docs/screenshots/lights/traits.png)里选至多三种。十种日常行动各有节时、恢复或专长加成。根据六项需求、最近行动和今日心愿呈现 12 种心情。点「自主安排」生成建议，或自己插队、取消和重排，最多六项。点开始后才执行。散步和行动可暂停或选 1、2、4 倍速，需求随时间正常、减半或停止下降。成长可选两天一岁、四天一岁或暂停。
- [x] **三 · [社团与趣事](docs/screenshots/lights/clubs.png)**　选社团进入对应的[游乐节](README.md#海湾游乐节)游戏。每天共领一次奖，完赛得 10 元，刷新纪录得 18 元。也能约一到三位朋友[办聚会](docs/screenshots/lights/party.png)，按来宾喜好搭配野餐、舞会或茶会。十段[生活插曲](docs/screenshots/lights/story.png)各有两条分支，次日回来读后续。
- [x] **四 · [海边造家](docs/screenshots/lights/build.png)**　在八种地皮之间切换，先试画，再确认购地。每层 9 × 6 格，一层、二层和地下室都能改。拖动画地面、装门窗，平面图可摆 24 种家具与景观，三维布置可选 32 种，支持拆除和撤销。[入住后](docs/screenshots/lights/villa.png)可以走到家具旁互动，邀请街坊、做饭、练技能、种果树、维修、打扫和过夜。
- [x] **五 · [相伴与家务](docs/screenshots/lights/evening.png)**　朋友也能一起画晚霞、骑车或做甜点。恋爱后可按原约会关系同住、订婚和结婚。家里可以切换到伴侣做家务、兼职，把工资留下或存入共同账户。分房、和好、分开住和结束关系有各自条件及确认提示。
- [x] **六 · [成长与家谱](docs/screenshots/lights/school.png)**　可参加社区兴趣课。家庭可养育最多三个孩子，首胎后还可选择双胞胎。八个成长阶段有绘画、运动和机械三条培养方向，能得校园荣誉，22 岁后可工作。年满 70 岁、没有待产且所有子女成年后可主动交接，在家谱里看历代成员。
- [x] **七 · [工作与开店](docs/screenshots/lights/cafe.png)**　24 种兼职各有三步工作和四档晋升。可经营十类店铺，雇用原有街坊，安排进货、定价、广告、装修和扩建。每店每天营业一次，营业前可预估客流、工资和损益，亏损时另行确认。
- [x] **八 · [节庆与建设](docs/screenshots/lights/town.png)**　做义工或参加[花雨接力](docs/screenshots/lights/spring.png)、灯笼成双、抢收南瓜和雪人叠叠乐。每天首场赚贝壳，周末翻倍。六项公共设施各能升两级，影响活动时间、店铺客流、技能或房源。八户[新邻居](docs/screenshots/lights/settlers.png)轮流申请短租，最多同时入住五户，拜访能延长租期。

## 玩法边界

- 原公寓和租约保留。海边造家另有一栋可换地皮的住宅。同类设备共用耐久，果树每天合计收获一次。街坊换住处和短租家庭在各自页面展示，六项建设沿用海岸大道原有的目的地和出入口。
- 街坊的长期关系保留九组搭档与一位独立居民。所有人都能跨组结识新朋友，详见[街坊和家人的邀请](STREET_LIFE.md)。玩家决定是否恋爱成家。原有约会和公寓流程保留，育儿期间可以分房及和好。散步一次可约一位街坊，和同住伴侣出门最多带一个孩子。[家庭散步可以轮流带路](OPEN_HOUSE.md)，街坊也能自主恋爱、分手和重新选择伴侣。原公寓沿用首胎，家庭交接可指定成年子女。
- 「我的一天」的计划与三维住宅内每人的行动队列分别执行。离开相应页面时手动队列暂停。开启自主且空闲的家人会按游戏时段活动。暂停时间不影响玩家主动确认的活动耗时。保持需求仍会扣除练习和工作所标的体力。兼职与原主职并行。
- 本版实渲来自 Godot 桌面。安卓横屏触控、性能、切后台和旧档升级体验待真机验收。

## 验收记录

截至 2026 年 12 月 26 日，海岸开发版在隔离存档中通过 188 组构建回归和 5 组补充回归。[小店与家业](SHORE_LIFE.md)新增的六组共 5,077 项检查，包含货架换位、货车续装、接班重启和分期到账。Godot 桌面实渲在 1544×696 和 1024×768 各通过 173 项检查。安卓实机验收见[交接清单](HANDOFF.md#下一步--海岸版生活体验验收)。

以下保留早期各阶段的专项测试记录。

| 测试 | 主要验证内容 | 结果 |
| --- | --- | --- |
| `lights_life_test` | 108 次过夜、日程与邀请、性格和时钟、社团奖励、跨代、异常主档恢复和队列续玩 | 611 项通过 |
| `lights_build_test` | 建房、拖动撤销、门窗寻路、家具互动、收费与维护 | 530 项通过 |
| `lights_family_test` | 关系确认、家务账本、原首胎、双胞胎、兴趣课、连续两次交接 | 144 项通过 |
| `lights_town_test` | 全部兼职、店铺经营、建设与搬迁、四季游戏和存档检查 | 184 项通过 |
| `coast_lights_test` | 街头和公寓进入、八页操作、十个游戏往返、真实比赛领奖、保存重启 | 无窗口 105 项通过，桌面两种比例各 127 项通过 |
| `lights_walk_test` | 邀请、亲子出行、故事分支、照片上限、跨代和读档 | 804 项通过 |
| `lights_escort_test` | 跟随、转弯、过桥、人物去重和合影站位 | 254 项通过 |
| `lights_landmarks_test` | 六项建设的两级外观、时钟、灯光和场景释放 | 93 项通过 |
| `coast_walk_test` | 从街头、公寓出发，中断与读档续行，合影回看和每日奖励 | 无窗口 75 项通过，桌面两种比例各 97 项通过 |

[操作说明](README.md#万家灯火) · [扩展接口](EXTENSIONS.md#万家灯火) · [路线图](ROADMAP.md#万家灯火)
