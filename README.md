# vlmcsd kms

免费的 VL Windows 批量激活服务，单个容器同时提供 KMS 服务与说明页面。

## 激活命令

```bash
slmgr /upk

slmgr /ipk NRG8B-VKK3Q-CXVCJ-9G2XF-6Q84J

slmgr /skms router.lan

slmgr /ato
```

`router.lan` 是 `KMS_HOST` 的默认值；端口保持默认 1688 时 `/skms` 不用写端口。

## 部署

单个容器同时提供 KMS 服务与说明页面，基于 `mikolatero/vlmcsd` 镜像，非 root 运行：

- `1688/tcp`：KMS 服务（端口可用环境变量修改）
- `16880`：静态说明页，容器内监听 `8080`，仅 HTTP

HTTPS 由宿主机 nginx 或 Cloudflare 终结，反代到宿主机 `16880` 端口。若只在本机反代，可把端口映射改成 `127.0.0.1:16880:8080` 避免直接对外暴露。

```bash
docker compose pull
docker compose up -d
```

## 环境变量（自建）

页面文案与 vlmcsd 监听端口都由环境变量控制，不设置时使用下列默认值：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `KMS_HOST` | `router.lan` | 写入两个页面的标题、说明与激活命令 |
| `KMS_PORT` | `1688` | vlmcsd 监听端口，同时显示在页面文案与连通性检测命令中 |

- 端口保持默认 `1688` 时，`slmgr /skms` 命令不写端口；改成其他端口后自动变为 `slmgr /skms 主机:端口`。
- 容器以非 root 运行，`KMS_PORT` 小于 1024 会绑定失败。
- Office 的 `ospp.vbs /sethst` 只能指定主机，客户端默认连接 1688；使用非默认端口时需在客户端另行用 `/setprt` 指定，页面命令不体现。

用 compose 自建时，变量写在项目目录的 `.env` 里（docker compose 自动加载）：

```bash
# .env
KMS_HOST=kms.example.com
KMS_PORT=1688
```

`KMS_PORT` 同时控制容器内 vlmcsd 的监听端口与宿主端口映射；`KMS_HOST` 只影响页面文案。直接用 `docker run` 时：

```bash
docker run -d --name kms \
  -e KMS_HOST=kms.example.com \
  -e KMS_PORT=1688 \
  -p 1688:1688 -p 16880:8080 \
  eallion/kms:latest
```

## 社交媒体（footer）

默认不显示任何社交媒体（social 为 false）。设置下列任一变量即显示（变为 true），每项可填两个参数：显示名；链接。链接必填；显示名省略时从链接域名提取名称（如 `x.com` → `x`）：

| 变量 | 说明 |
| --- | --- |
| `SOCIAL_X_LINK` / `SOCIAL_X_NAME` | X（Twitter） |
| `SOCIAL_MASTODON_LINK` / `SOCIAL_MASTODON_NAME` | Mastodon，链接自动带 `rel="me"` |
| `SOCIAL_GITHUB_LINK` / `SOCIAL_GITHUB_NAME` | GitHub |
| `SOCIAL_LINKS` | 自定义，数量不限。格式 `显示名|链接`，多个用分号分隔，显示名可省略 |

```bash
# .env
SOCIAL_X_LINK=https://x.com/yourname
SOCIAL_X_NAME=X
SOCIAL_MASTODON_LINK=https://mastodon.social/@yourname
SOCIAL_GITHUB_LINK=https://github.com/yourname
SOCIAL_LINKS="博客|https://example.com|https://example.org"
```

注意：自定义项用 `;` 分隔条目、`|` 分隔显示名与链接，名称和链接里不要使用这两个字符。

## 镜像

CI 构建并推送两个 registry：

- Docker Hub：`eallion/kms:latest`
- GHCR：`ghcr.io/eallion/kms:latest`

`compose.yml` 默认使用 Docker Hub 镜像；换 GHCR 只需改成 `image: ghcr.io/eallion/kms:latest`（包为 private 时先 `docker login ghcr.io`）。需要仓库 secrets `DOCKERHUB_USERNAME`、`DOCKERHUB_TOKEN`。

从源码构建而不是拉取时：

```bash
docker build -t eallion/kms:latest .
docker compose up -d
```

## 监控端点

`/healthz` 是固定内容的静态文件，返回 `200` 和 `ok`，不随页面文案变化，支持 `HEAD`：

```bash
curl -I http://127.0.0.1:16880/healthz
```

容器自身的 healthcheck 也走这个端点（`wget --spider`，即 HEAD）。

![](assets/screenshot.png)
