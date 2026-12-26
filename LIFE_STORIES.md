# 枫叶湾 · 小镇里的每一天

海岸开发版，2026 年 12 月 26 日。点左上角时钟，进入 **My Life → Town Life**。底部三项按需开启，不买房也能用。继续原人生存档即可，恋爱和成家仍由玩家选择。以下截图来自桌面 Godot 运行画面。

[![Town Life](docs/screenshots/lifestories/directory.png)](docs/screenshots/lifestories/directory.png)

**本轮更新**　[Street Life 和家庭邀请](STREET_LIFE.md)加入了街坊跨组结友、街头见面、两天合办活动和家人主动邀请。原有四页保留，点 **Life Stories** 顶部右侧第五页进入。

## 先玩两天

第一天打开 **Life Stories → Invitations**。记下[今天来约你的人](docs/screenshots/lifestories/invite.png)，选 **Meet later**。到 **Around Town** 看看对方此时在哪里、想实现什么愿望。去上班或散步，17 点后回来点 **Join in**。临时改变主意可以打电话取消，当天一起完成散步也算赴约。

点 **Turning Points**，看一件生活小事如何往下发展。打开选择后能再确认一次。第二天醒来，看看同一个人带来的消息，再去 **Heart to Heart → Keepsakes** 回忆前一天的事。角色和后续保存在档里，每次开局遇到的情节会有不同。

| 第一天 | 后续 |
| --- | --- |
| ![生活中的意外](docs/screenshots/lifestories/choice.png) | ![隔日的故事](docs/screenshots/lifestories/tomorrow.png) |

## 十项玩法清单

- [x] **01　人物自主行动**　[Home Life](docs/screenshots/lifestories/family.png) 里每个人可以独立开关 Auto。主角默认手动。家人会权衡需求、性格、心愿和分工，照顾婴儿、安慰难过的人、修理家电、喂宠物或准备家庭餐。点 Queue 查看当前自主行动的原因。已经排好的行动优先，并为队列里的做饭预留食材。
- [x] **02　全城生活**　[Life Stories → Around Town](docs/screenshots/lifestories/town.png) 记录 19 位成年街坊的精力、社交、现金、工作和八种心愿。每天 08:00、10:00、13:00、15:00、17:00、19:00 更新，已有约会和访客优先。收入低时会接差事，朋友会碰面、争吵或和好，成家的街坊会分担开销。点 **Help out** 可以推进心愿，每天帮一次。过夜还会更新原来的 **Neighbors → Town News**。
- [x] **03　连锁事件**　[Turning Points](docs/screenshots/lifestories/kitchen.png) 有 23 个事件节点、64 种回应。18 种额外回应由技能、感情或团队信任解锁。新手烤焦点心可能引发厨房事故，点灶台旁的感叹号，请邻居帮忙、花钱修理或靠编程技能自己修。后续可能是聚餐、食谱、义卖或安全检查。火情以提示和事后选择表现。人物、后续和实际花费用同一份存档。
- [x] **04　恋爱关系**　[Heart to Heart → Feelings](docs/screenshots/lifestories/feelings.png) 支持暗恋、写情书、主动告白、吃醋、道歉、分手后重新追求和每满七天的纪念活动。先一起出游两次，在 Friends' Stories 收集纪念品。好感到 15 后，信任和性格也会影响表白。约会走原有的 First Date 流程。对方说想做朋友后，不会反复主动表白。孕期或已有孩子的家庭保留原有关系保护。
- [x] **05　人物记忆**　[Promise](docs/screenshots/lifestories/promise.png) 可安排明天一起做的事。[Keepsakes](docs/screenshots/lifestories/keepsakes.png) 每人保留最近 16 条共同经历。履约、帮忙、送礼、失约、争吵和道歉影响信任、感激和积怨。一起回忆过去或谈清分歧会改变下一次互动。
- [x] **06　家庭分歧**　同住后打开 [Council](docs/screenshots/lifestories/parenting.png)。可以协商洗衣、打扫、储蓄、共同收入、陪伴孩子和上课，也可以暂时不理会。约定每天一次，次日按实际行动结算。答应自己做的家务，在 Life Together 或三维住宅完成都有效。家人代劳不能替你履约。
- [x] **07　身体变化**　[Health & Work → Wellbeing](docs/screenshots/lifestories/health.png) 记录成年主角的体型、肌肉、压力、体力和日常习惯。训练、饮食和休息会改变状态，街景和住宅里的成年主角同步体型。年龄影响恢复和训练消耗。感冒、肌肉酸痛和过劳时可休息或看诊。
- [x] **08　深度职业**　[Workmates](docs/screenshots/lifestories/team.png) 认识主管、同事和对手。五份主职共有 15 个[项目](docs/screenshots/lifestories/project.png)和 15 个岗位事件。选择合作或独立完成，到实际工作地点上两班。第一班后能处理分歧，第二班后在截止日前提案。排名、工作时间、压力和人际关系影响竞争。赢得职级后每班可加 6、14 或 24 美元。也可以申诉、辞职、失业后再应聘或通过同事内推复职。
- [x] **09　房屋和庭院**　**Build a Home → Build → Rooms & Yard**。拖框[建房、扩建、打通隔墙或清空](docs/screenshots/lifestories/rooms.png)，选择房间用途、墙面、门的朝向和家具方案，或切换到 [Yard](docs/screenshots/lifestories/yard.png) 的八种庭院。先预览再 Apply，支持撤销。原来的三层住宅每层仍为 9×6 格，改造在地块内进行。
- [x] **10　人生转折**　偶遇、意外继承、工作变动和资金危机都会带来选择。缺钱时可借 80 美元、分期偿还 96 美元，或申请破产。破产后清掉本次借款，接下来三笔故事收入交给受托人，已有房产保留。向社区捐助三次还可开办工作坊。到 [Journal](docs/screenshots/lifestories/journal.png) 还款和查看近期记录。

## 时间与存档

- 首次进入 Neighbors、Life Stories、入住或打开已购的 Home Life 时开始模拟。可从 Around Town 或 Neighbors 关闭 **Schedules**。关闭时取消当日街坊邀请，不追扣失约。恋爱承诺和工作项目有自己的期限。
- 使用游戏内时钟，退出游戏后停表。离家时，有排队任务的家人会等你回来。开启自主且空闲的家人按时段活动。住宅内逐步寻路，街坊家庭按记录推进，未给每一家生成可进入的三维室内。
- 跨代时重新建立个人感情、身体和当前计划，住宅、邻里、家族账务和职业履历保留。原有家庭档仍保存在本机。安卓 0.27.0 下载包未包含这一轮开发内容。
