# 进入构建容器的交互式 shell，之后执行 bash build.sh
docker compose run --rm -it --remove-orphans --entrypoint bash tex
