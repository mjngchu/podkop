#!/bin/sh
# shellcheck shell=dash

REPO="https://api.github.com/repos/mjngchu/podkop/releases/latest"
DOWNLOAD_DIR="/tmp/podkop"
COUNT=3

# Cached flag to switch between ipk or apk package managers
PKG_IS_APK=0
command -v apk >/dev/null 2>&1 && PKG_IS_APK=1

rm -rf "$DOWNLOAD_DIR"
mkdir -p "$DOWNLOAD_DIR"

msg() {
    printf "\033[32;1m%s\033[0m\n" "$1"
}

pkg_is_installed () {
    local pkg_name="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        # grep -q should work without change based on example from documentation
        # apk list --installed --providers dnsmasq
        # <dnsmasq> dnsmasq-full-2.90-r3 x86_64 {feeds/base/package/network/services/dnsmasq} (GPL-2.0) [installed]
        apk list --installed | grep -q "$pkg_name"
    else
        opkg list-installed | grep -q "$pkg_name"
    fi
}

pkg_remove() {
    local pkg_name="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        # TODO: check --force-depends flag
        # Nothing here: https://openwrt.org/docs/guide-user/additional-software/opkg-to-apk-cheatsheet
        apk del "$pkg_name"
    else
        opkg remove --force-depends "$pkg_name"
    fi
}

pkg_list_update() {
    if [ "$PKG_IS_APK" -eq 1 ]; then
        apk update
    else
        opkg update
    fi
}

pkg_install() {
    local pkg_file="$1"

    if [ "$PKG_IS_APK" -eq 1 ]; then
        # Can't install without flag based on info from documentation
        # If you're installing a non-standard (self-built) package, use the --allow-untrusted option:
        apk add --allow-untrusted "$pkg_file"
    else
        opkg install "$pkg_file"
    fi
}

update_config() {
    printf "\033[48;5;196m\033[1m╔══════════════════════════════════════════════════════════════════════╗\033[0m\n"
    printf "\033[48;5;196m\033[1m║ ! 检测到旧版 Podkop。                                                ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 如果继续更新，您需要重新配置 Podkop。                                ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 旧配置将备份到 /etc/config/podkop-070。                              ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 详情：https://github.com/mjngchu/podkop                               ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 确定要继续吗？                                                       ║\033[0m\n"
    printf "\033[48;5;196m\033[1m╚══════════════════════════════════════════════════════════════════════╝\033[0m\n"

    echo ""

    printf "\033[48;5;196m\033[1m╔══════════════════════════════════════════════════════════════════════╗\033[0m\n"
    printf "\033[48;5;196m\033[1m║ ! 检测到旧版 Podkop。                                                ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 如果继续更新，您需要重新配置 Podkop。                                ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 旧配置将备份到 /etc/config/podkop-070。                              ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 详情：https://github.com/mjngchu/podkop                               ║\033[0m\n"
    printf "\033[48;5;196m\033[1m║ 确定要继续吗？                                                       ║\033[0m\n"
    printf "\033[48;5;196m\033[1m╚══════════════════════════════════════════════════════════════════════╝\033[0m\n"

    msg "是否继续？请输入 yes 或 no："

    while true; do
            read -r -p '' CONFIG_UPDATE
            case $CONFIG_UPDATE in

            yes|y|Y)
                mv /etc/config/podkop /etc/config/podkop-070
                wget -O /etc/config/podkop https://raw.githubusercontent.com/mjngchu/podkop/refs/heads/main/podkop/files/etc/config/podkop
                msg "Podkop 配置已恢复为默认值。旧配置已保存至 /etc/config/podkop-070"
                break
                ;;
            *)
                msg "退出安装"
                exit 1
                ;;
        esac
    done
}

main() {
    check_system
    sing_box

    /usr/sbin/ntpd -q -p 194.190.168.1 -p 216.239.35.0 -p 216.239.35.4 -p 162.159.200.1 -p 162.159.200.123

    pkg_list_update || { echo "软件包列表更新失败"; exit 1; }

    if [ -f "/etc/init.d/podkop" ]; then
        msg "已安装 Podkop，正在升级……"
    else
        msg "正在安装 Podkop……"
    fi

    if command -v curl >/dev/null 2>&1; then
        check_response=$(curl -s "https://api.github.com/repos/mjngchu/podkop/releases/latest")

        if echo "$check_response" | grep -q 'API rate limit '; then
            msg "已达到 GitHub API 访问频率限制，请五分钟后重试。"
            exit 1
        fi
    fi

    local pkg_ext
    if [ "$PKG_IS_APK" -eq 1 ]; then
        pkg_ext=apk
    else
        pkg_ext=ipk
    fi

    # Download assets through api.github.com, not browser_download_url: the 302 from
    # github.com carries a ~9KB Content-Security-Policy header and uclient-fetch
    # (/usr/bin/wget) stalls until timeout on header lines over its 4KB read buffer
    wget -qO- "$REPO" | tr '{' '\n' \
        | sed -n "s|.*\"url\":\"\([^\"]*/releases/assets/[0-9]*\)\".*\"name\":\"\([^\"]*\.$pkg_ext\)\".*|\1 \2|p" \
        | while read -r url filename; do
        filepath="$DOWNLOAD_DIR/$filename"

        attempt=0
        while [ $attempt -lt $COUNT ]; do
            msg "正在下载 $filename（第 $((attempt+1)) 次尝试）……"
            if wget -q --header="Accept: application/octet-stream" -O "$filepath" "$url"; then
                if [ -s "$filepath" ]; then
                    msg "$filename 下载成功"
                    break
                fi
            fi
            msg "下载 $filename 失败，正在重试……"
            rm -f "$filepath"
            attempt=$((attempt+1))
        done

        if [ $attempt -eq $COUNT ]; then
            msg "尝试 $COUNT 次后仍无法下载 $filename"
        fi
    done

    # Check if any files were downloaded
    if ! ls "$DOWNLOAD_DIR"/*podkop* >/dev/null 2>&1; then
        msg "未能成功下载任何软件包"
        exit 1
    fi

    for pkg in podkop luci-app-podkop; do
        file=""
        for f in "$DOWNLOAD_DIR"/"$pkg"*; do
            if [ -f "$f" ]; then
                file=$(basename "$f")
                break
            fi
        done
        if [ -n "$file" ]; then
            msg "正在安装 $file……"
            pkg_install "$DOWNLOAD_DIR/$file"
            sleep 3
        fi
    done

    zh=""
    for f in "$DOWNLOAD_DIR"/luci-i18n-podkop-zh-cn*; do
        if [ -f "$f" ]; then
            zh=$(basename "$f")
            break
        fi
    done
    if [ -n "$zh" ]; then
        if pkg_is_installed luci-i18n-podkop-zh-cn; then
                msg "正在更新简体中文语言包……"
                pkg_remove luci-i18n-podkop*
                pkg_install "$DOWNLOAD_DIR/$zh"
        else
            msg "是否安装简体中文界面语言包？请输入 y 或 n："
            while true; do
                read -r -p '' LANG_CONFIRM
                case $LANG_CONFIRM in
                y|Y|yes|YES)
                    pkg_remove luci-i18n-podkop*
                    pkg_install "$DOWNLOAD_DIR/$zh"
                    break
                    ;;
                n|N|no|NO)
                    break
                    ;;
                *)
                    echo "请输入 y 或 n"
                    ;;
                esac
            done
        fi
    fi

    find "$DOWNLOAD_DIR" -type f -name '*podkop*' -exec rm {} \;
}

check_system() {
    # Get router model
    MODEL=$(cat /tmp/sysinfo/model)
    msg "路由器型号：$MODEL"

    # Check OpenWrt version
    openwrt_version=$(cat /etc/openwrt_release | grep DISTRIB_RELEASE | cut -d"'" -f2 | cut -d'.' -f1)
    if [ "$openwrt_version" = "23" ]; then
        msg "从 Podkop 0.5.0 开始不再支持 OpenWrt 23.05。"
        msg "OpenWrt 23.05 请使用 Podkop 0.4.11，或手动安装依赖项和 Podkop。"
        msg "详情：https://podkop.net/docs/install/#%d1%83%d1%81%d1%82%d0%b0%d0%bd%d0%b2%d0%ba%d0%b0-%d0%bd%d0%b0-2305"
        exit 1
    fi

    # Check available space
    AVAILABLE_SPACE=$(df /overlay | awk 'NR==2 {print $4}')
    REQUIRED_SPACE=15360 # 15MB in KB

    if [ "$AVAILABLE_SPACE" -lt "$REQUIRED_SPACE" ]; then
        msg "错误：闪存空间不足"
        msg "可用空间：$((AVAILABLE_SPACE/1024)) MB"
        msg "所需空间：$((REQUIRED_SPACE/1024)) MB"
        exit 1
    fi

    if ! nslookup google.com >/dev/null 2>&1; then
        msg "DNS 无法正常工作。"
        exit 1
    fi

    # Check version
    if command -v podkop > /dev/null 2>&1; then
        local version
        version=$(/usr/bin/podkop show_version 2> /dev/null)
        if [ -n "$version" ]; then
            version=$(echo "$version" | sed 's/^v//')
            local major
            local minor
            local patch
            major=$(echo "$version" | cut -d. -f1)
            minor=$(echo "$version" | cut -d. -f2)
            patch=$(echo "$version" | cut -d. -f3)

            # Compare version: must be >= 0.7.0
            if [ "$major" -gt 0 ] ||
                [ "$major" -eq 0 ] && [ "$minor" -gt 7 ] ||
                [ "$major" -eq 0 ] && [ "$minor" -eq 7 ] && [ "$patch" -ge 0 ]; then
                msg "Podkop 版本符合要求（≥ 0.7.0）"
                break
            else
                msg "Podkop 版本低于 0.7.0"
                update_config
            fi
        else
            msg "无法识别 Podkop 版本"
            update_config
        fi
    fi

    if pkg_is_installed https-dns-proxy; then
        msg "检测到冲突软件包 https-dns-proxy。是否卸载？"

        while true; do
                read -r -p '' DNSPROXY
                case $DNSPROXY in

                yes|y|Y)
                    pkg_remove luci-app-https-dns-proxy
                    pkg_remove https-dns-proxy
                    pkg_remove luci-i18n-https-dns-proxy*
                    break
                    ;;
                *)
                    msg "退出安装"
                    exit 1
                    ;;
        esac
    done
    fi
}

sing_box() {
    if ! pkg_is_installed "^sing-box"; then
        return
    fi

    sing_box_version=$(sing-box version | head -n 1 | awk '{print $3}')
    required_version="1.12.4"

    if [ "$(printf '%s\n%s\n' "$sing_box_version" "$required_version" | sort -V | head -n 1)" != "$required_version" ]; then
        msg "sing-box 版本 $sing_box_version 低于要求的版本 $required_version。"
        msg "正在卸载旧版本……"
        service podkop stop
        pkg_remove sing-box
    fi
}

main
