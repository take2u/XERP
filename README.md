# XERP 进销存系统

这是 XERP 进销存系统的**客户端下载与自动更新**仓库。

## 下载

给客户发这两个「最新版直链」即可（始终指向最新版本，无需翻 Releases 页面）：

- Windows 完整包：[winReleaseGit.zip](https://github.com/take2u/XERP/releases/latest/download/winReleaseGit.zip)
- macOS 完整包：[macReleaseGit.zip](https://github.com/take2u/XERP/releases/latest/download/macReleaseGit.zip)

> 也可以在 Releases 页面（https://github.com/take2u/XERP/releases/）点开最新版本的
> **Assets** 下载；页面里出现的 `Source code (zip/tar.gz)` 是 GitHub 自动生成的源码压缩包，
> 与安装程序无关，**请忽略**，不要发给客户。

### Windows

下载 `winReleaseGit.zip`：

- 解压到任意目录（建议 `D:\XERP`，路径不要含中文）。
- 双击 `T-ERP.bat` 启动，首次运行会自动初始化数据库并创建桌面快捷方式。

### macOS

下载 `macReleaseGit.zip`：

- 解压到任意目录（如「应用程序」）。
- 双击 `T-ERP.command` 启动，首次运行会自动初始化数据库。

**首次打开提示「无法验证/有危害」的处理方法**（浏览器下载的文件会带隔离标记，属 macOS 正常安全机制）：

打开「终端」，执行（把路径换成你的解压目录）：

```bash
xattr -dr com.apple.quarantine /Applications/XERP
```

然后再双击 `T-ERP.command` 即可。也可以在「系统设置 → 隐私与安全性」底部点击「仍要打开」。

## 自动更新

程序每次**冷启动**都会自动检查最新版本：

- Windows：双击 `T-ERP.bat` 时自动检查并更新。
- 有新版本会自动下载更新包并替换程序和网页，客户数据（`data`）与上传文件（`web\uploads`）不会受影响。
- 断网或 GitHub 暂时不通时，超时后照常启动系统，不会卡住。

> 更新源默认走 GitHub，国内网络连不上时自动回退到 Gitee（码云）镜像。
> 当前 macOS 客户端支持手动下载安装，自动更新正在适配中。

## 更新包（已安装用户）

- Windows：`winUpdateGit.zip`
- macOS：`macUpdateGit.zip`

## 版本说明

- 版本号格式：`年.月.日`（同日多版追加序号），如 `2026.12.06`。
- 正式版需授权码激活；授权码由开发商单独提供，不随安装包分发。

## 镜像

- GitHub（主）：https://github.com/take2u/XERP
- Gitee（国内镜像）：https://gitee.com/heartz88/XERP
