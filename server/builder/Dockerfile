FROM alpine:3.20

ARG TYPST_VERSION=0.15.1
ARG TYPST_TARGET=x86_64-unknown-linux-musl
ARG WENKAI_URL=https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/fonts/TTF/LXGWWenKai-Regular.ttf

RUN apk add --no-cache \
        ca-certificates curl git openssh-client python3 tzdata \
        font-noto-cjk \
    && curl -fsSL -o /tmp/typst.tar.xz \
        "https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/typst-${TYPST_TARGET}.tar.xz" \
    && tar -xJf /tmp/typst.tar.xz -C /tmp \
    && install -m755 "/tmp/typst-${TYPST_TARGET}/typst" /usr/local/bin/typst \
    && rm -rf /tmp/typst* \
    && mkdir -p /opt/fonts \
    && curl -fsSL -o /opt/fonts/LXGWWenKai-Regular.ttf "$WENKAI_URL" \
    && typst --version

ENV TZ=Asia/Shanghai \
    FONT_PATHS=/opt/fonts

WORKDIR /app
COPY poll.py /app/poll.py

CMD ["python3", "/app/poll.py"]
