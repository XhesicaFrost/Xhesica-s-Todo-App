# 项目结构

`lib/main.dart` 配置应用主题、中文本地化和首页。

| 模块 | 职责 |
| --- | --- |
| `models/todo.dart` | 任务字段、优先级、回收期限和 JSON 序列化 |
| `models/deadline.dart` | 基于指定时刻计算剩余时间、逾期状态、百分比和显示文本，汇总各时间段的任务并选出最近的截止时间 |
| `widgets/live_clock.dart` | 每个列表共用一个时钟，页面隐藏或应用进入后台时暂停，恢复后按当前时间刷新 |
| `widgets/deadline_panel.dart` | 显示下一项截止任务、剩余时间仪表和可筛选的时间分布 |
| `widgets/deadline_timeline.dart` | 绘制未来 24 小时时间轴，合并相邻标注并展开完整日程 |
| `widgets/panel_style.dart` | 面板配色、各时间段的颜色及等宽数字样式 |
| `widgets/task_card.dart` | 网格和列表共用的任务卡片及分段时间条 |
| `pages/home_page.dart` | 管理任务集合、排序、完成状态和页面间的数据更新 |
| `pages/edit_todo_page.dart` | 新建和编辑共用表单，处理截止时间、快捷时长、颜色、优先级和备注 |
| `pages/search_page.dart` | 在首页的任务集合中搜索和筛选，编辑及完成操作回传首页 |
| `pages/trash_page.dart` | 恢复和永久删除任务 |
| `services/storage_helper.dart` | 串行写入本地文件，迁移旧数据并清理过期回收项 |
| `services/hitokoto_service.dart` | 打开每日一言时获取句子 |

## 本地数据

应用在文档目录下存储 `todo_list.json`。每条任务的 `createdAt` 和 `dateTime` 分别表示创建时间和截止时间。剩余时间条取两者之间尚未用完的时间比例，范围为 0 到 1。完成状态由 `isDone` 独立保存。

旧数据缺少 `createdAt` 时，第一次加载会补齐并写回，后续启动沿用这个时间。保存时先写入同目录的临时文件，再替换原文件。读取失败时提供重试入口，避免把原数据当作空列表保存。
