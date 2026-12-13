# 构建容器：只读仓库 → 编译 PDF。不持有任何密钥、不执行 git fetch/clone。
# 仓库由宿主 clone 到 /srv/ai-learn，并以只读方式挂载为 /srv/repo。
FROM alpine:3.20

ARG TYPST_VERSION=0.15.1
ARG TYPST_TARGET=x86_64-unknown-linux-musl

# 官方静态包 sha256（x86_64 / typst 0.15.1）。换版本或架构时同步改这个值。
ARG TYPST_SHA256=a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c

ARG WENKAI_URL=https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/fonts/TTF/LXGWWenKai-Regular.ttf
ARG WENKAI_SHA256=2d73eea94ad808999d90c0000c239a84a33b09d4bc6ab6c5b8bbf1eda8a7fc8b

# 服务器直连 GitHub 下载被墙时的镜像前缀：先试官方地址（30s 超时），失败再试镜像。
# 置空则禁用镜像回退。可用 compose 的 GITHUB_PROXY 覆盖。
ARG GITHUB_PROXY=https://gh-proxy.com/

RUN apk add --no-cache \
        ca-certificates curl git python3 tzdata \
        font-noto-cjk \
    && TYPST_URL="https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/typst-${TYPST_TARGET}.tar.xz" \
    && { curl -fsSL --connect-timeout 8 --max-time 30 -o /tmp/typst.tar.xz "$TYPST_URL" \
         || curl -fsSL --connect-timeout 8 --max-time 300 -o /tmp/typst.tar.xz "${GITHUB_PROXY}${TYPST_URL}"; } \
    && echo "${TYPST_SHA256}  /tmp/typst.tar.xz" | sha256sum -c - \
    && tar -xJf /tmp/typst.tar.xz -C /tmp \
    && install -m755 "/tmp/typst-${TYPST_TARGET}/typst" /usr/local/bin/typst \
    && rm -rf /tmp/typst* \
    && mkdir -p /opt/fonts \
    && { curl -fsSL --connect-timeout 8 --max-time 30 -o /opt/fonts/LXGWWenKai-Regular.ttf "$WENKAI_URL" \
         || curl -fsSL --connect-timeout 8 --max-time 300 -o /opt/fonts/LXGWWenKai-Regular.ttf "${GITHUB_PROXY}${WENKAI_URL}"; } \
    && echo "${WENKAI_SHA256}  /opt/fonts/LXGWWenKai-Regular.ttf" | sha256sum -c - \
    && typst --version

# 字体：font-noto-cjk 提供 Noto Serif/Sans CJK SC（模板衬线/无衬线），
# /opt/fonts 提供「霞鶩文楷」；typst 通过 TYPST_FONT_PATHS 读取额外字体目录。
ENV TZ=Asia/Shanghai \
    PYTHONUNBUFFERED=1 \
    TYPST_FONT_PATHS=/opt/fonts

WORKDIR /app
COPY poll.py /app/poll.py

CMD ["python3", "/app/poll.py"]
