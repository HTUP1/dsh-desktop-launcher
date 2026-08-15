# open-dsh.ps1 配置模板：复制本文件为 config.ps1 并修改。
# 所有变量均可选；留空（或删除行）则使用自动探测/默认值。
# config.ps1 已被 .gitignore 排除，不会上传到仓库。

# node.exe 路径（未设置时自动探测 PATH 中的 node）
$NodePath = 'C:\Program Files\nodejs\node.exe'

# dsh CLI 入口：建议填 bin.js 的绝对路径
# （npm 全局安装可用 `npm root -g` 查看；npx 方式安装在
#   %LOCALAPPDATA%\npm-cache\_npx\<hash>\node_modules\@deepseek-ai\dsh\lib\bin.js）
$DshCli = 'D:\path\to\node_modules\@deepseek-ai\dsh\lib\bin.js'

# dsh web 工作目录（默认：脚本所在目录）
$WorkDir = 'D:\path\to\your\workspace'

# DeepSeek Harness 控制台地址（默认 http://127.0.0.1:3080）
$WebUrl = 'http://127.0.0.1:3080'

# Microsoft Edge 路径（留空则用系统默认浏览器）
$EdgePath = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'

# DSH_HOME 数据目录（默认 %USERPROFILE%\.dsh）
$DshHome = "$env:USERPROFILE\.dsh"

# 启动 dsh web 前附加到 PATH 的目录（分号分隔；用不到可留空）
$ExtraPath = ''
