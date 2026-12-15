#!/bin/sh
set -eu

# 可配置项默认值：KMS 主机与端口。页面文案与 vlmcsd 监听端口都使用这两个变量。
: "${KMS_HOST:=router.lan}"
: "${KMS_PORT:=1688}"

# 端口必须是 1-65535 的数字（vlmcsd 要求数值端口）
case "$KMS_PORT" in
  *[!0-9]*)
    echo "error: KMS_PORT must be a number, got '$KMS_PORT'" >&2
    exit 1
    ;;
esac
if [ "$KMS_PORT" -lt 1 ] || [ "$KMS_PORT" -gt 65535 ]; then
  echo "error: KMS_PORT must be between 1 and 65535, got '$KMS_PORT'" >&2
  exit 1
fi

# 激活命令里的目标：默认 1688 端口时不写端口，非默认端口时写成 host:port
# （slmgr /skms 支持可选端口，见 Microsoft 文档）
if [ "$KMS_PORT" = "1688" ]; then
  KMS_TARGET="$KMS_HOST"
else
  KMS_TARGET="$KMS_HOST:$KMS_PORT"
fi

# 从链接域名提取社交名称：取主域名第一个点之前的部分，如 x.com -> x
extract_social_name() {
  host="${1#*://}"
  host="${host%%/*}"
  case "$host" in
    *:*) host="${host%%:*}" ;;
  esac
  case "$host" in
    *.*) printf '%s' "${host%%.*}" ;;
    *) printf '%s' "$host" ;;
  esac
}

# 追加一条社交链接。$1=链接（必填），$2=显示名（可空，自动从域名提取），$3=rel 附加属性（可空）
append_social_link() {
  [ -n "$1" ] || return 0
  url=$(printf '%s' "$1" | sed 's/^[ \t]*//; s/[ \t]*$//')
  [ -n "$url" ] || return 0
  name="$2"
  if [ -n "$name" ]; then
    name=$(printf '%s' "$name" | sed 's/^[ \t]*//; s/[ \t]*$//')
  else
    name=$(extract_social_name "$url")
  fi
  [ -n "$name" ] || return 0
  if [ -n "${3:-}" ]; then
    links="${links}<a href=\"${url}\" target=\"_blank\" rel=\"${3} noopener\">${name}</a>"
  else
    links="${links}<a href=\"${url}\" target=\"_blank\" rel=\"noopener\">${name}</a>"
  fi
}

# 生成 footer 社交媒体链接。未配置任何社交变量时，仅默认显示 GitHub。
render_social_links() {
  links=""

  # X：SOCIAL_X 填用户名，链接为 https://x.com/@用户名。
  # 输入纯用户名或 @用户名，链接都保留 @。
  x_name="${SOCIAL_X:-}"
  if [ -n "$x_name" ]; then
    x_name=$(printf '%s' "$x_name" | sed 's/^[ \t]*//; s/[ \t]*$//')
    case "$x_name" in
      @*) ;;
      *) x_name="@${x_name}" ;;
    esac
    append_social_link "https://x.com/${x_name}" "X"
  fi

  # Mastodon：SOCIAL_MASTODON_NAME 填联邦用户名（如 @xxx@xxx.social），
  # 提取实例域名，拼接为 https://实例域名/@用户名，显示名为用户名。
  masto="${SOCIAL_MASTODON_NAME:-}"
  if [ -n "$masto" ]; then
    masto=$(printf '%s' "$masto" | sed 's/^[ \t]*//; s/[ \t]*$//')
    masto="${masto#@}"
    case "$masto" in
      *@*)
        masto_user="${masto%%@*}"
        masto_instance="${masto#*@}"
        if [ -n "$masto_user" ] && [ -n "$masto_instance" ]; then
          append_social_link "https://${masto_instance}/@${masto_user}" "$masto_user" me
        fi
        ;;
    esac
  fi

  # GitHub：默认显示 github.com/eallion。SOCIAL_GITHUB 的值即用户名（如 eallion），
  # 设为 false 隐藏。输入 xxx 或 @xxx 都按 xxx 处理（去掉前导 @）。
  gh_name="${SOCIAL_GITHUB:-eallion}"
  case "$gh_name" in
    [Ff][Aa][Ll][Ss][Ee]) gh_name="" ;;
  esac
  if [ -n "$gh_name" ]; then
    gh_name=$(printf '%s' "$gh_name" | sed 's/^[ \t]*//; s/[ \t]*$//')
    gh_name="${gh_name#@}"
    if [ -n "$gh_name" ]; then
      append_social_link "https://github.com/${gh_name}" "GitHub"
    fi
  fi

  # 自定义社交，数量不限：SOCIAL_LINKS="显示名|链接;显示名|链接"（显示名可省略）
  if [ -n "${SOCIAL_LINKS:-}" ]; then
    _ifs="$IFS"
    IFS=';'
    for entry in $SOCIAL_LINKS; do
      case "$entry" in
        *\|*)
          name="${entry%%|*}"
          url="${entry#*|}"
          ;;
        *)
          name=""
          url="$entry"
          ;;
      esac
      append_social_link "$url" "$name"
    done
    IFS="$_ifs"
  fi
  if [ -n "$links" ]; then
    printf '<span class="page-foot-links">%s</span>' "$links"
  fi
}

# 用占位符渲染页面。重启时占位符已不存在，替换为空操作，幂等。
for page in index.html office.html; do
  sed -i \
    -e "s|__KMS_HOST__|${KMS_HOST}|g" \
    -e "s|__KMS_PORT__|${KMS_PORT}|g" \
    -e "s|__KMS_TARGET__|${KMS_TARGET}|g" \
    "/www/$page"
done

# 注入 footer 社交链接；无配置时删除占位符行，页面不显示社交栏。
social_block=$(render_social_links)
if [ -n "$social_block" ]; then
  esc=$(printf '%s' "$social_block" | busybox sed 's/[&|\\]/\\&/g')
  for page in index.html office.html; do
    sed -i "s|__SOCIAL_LINKS__|${esc}|g" "/www/$page"
  done
else
  for page in index.html office.html; do
    sed -i '/__SOCIAL_LINKS__/d' "/www/$page"
  done
fi

# 静态站作为后台进程，vlmcsd 通过 exec 接管 PID 1 接收停止信号。
/bin/busybox-extras httpd -f -p 8080 -h /www &

# -P 设置 vlmcsd 的监听端口（默认 1688，见 vlmcsd.8 手册）。
exec /vlmcsd -P "$KMS_PORT" "$@"
