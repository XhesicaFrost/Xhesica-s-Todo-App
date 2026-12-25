# 项目结构

`lib/main.dart` 配置应用主题、中文本地化和首页。

| 模块 | 职责 |
| --- | --- |
| `models/todo.dart` | 任务字段、优先级、回收期限和 JSON 序列化 |
| `models/repeat_schedule.dart` | 按本地日期和星期计算每天或每周的执行时间及本轮起点 |
| `models/deadline.dart` | 基于指定时刻计算剩余时间、逾期状态、百分比和显示文本，生成未来 24 小时的日程并选出追踪任务 |
| `widgets/live_clock.dart` | 每个列表共用一个时钟，页面隐藏或应用进入后台时暂停，恢复后按当前时间刷新 |
| `models/task_order.dart` | 排序规则和筛选后的手动调序 |
| `widgets/reorderable_task.dart` | 卡片长按、拖动、边缘滚动和无障碍操作 |
| `widgets/tracking_dial.dart` | 24 小时钟面、追踪任务和截止时间 |
| `widgets/hourglass.dart` | 按上下仓沙子面积绘制剩余比例 |
| `widgets/deadline_panel.dart` | 组合追踪表盘和时间轴 |
| `widgets/deadline_timeline.dart` | 绘制未来 24 小时时间轴，合并相邻标注并展开完整日程 |
| `widgets/panel_style.dart` | 面板配色、按实际剩余时长插值的倒计时颜色、临近截止时的卡片底色和数字样式 |
| `widgets/priority_mark.dart` | 卡片、追踪区和编辑页共用的优先级符号和读屏说明 |
| `widgets/task_card.dart` | 网格和列表共用的任务卡片、固定字位倒计时和完成反馈 |
| `widgets/completion_log.dart` | 按本地完成日期建立索引，统计当天数量，按需渲染分组日志 |
| `pages/home_page.dart` | 管理任务集合、排序和完成状态，在加载、恢复前台、跨日及任务变更时刷新重复任务 |
| `pages/edit_todo_page.dart` | 新建和编辑共用表单，处理截止时间、快捷时长、重复规则、颜色、优先级和备注 |
| `pages/search_page.dart` | 在首页的任务集合中搜索和筛选，编辑及完成操作回传首页 |
| `pages/trash_page.dart` | 恢复和永久删除任务 |
| `services/storage_helper.dart` | 串行写入本地文件，迁移旧数据并清理过期回收项 |
| `services/hitokoto_service.dart` | 首页自动获取随机一言，支持手动刷新，失败时返回空值 |

## 本地数据

应用在文档目录下存储 `todo_list.json`。每条任务的 `createdAt` 和 `dateTime` 分别表示创建时间和当前截止时间。沙漏上仓取本轮起点至截止时间之间尚未用完的时间比例，范围为 0 到 1。起点默认为创建时间，重复任务使用 `cycleStartedAt`。

钉选状态 `pinned` 和手动序号 `manualOrder` 均为可选字段。旧数据默认自动追踪并按截止时间排列。有手动顺序时，重新打开应用会恢复该顺序。

缺少 `repeat` 的记录按普通任务处理。重复规则存储 `hour`、`minute` 和 `weekdays`，空数组表示每天，1 到 7 表示周一到周日。执行日结束后，已完成的轮次以无重复规则的独立记录保留。原任务更新为下一轮，重置 `isDone` 和 `completedAt`。回收站内的任务暂停刷新。时间轴中的下次安排由规则推算，不额外写入文件。

完成时将勾选时刻写入 `completedAt`，撤销完成时清空。旧版没有保存完成时间，保留在单独的分组中，不计入当日完成数。

旧数据缺少 `createdAt` 时，第一次加载会补齐并写回，后续启动沿用这个时间。保存时先写入同目录的临时文件，再替换原文件。读取失败时提供重试入口，避免把原数据当作空列表保存。
