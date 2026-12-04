# 绩记 · 项目约定

给未来的自己 / 接手的人。读一遍能避开几个已经踩过的坑。

## 这是什么

Flutter 原生 Android 应用。高中成绩记录与诊断。
纯本地、无账号、无服务器。数据存在 SharedPreferences 的 JSON 里。

## 绝对不要改的东西

- **`applicationId` 必须是 `com.jiji.jiji`**。改了就无法覆盖安装，学生只能卸载重装，三年数据全丢。
- **签名密钥**。见 `SIGNING.md`。丢了等于永久失去更新能力。

## 构建注意事项（Windows 特有）

- **Kotlin 增量编译已关闭**（`android/gradle.properties`）。开着会在 Windows 上锁死缓存，报 `Could not close incremental caches`。
- **NDK 固定为 `30.0.16248370`**。改成 `flutter.ndkVersion` 会触发联网下载 Flutter 默认的 28.2版本。
- 首次构建约 8 分钟（下载 SDK/CMake），之后增量约 30 秒。

## 代码约定

### 指标计算只能在 `lib/data/metrics.dart`

百分位、优势度、稳定性、波动带——全部是纯函数，且有单测覆盖。
**不要在图里或页面里现算**，否则同一份数据在不同页面会给出不同结论。

核心：主刻度是**百分位**不是裸分。裸分跨卷不可比。

### 数据模型改动必须配迁移

`JijiStore` 带 `schemaVersion`。改结构时：
1. 提升 `kSchemaVersion`
2. 在 `JijiRepository._migrate` 里加一级 `case`
3. **永不跳级**，v1→v2→v3 逐级走

读取失败时会先把原始 JSON 备份到 `_backupKey` 再退回空库。不要改成静默丢弃。

### 颜色不要直接写常量

`JijiColors.inkSoft` 在暗色下太暗。页面里要么用 `Theme.of(context)` 取色，要么自己判 `brightness`。
已经因为这个出过一次「墨字压墨底」的 bug（诊断卡片）。

**涨跌不用红绿**。用 `rise`(青绿) / `fall`(琥珀)。红色已被印章占用，且「红=退步」在成绩场景里加重焦虑。

### 不知道就说不知道

没有排名数据时，`percentile()` 返回 `null`，不要用得分率冒充百分位，也不要出「均衡」这种结论。
`Diagnosis.build()` 在无位置数据时返回 `null`。这是产品价值观，不是技术限制。

## 测试

```bash
flutter test      # 12 个用例，覆盖指标算法与序列化
flutter analyze   # 应零 error
```

改 `metrics.dart` 后必须跑测试。之前「波动带」的噪声下限就是测试抓出来的。

## 有意不做

- OCR 识别成绩单（准确率撑不起信任 + 违反纯本地）
- 赋分自动换算（需全年级原始分分布，拿不到）
- 账号 / 多设备同步（违反纯本地定位）
- 班级排行榜（私人工具不是攀比工具）

## 图标

`dart run tool/gen_icon.dart` 重新生成。
纯 Dart 手写 PNG 编码，不依赖 Flutter 运行时——因为 `dart run` 直接编 Flutter 的 `TextPainter` 会报 exhaustiveness 错误。
