# 签名与发版

## 为什么这件事不能马虎

Android 的规则：**同一个 `applicationId` + 同一把签名密钥，才允许覆盖安装，且保留数据。**

密钥丢了，学生只能卸载重装——三年成绩全没。
`applicationId` 改了，效果一样。

这是本项目唯一一条"做错一次就没救"的红线。

**`applicationId` 固定为 `com.jiji.jiji`，永远不要改。**

---

## 第一步：生成密钥（只做一次）

```bash
keytool -genkey -v \
  -keystore jiji-release.jks \
  -keyalg RSA -keysize 2048 -validity 36500 \
  -alias jiji \
  -storetype JKS
```

有效期设 36500 天（100 年）。Android 要求密钥有效期覆盖应用的上架周期，
设成 25 年会出事。

## 第二步：立刻备份

生成后**马上**把 `jiji-release.jks` 复制到**两个独立位置**：

1. 密码管理器附件
2. 私人网盘（不要放公开分享链接）

同时把下面三项记在密码管理器里：

- keystore 文件
- storePassword
- keyPassword（可以与 storePassword 相同）
- alias：`jiji`

## 第三步：接入构建

新建 `android/key.properties`（**不进 Git**）：

```properties
storePassword=你的store密码
keyPassword=你的key密码
keyAlias=jiji
storeFile=../jiji-release.jks
```

`android/app/build.gradle.kts` 里把 release 的签名改掉：

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
  keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
  ...
  signingConfigs {
    create("release") {
      keyAlias = keystoreProperties["keyAlias"] as String
      keyPassword = keystoreProperties["keyPassword"] as String
      storeFile = file(keystoreProperties["storeFile"] as String)
      storePassword = keystoreProperties["storePassword"] as String
    }
  }
  buildTypes {
    release {
      signingConfig = signingConfigs.getByName("release")
    }
  }
}
```

## 第四步：构建

```bash
flutter build apk --release --split-per-abi
```

`--split-per-abi` 会输出三个包，体积各减一半左右：

| 文件 | 适用 |
|---|---|
| `app-armeabi-v7a-release.apk` | 老设备（少见） |
| `app-arm64-v8a-release.apk` | **绝大多数手机，发这个** |
| `app-x86_64-release.apk` | 模拟器 |

不分包的通用包是 48.8 MB，分 abi 后 arm64 约 20 MB 上下——发给同学省流量。

---

## 分发

1. 在 GitHub 建 Release，上传 `app-arm64-v8a-release.apk`
2. 写一个静态下载页（GitHub Pages 即可，零服务器零维护），写明：
   - 「下载安装」
   - 「首次安装需允许安装未知来源应用」
   - 「数据只存在你手机上，请定期导出备份」
3. 国内访问 GitHub 慢的话，同时在蓝奏云/夸克放一份镜像，页面上两个链接都列出来

**iOS 说明**：IPA 不能像 APK 那样自由分发，需要 Apple Developer 账号（$99/年）且必须用 Mac 构建。
项目保留了 Web 编译能力（`flutter build web`）作为 iOS 同学的兜底入口。

---

## 发版检查清单

- [ ] `version:` 在 `pubspec.yaml` 里 +1（`1.0.0+2` → `1.0.1+3`，`+` 后面是 versionCode 必须递增）
- [ ] `flutter test` 全绿
- [ ] `flutter analyze` 零 error
- [ ] 装在真机上走一遍：建档案 → 录一场 → 看趋势
- [ ] 导出一次备份，确认 JSON 能正常生成
- [ ] `applicationId` 仍是 `com.jiji.jiji`
- [ ] 签名密钥仍能正常读到（构建日志里不应出现使用 debug 签名的提示）
