🚀 RackNerd VPS 自动化管理脚本（updated 2026.12.02)
📥 一键安装 / 更新命令
在服务器终端（Root 权限下）直接复制并运行以下命令：

curl -fsSL https://raw.githubusercontent.com/strangewalker/vps/refs/heads/main/vps.sh -o /usr/local/bin/vps && chmod +x /usr/local/bin/vps && vps

📖 命令说明与原理解析
curl -fsSL ... -o /usr/local/bin/vps
从 GitHub 仓库下载最新的脚本源码，并保存到系统全局命令目录 /usr/local/bin/，同时重命名为简洁的 vps。

chmod +x /usr/local/bin/vps
赋予该全局命令可执行权限。

&& vps
脚本安装/更新完成后，立刻自动执行 vps 命令，无缝唤出你的管理系统交互菜单。

💡 使用指南
以后无论你当前处于服务器的哪个目录，只需随时在终端中输入：
vps

即可再次打开管理界面，进行系统加固、防火墙配置及状态看板查看。
