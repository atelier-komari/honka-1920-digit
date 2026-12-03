#!/usr/bin/env bash
# 构建：在容器内的 /ws/project 下执行，结果为 build/main.pdf
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
latexmk -lualatex -interaction=nonstopmode -halt-on-error -file-line-error \
  -outdir=build main.tex
