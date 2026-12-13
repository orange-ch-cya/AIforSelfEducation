# 构建容器：只读仓库 → 编译 PDF。不持有任何密钥、不执行 git fetch/clone。
# 仓库由宿主 clone 到 /srv/ai-learn，并以只读方式挂载为 /srv/repo。
FROM alpine:3.20

ARG TYPST_VERSION=0.15.1
ARG TYPST_TARGET=x86_64-unknown-linux-musl
ARG WENKAI_URL=https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/fonts/TTF/LXGWWenKai-Regular.ttf

RUN apk add --no-cache \
        ca-certificates curl git python3 tzdata \
        font-noto-cjk \
    && curl -fsSL -o /tmp/typst.tar.xz \
        "https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/typst-${TYPST_TARGET}.tar.xz" \
    && tar -xJf /tmp/typst.tar.xz -C /tmp \
    && install -m755 "/tmp/typst-${TYPST_TARGET}/typst" /usr/local/bin/typst \
    && rm -rf /tmp/typst* \
    && mkdir -p /opt/fonts \
    && curl -fsSL -o /opt/fonts/LXGWWenKai-Regular.ttf "$WENKAI_URL" \
    && typst --version

# 字体：font-noto-cjk 提供 Noto Serif/Sans CJK SC（模板衬线/无衬线），
# /opt/fonts 提供「霞鶩文楷」；typst 通过 TYPST_FONT_PATHS 读取额外字体目录。
ENV TZ=Asia/Shanghai \
    PYTHONUNBUFFERED=1 \
    TYPST_FONT_PATHS=/opt/fonts

WORKDIR /app
COPY poll.py /app/poll.py

CMD ["python3", "/app/poll.py"]
