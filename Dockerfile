# 构建环境：TeX Live 2026 全量镜像 + しっぽり明朝 B1（带墨痕的版本）
# 基底镜像与 resume、snowflake 项目相同，本机可复用已有的镜像层
FROM registry.gitlab.com/islandoftex/images/texlive:TL2026-2026-08-23-full-doc-src

# 字体固定到 fontdasu/ShipporiMincho 的某次提交，避免上游更新导致排版漂移
ARG SHIPPORI_COMMIT=63431fee6c2cfea772325d6251d2935b7cfa7c6d
RUN <<EOF2
    set -eu
    mkdir -p /usr/local/share/fonts/shippori
    cd /usr/local/share/fonts/shippori
    base="https://github.com/fontdasu/ShipporiMincho/raw/${SHIPPORI_COMMIT}"
    for w in Regular Medium SemiBold Bold ExtraBold; do
        curl -fLo "ShipporiMinchoB1-${w}.ttf" "${base}/fonts/ttf/ShipporiMinchoB1-${w}.ttf"
    done
    curl -fLo OFL.txt "${base}/OFL.txt"
    fc-cache -f
    luaotfload-tool --update --force

    git config --global --add safe.directory /ws
EOF2
