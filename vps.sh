#!/bin/bash

# --- 权限检查 ---
if [ "$EUID" -ne 0 ]; then
  echo -e "\033[0;31m错误: 请使用 root 权限运行此脚本 (sudo vps)！\033[0m"
  exit 1
fi

# --- 颜色定义 ---
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
BOLD='\033[1m'
PLAIN='\033[0m'

# --- 菜单界面 ---
show_menu() {
    clear
    echo -e "${BLUE}${BOLD}============================================${PLAIN}"
    echo -e "${BLUE}${BOLD}    RackNerd VPS 固化管理系统 (v8.0)       ${PLAIN}"
    echo -e "     --- SSH 深度加固 & SSL 增强终极版 ---   "
    echo -e "${BLUE}${BOLD}============================================${PLAIN}"
    echo -e "  ${GREEN}1.${PLAIN} 执行【系统瘦身】 | ${GREEN}2.${PLAIN} 执行【网络加固 (BBR)】"
    echo -e "  ${GREEN}3.${PLAIN} 执行【SSH 安全】 | ${GREEN}4.${PLAIN} 执行【资源扩容 (Swap)】"
    echo -e "--------------------------------------------"
    echo -e "  ${YELLOW}5.${PLAIN} ${BOLD}开启防火墙 (基础版)${PLAIN}"
    echo -e "  ${YELLOW}6.${PLAIN} ${BOLD}开启防火墙 (CF 全端口模式)${PLAIN}"
    echo -e "  ${RED}7.${PLAIN} ${BOLD}关闭防火墙 (停止拦截)${PLAIN}"
    echo -e "--------------------------------------------"
    echo -e "  ${GREEN}8.${PLAIN} 部署【增强状态看板】(含证书/防火墙)"
    echo -e "  ${GREEN}9.${PLAIN} 系统维护清理"
    echo -e "  ${CYAN}S.${PLAIN} 实时状态预览 | ${RED}R.${PLAIN} 紧急恢复初始化"
    echo -e "  ${BOLD}Q.${PLAIN} 退出"
    echo -e "${BLUE}============================================${PLAIN}"
}

# --- 1. 系统瘦身 ---
step_1() { 
    echo -e "${YELLOW}正在清理 Snap 及无用组件...${PLAIN}"
    apt-get purge snapd -y >/dev/null 2>&1
    rm -rf ~/snap /var/cache/snapd >/dev/null 2>&1
    echo -e "${GREEN}瘦身完成${PLAIN}"
    sleep 1 
}

# --- 2. 网络加固 ---
step_2() { 
    echo -e "${YELLOW}正在写入 BBR 及网络优化策略...${PLAIN}"
    cat <<EOT > /etc/sysctl.d/99-proxy-optimize.conf
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
net.ipv4.ip_forward=1
net.ipv4.conf.all.route_localnet=1
EOT
    sysctl --system >/dev/null 2>&1
    echo -e "${GREEN}网络加固完成 (BBR 已激活)${PLAIN}"
    sleep 1 
}

# --- 3. SSH 安全深度加固 (v8.0 修复版) ---
step_3() { 
    echo -e "${YELLOW}正在深度加固并修改 SSH 端口至 52222...${PLAIN}"
    
    # 1. 备份原配置
    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak >/dev/null 2>&1

    # 2. 注释掉主配置中所有已有的 Port 行
    sed -i 's/^[#[:space:]]*Port[[:space:]]\+.*/#&/' /etc/ssh/sshd_config

    # 3. 清理 /etc/ssh/sshd_config.d/ 下的子配置 Port 冲突
    if [ -d /etc/ssh/sshd_config.d/ ]; then
        sed -i 's/^[#[:space:]]*Port[[:space:]]\+/#&/' /etc/ssh/sshd_config.d/*.conf 2>/dev/null
    fi

    # 4. 写入明确的新端口
    echo "Port 52222" >> /etc/ssh/sshd_config

    # 5. 自动在 UFW 中放行新端口
    if command -v ufw >/dev/null 2>&1 && [ "$(ufw status | head -n 1 | awk '{print $2}')" = "active" ]; then
        ufw allow 52222/tcp >/dev/null 2>&1
    fi

    # 6. 测试配置语法并重启服务 (兼容 Ubuntu 22.04/24.04 ssh.socket)
    if sshd -t; then
        systemctl daemon-reload >/dev/null 2>&1
        systemctl disable --now ssh.socket >/dev/null 2>&1
        systemctl enable --now ssh.service >/dev/null 2>&1
        systemctl restart ssh >/dev/null 2>&1 || systemctl restart sshd >/dev/null 2>&1
        echo -e "${GREEN}SSH 已成功迁移至 52222 端口！${PLAIN}"
        echo -e "${CYAN}当前监听状态：$(ss -tnlp | grep sshd | awk '{print $4}' | tr '\n' ' ')${PLAIN}"
    else
        echo -e "${RED}错误: SSH 配置文件语法检查未通过，已自动还原配置。${PLAIN}"
        cp /etc/ssh/sshd_config.bak /etc/ssh/sshd_config
    fi
    
    sleep 2
}

# --- 4. 资源扩容 ---
step_4() { 
    echo -e "${YELLOW}正在配置 2G Swap 交换空间...${PLAIN}"
    if [ -f /swapfile ]; then
        swapoff /swapfile >/dev/null 2>&1
        rm -f /swapfile
    fi
    fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
    if ! grep -q "/swapfile" /etc/fstab; then
        echo '/swapfile none swap sw 0 0' >> /etc/fstab
    fi
    echo -e "${GREEN}Swap 补强成功 (2G)${PLAIN}"
    sleep 1 
}

# --- 5. 防火墙 (基础版) ---
step_5() { 
    echo -e "${YELLOW}正在应用防火墙基础模式...${PLAIN}"
    ufw --force reset >/dev/null
    ufw default allow outgoing
    ufw default deny incoming
    ufw allow 52222/tcp
    ufw allow 2053/tcp
    ufw allow 80,443/tcp
    ufw allow 443/udp
    ufw default accept forwarded
    echo "y" | ufw enable >/dev/null
    echo -e "${GREEN}防火墙基础模式开启完成${PLAIN}"
    sleep 1 
}

# --- 6. 防火墙 (CF 全端口模式) ---
step_6() { 
    echo -e "${YELLOW}正在激活 CF 全端口矩阵模式...${PLAIN}"
    ufw --force reset >/dev/null
    ufw default allow outgoing
    ufw default deny incoming
    ufw allow 52222/tcp
    ufw allow 2053/tcp
    for p in 80 8080 8880 2052 2082 2086 2095 443 2053 2083 2087 2096 8443; do 
        ufw allow $p/tcp >/dev/null 2>&1
    done
    ufw allow 10000:65535/tcp >/dev/null 2>&1
    ufw allow 10000:65535/udp >/dev/null 2>&1
    ufw default accept forwarded
    echo "y" | ufw enable >/dev/null
    echo -e "${GREEN}CF 全端口模式已激活${PLAIN}"
    sleep 1 
}

# --- 7. 关闭防火墙 ---
step_7() { 
    ufw disable >/dev/null
    echo -e "${RED}防火墙已关闭${PLAIN}"
    sleep 1 
}

# --- 8. 看板部署 ---
step_8() {
    mkdir -p /etc/update-motd.d/
    cat << 'MOTD' > /etc/update-motd.d/99-vps-info
#!/bin/bash
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
PLAIN='\033[0m'
BOLD='\033[1m'

IP_PUB=$(curl -s --connect-timeout 2 https://api.ip.sb/ip || echo "Timeout")
UPTIME=$(uptime -p | sed 's/up //')
BBR_STATUS=$(sysctl net.ipv4.tcp_congestion_control 2>/dev/null | awk '{print $3}')
UFW_STATUS=$(ufw status 2>/dev/null | head -n 1 | awk '{print $2}')
SSH_PORT=$(ss -tnlp 2>/dev/null | grep sshd | awk '{print $4}' | awk -F':' '{print $NF}' | head -n 1)

echo -e "${BLUE}=================================================${PLAIN}"
echo -e "  ${CYAN}${BOLD}VPS 实时运行状态 (RackNerd)${PLAIN}"
echo -e "${BLUE}=================================================${PLAIN}"
echo -e "  ${YELLOW}公网 IP:   ${PLAIN}${IP_PUB}"
echo -e "  ${YELLOW}开机时间:  ${PLAIN}${UPTIME}"
echo -e "  ${YELLOW}SSH 端口:  ${PLAIN}${GREEN}${SSH_PORT:-22}${PLAIN}"
echo -e "  ${YELLOW}BBR 加速:  ${PLAIN}$( [[ "$BBR_STATUS" == "bbr" ]] && echo -e "${GREEN}ON${PLAIN}" || echo -e "${RED}OFF${PLAIN}" )  |  ${YELLOW}防火墙: ${PLAIN}$( [[ "$UFW_STATUS" == "active" ]] && echo -e "${GREEN}● ACTIVE${PLAIN}" || echo -e "${RED}○ INACTIVE${PLAIN}" )"

# 证书检测逻辑
CERT_FILES=$(find /root/cert /etc/letsencrypt -name "*.crt" -o -name "*.pem" 2>/dev/null | grep -v "key")
if [ -n "$CERT_FILES" ]; then
    echo -e "${BLUE}-------------------------------------------------${PLAIN}"
    echo -e "  ${CYAN}${BOLD}📜 本地域名证书状态 (SSL)${PLAIN}"
    echo -e "${BLUE}  +-------------------------+-------------------+${PLAIN}"
    for cert in $CERT_FILES; do
        DOMAIN=$(openssl x509 -noout -subject -in "$cert" 2>/dev/null | sed -n '/^subject/s/^.*CN = //p' | cut -d',' -f1)
        EXPIRE_DATE=$(openssl x509 -noout -enddate -in "$cert" 2>/dev/null | cut -d= -f2)
        if [ -n "$EXPIRE_DATE" ]; then
            EXPIRE_SEC=$(date -d "$EXPIRE_DATE" +%s 2>/dev/null)
            NOW_SEC=$(date +%s)
            if [ -n "$EXPIRE_SEC" ]; then
                DIFF_DAYS=$(( ($EXPIRE_SEC - $NOW_SEC) / 86400 ))
                COLOR=$GREEN; [ $DIFF_DAYS -lt 7 ] && COLOR=$RED
                printf "  | %-23s | ${COLOR}%-17s${PLAIN} |\n" "${DOMAIN:0:23}" "${DIFF_DAYS} Days"
            fi
        fi
    done
    echo -e "${BLUE}  +-------------------------+-------------------+${PLAIN}"
fi

# 防火墙表格逻辑
if [[ "$UFW_STATUS" == "active" ]]; then
    echo -e "${BLUE}-------------------------------------------------${PLAIN}"
    echo -e "  ${CYAN}${BOLD}🔥 防火墙放行矩阵 (UFW)${PLAIN}"
    echo -e "${BLUE}  +-------------------+----------+-------------+${PLAIN}"
    ufw status verbose 2>/dev/null | grep -E "ALLOW" | awk '{
        port=$1; proto=$2; comment="";
        for(i=4; i<=NF; i++) { if($i=="#") { for(j=i+1; j<=NF; j++) comment=comment $j " "; break; } }
        if(comment=="") comment="Custom ";
        sub(/ $/,"",comment);
        if(port=="10000:65535") port="10000-65535";
        printf "  | \033[0;32m%-17s\033[0m | %-8s | %-11s |\n", port, proto, comment;
    }' | uniq
    echo -e "${BLUE}  +-------------------+----------+-------------+${PLAIN}"
fi
echo -e "${BLUE}=================================================${PLAIN}"
MOTD
    chmod +x /etc/update-motd.d/99-vps-info
    echo -e "${GREEN}增强看板部署成功！${PLAIN}"; sleep 1;
}

# --- 9. 系统维护清理 ---
step_9() { 
    echo -e "${YELLOW}正在清理系统垃圾与旧安装包...${PLAIN}"
    apt-get update -y >/dev/null 2>&1
    apt-get autoremove --purge -y >/dev/null 2>&1
    apt-get clean >/dev/null 2>&1
    echo -e "${GREEN}清理完成${PLAIN}"
    read -p "按回车键继续..." 
}

# --- S. 实时状态预览 ---
show_status() { 
    if [ -f /etc/update-motd.d/99-vps-info ]; then
        clear
        /etc/update-motd.d/99-vps-info
    else 
        echo -e "${RED}看板尚未部署，请先执行选项 8${PLAIN}"
    fi
    read -p "按回车键继续..." 
}

# --- R. 紧急恢复初始化 ---
do_restore() { 
    echo -e "${YELLOW}正在恢复初始配置...${PLAIN}"
    sed -i 's/^Port 52222/Port 22/' /etc/ssh/sshd_config
    systemctl restart ssh >/dev/null 2>&1 || systemctl restart sshd >/dev/null 2>&1
    ufw --force reset >/dev/null
    ufw disable >/dev/null
    rm -f /etc/update-motd.d/99-vps-info
    echo -e "${GREEN}已恢复原始状态 (SSH 恢复 22 端口，防火墙已关闭)${PLAIN}"
    read -p "按回车键继续..." 
}

# --- 主循环 ---
while true; do
    show_menu
    read -p "请选择操作 [1-9] 或 [S/R/Q]: " choice
    case $choice in
        1) step_1 ;;
        2) step_2 ;;
        3) step_3 ;;
        4) step_4 ;;
        5) step_5 ;;
        6) step_6 ;;
        7) step_7 ;;
        8) step_8 ;;
        9) step_9 ;;
        s|S) show_status ;;
        r|R) do_restore ;;
        q|Q) echo -e "${GREEN}退出脚本，再见！${PLAIN}"; exit 0 ;;
        *) echo -e "${RED}无效输入，请重新选择${PLAIN}"; sleep 1 ;;
    esac
done
