# 三维小店与搬家

从时钟打开 My Life → Town Life，选择 Shop Counter 或 Moving Day。

## Shop Counter

- 开店后从 Display 选中商品。四类在售商品会随店型变化，点击 Buy 1 或 Buy 3 进货，货架上的小箱子会落到托盘前方。数字显示实际库存。调整售价，再点 Shelf 1 至 Shelf 3 决定上架和换位。
- Counter 的三个陈列位与 Display 使用同一顺序。顾客形象来自当前订单里的街坊。看清请求、预算与是否需要礼品包装。点货架再选 Bag 或 Wrap，也可以直接拖到对应按钮。缺货时货架留空，需要先回 Display 进货。成交后可看到商品装袋或包成礼盒，上一位客人带走商品，下一位来到柜台。下一单可直接操作。
- Sign 可以预览店名和雨篷颜色，Ledger 展示店面与最近八笔成交。十类店铺继续使用原有资金、存货、员工和经营账本。切页或退出会结束演示，不影响已完成的交易。

## Moving Day

看街坊搬家的原因，选择两套房源之一。货车驾驶室坐着这次搬家的街坊。车厢仍有四列三排，深色斜纹处不可装载。选择沙发、衣柜或书桌后，可用 Turn 旋转，再点预计占用范围左上角的格子。Hint 显示推荐区域和起始格，再点已装车的家具可卸货。三件装好后点 Move in，耗时 35 分钟。新住址、搬运费用和关系变化沿用搬家记录，到 Recent moves 可以看新家并前往串门。

模型随操作更新。中断后仍从已保存的商品、订单和装车位置继续。两项功能沿用原存档格式。

## 静音验证

`tools/lights_shop_stage_test.gd` 检查十类店铺、四十个商品位置、采购、拖放、顾客、打包、跳单、六种车厢装载、旋转卸货、重进续装与视口释放。原有回归保留 `tools/lights_shopfront_test.gd`、`tools/lights_moving_test.gd` 和 `tools/coast_shore_test.gd`。在隔离测试目录运行，使用 `--headless --audio-driver Dummy` 与 `-- --smoke --coast`。
