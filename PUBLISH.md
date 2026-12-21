# 发布到 GitHub

这个目录已经是本地 Git 仓库，默认分支为 `main`。提交身份暂时使用
`DouSave MD3 <dousave-md3@users.noreply.github.com>`，发布前建议改成你自己的：

```bash
git config user.name "你的 GitHub 用户名"
git config user.email "你的 GitHub 邮箱"
git commit --amend --reset-author --no-edit
```

## 方式 A：使用 GitHub CLI

```bash
gh auth login
gh repo create dousave-md3 --public --source=. --remote=origin --push --description "Material Design 3 UI layer for DouSave"
```

仓库名可以改成你喜欢的名字。`gh auth login` 按提示在浏览器里完成授权即可。

## 方式 B：手动创建

先在 GitHub 网页上新建一个空仓库 `dousave-md3`，然后：

```bash
git remote add origin https://github.com/<你的用户名>/dousave-md3.git
git push -u origin main
```

## 发布安装包

本仓库不包含原版闭源 APK 的业务代码。发布前请确认你是否有权分发包含原版
业务代码的安装包。

```bash
cp /path/to/无水印下载-11-1.3.3.apk input/original.apk
./build.sh
```

构建产物 `无水印下载-MD3-1.0.apk` 被 `.gitignore` 忽略，不会进入源码提交。
如果你有分发权限，可以把它作为 GitHub Release 的附件上传；否则只发布源码。

## 注意

- `input/original.apk`、`keys/`、`build/` 和所有 APK/DEX 都被忽略。
- 这个仓库的开源部分是 MD3 界面层和编译桩，许可证为 MIT。
- 原版应用业务代码的版权归原作者，详见 `NOTICE.md`。
