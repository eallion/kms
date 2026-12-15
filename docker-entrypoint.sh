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

# 社交品牌图标 path（Simple Icons / Fluent System Icons 官方数据）
ICON_GITHUB="M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12"
ICON_X="M14.234 10.162 22.977 0h-2.072l-7.591 8.824L7.251 0H.258l9.168 13.343L.258 24H2.33l8.016-9.318L16.749 24h6.993zm-2.837 3.299-.929-1.329L3.076 1.56h3.182l5.965 8.532.929 1.329 7.754 11.09h-3.182z"
ICON_MASTODON="M23.268 5.313c-.35-2.578-2.617-4.61-5.304-5.004C17.51.242 15.792 0 11.813 0h-.03c-3.98 0-4.835.242-5.288.309C3.882.692 1.496 2.518.917 5.127.64 6.412.61 7.837.661 9.143c.074 1.874.088 3.745.26 5.611.118 1.24.325 2.47.62 3.68.55 2.237 2.777 4.098 4.96 4.857 2.336.792 4.849.923 7.256.38.265-.061.527-.132.786-.213.585-.184 1.27-.39 1.774-.753a.057.057 0 0 0 .023-.043v-1.809a.052.052 0 0 0-.02-.041.053.053 0 0 0-.046-.01 20.282 20.282 0 0 1-4.709.545c-2.73 0-3.463-1.284-3.674-1.818a5.593 5.593 0 0 1-.319-1.433.053.053 0 0 1 .066-.054c1.517.363 3.072.546 4.632.546.376 0 .75 0 1.125-.01 1.57-.044 3.224-.124 4.768-.422.038-.008.077-.015.11-.024 2.435-.464 4.753-1.92 4.989-5.604.008-.145.03-1.52.03-1.67.002-.512.167-3.63-.024-5.545zm-3.748 9.195h-2.561V8.29c0-1.309-.55-1.976-1.67-1.976-1.23 0-1.846.79-1.846 2.35v3.403h-2.546V8.663c0-1.56-.617-2.35-1.848-2.35-1.112 0-1.668.668-1.67 1.977v6.218H4.822V8.102c0-1.31.337-2.35 1.011-3.12.696-.77 1.608-1.164 2.74-1.164 1.311 0 2.302.5 2.962 1.498l.638 1.06.638-1.06c.66-.999 1.65-1.498 2.96-1.498 1.13 0 2.043.395 2.74 1.164.675.77 1.012 1.81 1.012 3.12z"
ICON_LINK="M9.25 7a.75.75 0 0 1 .11 1.5H7a3.5 3.5 0 0 0-.2 7h2.45a.75.75 0 0 1 .11 1.5H7a5 5 0 0 1-.25-10h2.5M17 7a5 5 0 0 1 .25 10h-2.5a.75.75 0 0 1-.11-1.5H17a3.5 3.5 0 0 0 .2-7h-2.45a.75.75 0 0 1-.11-1.5H17M7 11.25h10a.75.75 0 0 1 .1 1.5H7a.75.75 0 0 1-.1-1.5z"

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

# 解析自定义社交图标：内置名称（github/x/mastodon/link）映射到品牌图标，
# 其余值按 SVG <path d> 原样使用。
resolve_icon() {
  case "$1" in
    [Gg][Ii][Tt][Hh][Uu][Bb]) printf '%s' "$ICON_GITHUB" ;;
    [Xx]) printf '%s' "$ICON_X" ;;
    [Mm][Aa][Ss][Tt][Oo][Dd][Oo][Nn]) printf '%s' "$ICON_MASTODON" ;;
    [Ll][Ii][Nn][Kk]) printf '%s' "$ICON_LINK" ;;
    *) printf '%s' "$1" ;;
  esac
}

# 追加一条社交链接（任务栏图标项）。$1=链接（必填），$2=显示名（可空，自动从域名提取），
# $3=图标（可空，内置名称或 SVG path，默认链接图标），$4=rel 附加属性（可空）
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
    icon=$(resolve_icon "$3")
  else
    icon="$ICON_LINK"
  fi
  rel="noopener"
  [ -z "${4:-}" ] || rel="${4} ${rel}"
  links="${links}<a class=\"tb-item tb-link\" href=\"${url}\" target=\"_blank\" rel=\"${rel}\" title=\"${name}\"><svg viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"${icon}\"/></svg></a>"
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
    append_social_link "https://x.com/${x_name}" "X" "$ICON_X"
  fi

  # Mastodon：SOCIAL_MASTODON 填联邦用户名（如 @xxx@xxx.social），
  # 提取实例域名拼接为链接 https://实例域名/@用户名，显示名保持输入原样。
  masto="${SOCIAL_MASTODON:-}"
  if [ -n "$masto" ]; then
    masto=$(printf '%s' "$masto" | sed 's/^[ \t]*//; s/[ \t]*$//')
    masto_user="${masto#@}"
    case "$masto_user" in
      *@*)
        user="${masto_user%%@*}"
        instance="${masto_user#*@}"
        if [ -n "$user" ] && [ -n "$instance" ]; then
          append_social_link "https://${instance}/@${user}" "$masto" "$ICON_MASTODON" me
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
      append_social_link "https://github.com/${gh_name}" "GitHub" "$ICON_GITHUB"
    fi
  fi

  # 自定义社交，数量不限：SOCIAL_LINKS="显示名|链接|图标;..."（显示名可省略，图标可省略）
  # 图标可为内置名称（github/x/mastodon/link）或一段 SVG <path d>，省略时用通用链接图标。
  if [ -n "${SOCIAL_LINKS:-}" ]; then
    _ifs="$IFS"
    IFS=';'
    for entry in $SOCIAL_LINKS; do
      case "$entry" in
        *\|*\|*)
          name="${entry%%|*}"
          rest="${entry#*|}"
          url="${rest%%|*}"
          icon="${rest#*|}"
          ;;
        *\|*)
          name="${entry%%|*}"
          url="${entry#*|}"
          icon=""
          ;;
        *)
          name=""
          url="$entry"
          icon=""
          ;;
      esac
      append_social_link "$url" "$name" "$icon"
    done
    IFS="$_ifs"
  fi
  if [ -n "$links" ]; then
    printf '<span class="tb-sep" aria-hidden="true"></span>%s' "$links"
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
