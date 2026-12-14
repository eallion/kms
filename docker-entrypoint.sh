#!/bin/sh
set -eu

# 静态站作为后台进程，vlmcsd 通过 exec 接管 PID 1 接收停止信号。
/bin/busybox-extras httpd -f -p 8080 -h /www &

exec /vlmcsd "$@"
