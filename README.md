# vlmcsd kms for windows

免费的 VL Windows 批量激活服务

- [kms.eallion.com](https://kms.eallion.com)

## 激活命令

```bash
slmgr /upk

slmgr /ipk NRG8B-VKK3Q-CXVCJ-9G2XF-6Q84J

slmgr /skms kms.eallion.com

slmgr /ato
```

## 部署

单个容器同时提供 KMS 服务与说明页面，基于 `mikolatero/vlmcsd` 镜像，非 root 运行：

- `1688/tcp`：KMS 服务
- `16880`：静态说明页，容器内监听 `8080`，仅 HTTP

HTTPS 由宿主机 nginx 或 Cloudflare 终结，反代到宿主机 `16880` 端口。若只在本机反代，可把端口映射改成 `127.0.0.1:16880:8080` 避免直接对外暴露。

```bash
docker compose pull
docker compose up -d
```

### 镜像

CI 构建并推送两个 registry：

- Docker Hub：`eallion/kms:latest`
- GHCR：`ghcr.io/eallion/kms:latest`

`compose.yml` 默认使用 Docker Hub 镜像；换 GHCR 只需改成 `image: ghcr.io/eallion/kms:latest`（包为 private 时先 `docker login ghcr.io`）。需要仓库 secrets `DOCKERHUB_USERNAME`、`DOCKERHUB_TOKEN`。

从源码构建而不是拉取时：

```bash
docker build -t eallion/kms:latest .
docker compose up -d
```

### 监控端点

`/healthz` 是固定内容的静态文件，返回 `200` 和 `ok`，不随页面文案变化，支持 `HEAD`：

```bash
curl -I http://127.0.0.1:16880/healthz
```

容器自身的 healthcheck 也走这个端点（`wget --spider`，即 HEAD）。

![](assets/kms.eallion.com.png)
