# 构建容器：只读仓库 → 编译 PDF。不持有任何密钥、不执行 git fetch/clone。
# 仓库由宿主 clone 到 /srv/ai-learn，并以只读方式挂载为 /srv/repo。
FROM alpine:3.20

# typst 0.15.1 来自 Alpine edge/community（与项目固定版本一致），不从 GitHub Releases
# 下载——目标服务器直连 GitHub 超时。font-noto-cjk 提供 Noto Serif/Sans CJK SC。
# 版本断言失败会让构建直接挂掉，避免悄悄换 typst 版本。
RUN printf '@edge https://dl-cdn.alpinelinux.org/alpine/edge/main\n@edge https://dl-cdn.alpinelinux.org/alpine/edge/community\n' >> /etc/apk/repositories \
    && apk add --no-cache typst@edge font-noto-cjk python3 tzdata git \
    && typst --version | grep -q '^typst 0\.15\.1 ' \
    && mkdir -p /opt/fonts

# 「霞鶩文楷」随仓库分发（fonts/，OFL 1.1，见 fonts/OFL.txt）：字体上游地址在目标
# 服务器同样不可达，放进构建上下文才能离线复现构建。
COPY fonts/ /opt/fonts/

# typst 通过 TYPST_FONT_PATHS 读取额外字体目录。
ENV TZ=Asia/Shanghai \
    PYTHONUNBUFFERED=1 \
    TYPST_FONT_PATHS=/opt/fonts

WORKDIR /app
COPY poll.py /app/poll.py

CMD ["python3", "/app/poll.py"]
