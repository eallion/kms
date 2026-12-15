#!/bin/sh
set -eu

# 可配置项默认值：KMS 主机与端口。页面文案与 vlmcsd 监听端口都使用这两个变量。
: "${KMS_HOST:=kms.eallion.com}"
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

# 用占位符渲染页面。重启时占位符已不存在，替换为空操作，幂等。
for page in index.html office.html; do
  sed -i \
    -e "s|__KMS_HOST__|${KMS_HOST}|g" \
    -e "s|__KMS_PORT__|${KMS_PORT}|g" \
    -e "s|__KMS_TARGET__|${KMS_TARGET}|g" \
    "/www/$page"
done

# 静态站作为后台进程，vlmcsd 通过 exec 接管 PID 1 接收停止信号。
/bin/busybox-extras httpd -f -p 8080 -h /www &

# -P 设置 vlmcsd 的监听端口（默认 1688，见 vlmcsd.8 手册）。
exec /vlmcsd -P "$KMS_PORT" "$@"
