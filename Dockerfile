# 构建环境：TeX Live 2026（basic 方案）+ 完整的日文支持 + しっぽり明朝 B1
#
# 以前用 full-doc-src 全量镜像，解压后约 11 GB。现在从 basic 起步，
# 只补装需要的宏包集合，体积小得多。
FROM registry.gitlab.com/islandoftex/images/texlive:TL2026-2026-11-29-basic

# 宏包从同一天的 tlnet 存档安装，版本与镜像日期一致，重建时不会漂移。
# 升级时，这里的日期和上面镜像标签里的日期一起改。
ARG TLNET_ARCHIVE=https://texlive.info/tlnet-archive/2026/11/29/tlnet

# 字体固定到 fontdasu/ShipporiMincho 的某次提交，避免上游更新导致排版漂移
ARG SHIPPORI_COMMIT=63431fee6c2cfea772325d6251d2935b7cfa7c6d

RUN <<EOF2
    set -eu
    tlmgr option repository "${TLNET_ARCHIVE}"
    # collection-langjapanese：日文相关的全部宏包和字体（LuaTeX-ja、jlreq、
    # pLaTeX/upLaTeX、原ノ味フォント等）。latexmk 用于构建；fontspec 及其
    # 依赖 xkeyval、filehook 是 luatexja-fontspec 要用的，不在日文集合里。
    tlmgr install \
        collection-langjapanese \
        latexmk \
        fontspec \
        xkeyval \
        filehook
    tlmgr path add
    # tlmgr 遇到不存在的宏包名时返回值仍可能是 0，这里再确认一遍关键文件
    for f in luatexja.sty jlreq.cls luatexja-ruby.sty fontspec.sty xkeyval.sty filehook.sty; do
        kpsewhich "$f" > /dev/null || { echo "缺少 $f" >&2; exit 1; }
    done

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
