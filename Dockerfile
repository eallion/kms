FROM mikolatero/vlmcsd:latest

# Alpine 基础镜像的 busybox 未编译 httpd（CONFIG_HTTPD is not set），
# httpd 由 busybox-extras 提供。
RUN apk add --no-cache busybox-extras \
 && addgroup -S www \
 && adduser -S -D -H -G www www

# 可配置项默认值：KMS 主机与端口。页面文案与 vlmcsd 监听端口都使用这两个变量。
ENV KMS_HOST=router.lan \
    KMS_PORT=1688

WORKDIR /www
COPY index.html office.html healthz ./
COPY assets ./assets

# entrypoint 用 sed -i 在 /www 下创建临时文件并写回页面，必须让 www 用户可写。
RUN chown -R www:www /www

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 755 /usr/local/bin/docker-entrypoint.sh

EXPOSE 1688 8080

# 容器内以非 root 运行，静态站监听 8080，由宿主机映射到 16880。
USER www

# 保持上游 mikolatero/vlmcsd 的启动参数：前台、每请求断开、3 秒超时、日志到 stdout、详细日志。
# 监听端口由 entrypoint 根据 KMS_PORT 通过 -P 注入。
CMD ["-D", "-d", "-t", "3", "-e", "-v"]
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
