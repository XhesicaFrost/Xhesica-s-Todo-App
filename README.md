# 📝 Xhesica's Todo App

Flutter 任务面板。顶部用 24 小时表盘追踪一项任务，时间轴和卡片显示其他安排。

- 点表盘编辑追踪的任务。点「切换」可以钉选任意进行中的任务，也可以恢复「自动追踪」。完成或删除钉选任务后，表盘自动追踪最近即将截止的任务。切换列表或调整排序不会改变追踪目标。
- 绿色圆点表示现在，菱形表示截止时刻。超过 24 小时时，蓝色底环表示还有整天，亮弧表示扣除整天后剩余的时间。例如还剩 2 天 6 小时，表盘显示一圈底环和四分之一圈亮弧。进入最后 24 小时后，亮弧从满圈逐渐缩短。
- 时间轴从现在开始，标出未来 24 小时内的截止时间和任务名称，每个小刻度代表一小时。相邻标注空间不足时，“+N”表示这组还有 N 项。点时间轴可按时间顺序查看全部任务，再点任意一项进入编辑。
- 右侧视图按钮可在任务网格和带备注的列表间切换。

## ✨ 功能特点

### 完成日志

- 「已完成」旁的数字只计算今天勾选的任务，按本地时间在零点归零。切换标签不会切换追踪目标或时间轴。
- 日志按完成时间倒序分组。点日历按日期查看，点叉号返回全部记录。旧版未保存完成时间的任务保留在「时间未记录」中。
- 点任务名称查看或编辑，点绿色对勾重新开启，左滑移入回收站。重复任务换到下一轮后，上一轮保留为独立记录，重新开启旧记录不会改变后续计划。

### 普通任务和重复任务

- 普通任务只设置一次截止时间。旧版本保存的任务也归为普通任务。
- 重复任务可以每天执行，也可以每周选一天或多天，例如每周二、周四晚上 20:30 跑步。新建或修改重复规则后，从下一个符合规则的时间开始。
- 当天错过执行时间会显示逾期，仍可补勾。执行日结束后，按设备本地时间在零点切换到下一次，重新开始倒计时。重新打开应用时会自动补刷新，保留已完成的记录，跳过错过的轮次。
- 时间轴会提前显示未来 24 小时内的下一次安排，点开日程可看到「下次」标记。任务卡只显示当前一轮。删除重复任务会同时停止后续安排。

### 倒计时与沙漏

- 表盘、时间轴和卡片按实际剩余时间连续变色。一天前是蓝色，剩 12 小时为薄荷绿，6 小时为金黄，1 小时为橙色，到期变红。最后一小时卡片底色也会逐渐变暖。已完成的任务恢复普通底色。
- 卡片沙漏上仓的沙子面积代表本轮剩余时间占比。比如上午 9 点创建的任务下午 5 点截止，下午 1 点上下两仓的沙量相等。勾选圆圈才表示完成任务。
- 不足 24 小时按时、分、秒显示，较长的任务显示天数和小时。逾期任务显示已超出的时长，自动排序时置顶，手动排序时保留位置。
- 修改普通任务的截止时间会按原始创建时间重新计算比例。旧版本没有记录创建时间，升级后首次读取时会保存计算起点。
- Android 调试版的应用 ID 是 `com.xhesica.todolist.preview`，可以与正式版并存，数据各自独立。

### 🎯 核心功能
- **📋 待办事项管理** - 创建、编辑、删除待办事项
- **⏰ 时间管理** - 设置截止时间，自动识别超时项目
- **🎨 颜色分类** - 自由选择颜色标记不同类型的任务
- **💾 本地存储** - 数据本地保存，离线可用

### 🌟 特色功能
- **🚨 超时提醒** - 超时任务自动置顶并高亮显示
- **🌸 每日一言** - 集成一言API，每日励志语录
- **🎨 个性化** - 支持无色和自定义颜色选择
- **📱 响应式设计** - 适配不同屏幕尺寸

## 🛠️ 技术栈

- **Framework**: Flutter 3.35.3
- **Language**: Dart
- **Storage**: 本地文件存储 (path_provider)
- **API**: 一言API (hitokoto.cn)
- **UI**: Material Design 3

## 📦 依赖项

```yaml
dependencies:
  flutter:
    sdk: flutter
  path_provider: ^2.0.11      # 本地存储
  http: ^1.1.0                # 网络请求
  flutter_colorpicker: ^1.0.3 # 颜色选择器
```

## 🚀 安装和运行

### 环境要求
- Flutter SDK 3.35.3（与 CI 一致）
- Dart SDK 3.9.2（随 Flutter 提供）
- Android SDK (用于Android构建)

### 安装步骤

1. **克隆仓库**
   ```bash
   git clone https://github.com/XhesicaFrost/Xhesica-s-Todo-App.git
   cd Xhesica-s-Todo-App
   git switch feat/quest-countdown
   ```

2. **安装依赖**
   ```bash
   flutter pub get
   ```

3. **运行应用**
   ```bash
   # 代码检查与测试
   flutter analyze
   flutter test

   # 调试模式
   flutter run

   # 发布模式
   flutter run --release
   ```

4. **构建APK**
   ```bash
   # 独立安装的预览版
   flutter build apk --debug

   # 正式版
   flutter build apk --release
   ```

## 使用说明

1. 点底部「新任务」。普通任务可以选择日期和时间，也可以选从保存时开始计算的快捷时长。重复任务选择「每天」或「每周」并设置执行时间，选择「每周」时还要选中至少一天。
2. 点卡片编辑任务，点右侧圆圈完成任务。在「已完成」里点绿色对勾可以重新开启。
3. 长按卡片，拖到目标位置松手即可调整顺序。网格和列表都支持拖动，在屏幕边缘停留可滚动。排序菜单可切换手动排序、截止时间和优先级。手动顺序保存在本机，时间轴始终按时间排列。
4. 左滑卡片或在编辑页删除任务，右上角「更多」里可以打开回收站，7 天内可恢复。
5. 点放大镜按标题、备注、优先级、状态、颜色或日期搜索。打开首页时自动获取随机一言。点标题旁的刷新按钮换一句，点句子可查看全文。获取失败时显示「Time is running out」。
6. 在编辑页设置优先级。卡片和追踪区用「!」表示重要，「»」表示紧急，「»!」表示两者兼有，普通任务留空。倒计时颜色只随剩余时间变化。

倒计时数字和表盘使用 [Chakra Petch](https://github.com/google/fonts/tree/main/ofl/chakrapetch)，按 [SIL Open Font License 1.1](assets/fonts/ChakraPetch-OFL.txt) 随应用分发。面板标题、追踪任务名和卡片标题使用[得意黑 Smiley Sans](https://github.com/atelier-anchor/smiley-sans/releases/tag/v2.0.1)，随附 [SIL Open Font License 1.1](assets/fonts/SmileySans-OFL.txt)。一言和备注沿用系统字体。

开发说明见[项目结构](PROJECT_STRUCTURE.md)。

## 🔄 自动构建

本项目配置了GitHub Actions，支持：

- **自动构建** - 推送代码到main分支自动构建APK
- **手动触发** - 此分支默认只构建签名 APK 和 AAB，构建产物保留 30 天。
- **公开发布** - 手动构建时勾选发布选项，或推送以 `v` 开头的版本标签。

### 手动触发构建
1. 进入GitHub仓库的Actions页面
2. 选择 "Build and Release APK" 工作流
3. 点击 "Run workflow"
4. 选择 `feat/quest-countdown` 分支，版本号留空时沿用 `pubspec.yaml`。仅在需要公开发布时勾选 “Publish signed packages to GitHub Releases” 并填写发布说明。
5. 构建完成后在本次运行的 Artifacts 区域下载 APK 和 AAB。

## 📈 版本历史

### v1.0.0 (2025-9-11)
- 🎉 首次发布
- ✅ 基础待办事项功能
- 🎨 颜色分类系统
- ⏰ 超时提醒功能
- 🌸 每日一言集成

## 🤝 贡献指南

欢迎提交Issue和Pull Request！

1. Fork本仓库
2. 创建功能分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送分支 (`git push origin feature/AmazingFeature`)
5. 创建Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情

## 👩‍💻 作者

**Xhesica Frost**
- GitHub: [@XhesicaFrost](https://github.com/XhesicaFrost)

## 🙏 致谢

- [一言API](https://hitokoto.cn/) - 提供每日励志语录
- [Flutter团队](https://flutter.dev/) - 优秀的跨平台框架
- [Material Design](https://material.io/) - 设计系统指导

---

⭐ 如果这个项目对您有帮助，请给它一个星标！
