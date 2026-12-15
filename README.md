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

## 环境变量

页面文案、vlmcsd 监听端口与 footer 模拟任务栏中的社交图标都由环境变量控制：

| 变量 | 默认 | 说明 |
| --- | --- | --- |
| `KMS_HOST` | `router.lan` | 写入两个页面的标题、说明与激活命令 |
| `KMS_PORT` | `1688` | vlmcsd 监听端口，同时显示在页面文案与连通性检测命令中 |
| `SOCIAL_GITHUB` | `eallion` | GitHub 用户名，链接为 `https://github.com/{用户名}`；输入 `xxx` 或 `@xxx` 都按 `xxx`；设为 `false` 隐藏 |
| `SOCIAL_X` | 不显示 | X 用户名，链接为 `https://x.com/@用户名`；输入 `xxx` 或 `@xxx` 都保留 `@`，显示「X」 |
| `SOCIAL_MASTODON` | 不显示 | Mastodon 联邦用户名（如 `@xxx@xxx.social`），提取实例域名拼接为 `https://实例域名/@用户名`，显示名保持输入原样 |
| `SOCIAL_LINKS` | 不显示 | 自定义社交，一个变量承载任意条，格式见下方说明 |

- 端口保持默认 `1688` 时，`slmgr /skms` 命令不写端口；改成其他端口后自动变为 `slmgr /skms 主机:端口`。
- 容器以非 root 运行，`KMS_PORT` 小于 1024 会绑定失败。
- Office 的 `ospp.vbs /sethst` 只能指定主机，客户端默认连接 1688；使用非默认端口时需在客户端另行用 `/setprt` 指定，页面命令不体现。
- 页面底部为模拟的 Windows 11 任务栏 dock：居中排列系统图标（开始、搜索、任务视图、小组件）、固定应用（文件资源管理器、Microsoft Edge、Microsoft Store、Atlas OS）与社交图标；固定应用为外链（分别指向项目主页、Edge 官方下载页、Microsoft Store 网页、Atlas OS 项目页），新标签页打开。免责声明文本位于 dock 上方。
- 社交链接默认只显示 GitHub；`SOCIAL_GITHUB` 填用户名（`xxx` 或 `@xxx` 都按 `xxx` 拼链接），设为 `false` 隐藏；`SOCIAL_X` 填用户名（`xxx` 或 `@xxx` 链接都保留 `@`）。社交账号以图标形式出现在 footer 模拟的 Windows 11 任务栏中（微软官方图标，GitHub/X/Mastodon 为对应品牌图标，自定义链接为通用链接图标），悬浮显示账号名。
- `SOCIAL_LINKS` 一个变量承载任意条：每条格式 `显示名|链接|图标`，条目用分号 `;` 分隔，显示名和图标都可省略（显示名省略时从链接域名提取，图标省略时用通用链接图标）。图标可为内置名称（`github`/`x`/`mastodon`/`link`）或一段 SVG `<path d>` 代码。例如 `博客|https://example.com;@masto@xxx.social|https://xxx.social/@masto|mastodon` 表示两条。名称、链接和图标里不要使用 `|` 和 `;` 这两个字符。

用 compose 自建时，变量写在项目目录的 `.env` 里（docker compose 自动加载）：

```bash
# .env
KMS_HOST=kms.example.com
KMS_PORT=1688
SOCIAL_GITHUB=false
SOCIAL_X=eallion
SOCIAL_MASTODON=@eallion@e5n.cc
SOCIAL_LINKS="博客|https://example.com;mastodon.social/@u"
```

`KMS_PORT` 同时控制容器内 vlmcsd 的监听端口与宿主端口映射；`KMS_HOST` 只影响页面文案。直接用 `docker run` 时：

```bash
docker run -d --name kms \
  -e KMS_HOST=kms.example.com \
  -e KMS_PORT=1688 \
  -p 1688:1688 -p 16880:8080 \
  eallion/kms:latest
```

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
