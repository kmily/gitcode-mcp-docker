# 构建阶段
FROM --platform=$BUILDPLATFORM golang:1.24-alpine AS builder

# 安装构建依赖
RUN apk add --no-cache git make

# 设置工作目录
WORKDIR /app

# 复制依赖文件
COPY go.mod ./
# 生成 go.sum（go mod tidy 会自动生成缺失的 go.sum）
RUN go mod tidy

# 复制源代码
COPY . .

# 设置构建平台变量
ARG TARGETOS
ARG TARGETARCH
ARG VERSION=1.0.0

# 构建应用程序
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build \
    -ldflags="-s -w -X main.version=${VERSION}" \
    -o /gitcode-mcp main.go

# 运行阶段
FROM alpine:3.19

# 安装 CA 证书（用于 HTTPS API 调用）
RUN apk add --no-cache ca-certificates

# 创建非 root 用户
RUN adduser -D -u 1000 appuser

# 设置工作目录
WORKDIR /home/engine/project

# 从构建阶段复制二进制文件
COPY --from=builder /gitcode-mcp .

# 复制 .env.example（用户可以挂载自己的配置）
COPY .env.example .

# 设置文件权限
RUN chown -R appuser:appuser /home/engine/project

# 切换到非 root 用户
USER appuser

# 健康检查
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD exit 0

# 暴露端口（SSE 模式使用）
EXPOSE 8000

# 默认启动命令（STDIO 模式）
CMD ["sh", "-c", "./gitcode-mcp"]