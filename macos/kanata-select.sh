#!/bin/bash

# ==========================================
# Kanata Configuration Selector for macOS
# ==========================================

# 获取脚本所在目录的绝对路径
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Kanata 可执行文件
KANATA_BIN="$SCRIPT_DIR/kanata"

# 检查 Kanata 是否存在且具有执行权限
if [[ ! -x "$KANATA_BIN" ]]; then
    echo "错误：找不到可执行文件 $KANATA_BIN"
    echo "请执行：chmod +x \"$KANATA_BIN\""
    exit 1
fi

# 检查是否在交互式终端中运行
if [[ ! -t 0 ]]; then
    echo "错误：请在终端中运行此脚本。"
    exit 1
fi

# 扫描脚本所在目录下所有 .kbd 文件
shopt -s nullglob
files=("$SCRIPT_DIR"/*.kbd)

count=${#files[@]}

if (( count == 0 )); then
    echo "当前目录没有找到 .kbd 配置文件。"
    exit 1
fi

# 默认选择第一项
selected=0

# 恢复终端状态
cleanup() {
    printf '\033[?25h\033[0m'
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# 隐藏光标
printf '\033[?25l'

# 仅在进入时清屏一次，后续重绘不再清屏，避免闪烁
printf '\033[2J'

# ==========================================
# 主循环
# ==========================================

while true; do

    # 光标回到左上角，覆盖重绘（每行末尾 \033[K 清除该行残留）
    printf '\033[H'

    printf 'Kanata Configuration Selector\033[K\n'
    printf -- '--------------------------------\033[K\n'
    printf '↑ / ↓  Move\033[K\n'
    printf 'Enter  Confirm\033[K\n'
    printf 'q      Quit\033[K\n'
    printf '\033[K\n'

    # 绘制配置文件列表
    for i in "${!files[@]}"; do

        filename="$(basename "${files[$i]}")"

        if (( i == selected )); then
            # 选中项：反色高亮
            printf '\033[7m[*] %s\033[0m\033[K\n' "$filename"
        else
            printf '[ ] %s\033[K\n' "$filename"
        fi

    done

    # 清除光标以下的残留内容
    printf '\033[J'

    # ======================================
    # 读取键盘输入
    # ======================================

    key=""

    if ! IFS= read -rsn1 key; then
        exit 0
    fi

    case "$key" in

        # ----------------------------------
        # 上下方向键（兼容 bash 3.2，无需超时）
        # ----------------------------------
        $'\x1b')

            key2=""

            # 一次读取 ESC 后面的两个字符，例如 "[A" 或 "OA"
            IFS= read -rsn2 key2 || true

            case "$key2" in

                "[A"|"OA")
                    # 上移，支持循环
                    selected=$(( (selected - 1 + count) % count ))
                    ;;

                "[B"|"OB")
                    # 下移，支持循环
                    selected=$(( (selected + 1) % count ))
                    ;;

            esac

            ;;

        # ----------------------------------
        # Enter 确认
        # ----------------------------------
        ""|$'\n'|$'\r')

            selected_file="${files[$selected]}"

            # 恢复终端
            cleanup
            trap - EXIT INT TERM

            printf "\n正在启动 Kanata：%s\n\n" \
                "$(basename "$selected_file")"

            # 启动 Kanata
            exec "$KANATA_BIN" --cfg "$selected_file"

            ;;

        # ----------------------------------
        # q 退出
        # ----------------------------------
        q|Q)

            printf '\033[2J\033[H'
            echo "已取消。"
            exit 0

            ;;

    esac

done