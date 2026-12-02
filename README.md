# vps
vps shell etc
#一键命令

curl -fsSL https://raw.githubusercontent.com/strangewalker/vps/refs/heads/main/vps.sh -o /usr/local/bin/vps && chmod +x /usr/local/bin/vps && vps

#命令说明：
#curl -fsSL ... -o /usr/local/bin/vps：从你的 GitHub 仓库下载脚本，并直接保存到系统全局命令目录中，重命名为 vps。

#chmod +x /usr/local/bin/vps：赋予该命令可执行权限。

#&& vps：安装完成后，立刻自动执行 vps 命令，呼出你的管理系统菜单。

#以后无论在服务器的哪个目录下，只需随时输入 vps 回车，即可再次打开管理界面。
