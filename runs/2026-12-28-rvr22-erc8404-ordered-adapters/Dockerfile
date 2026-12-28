FROM oven/bun:1.3.14-debian AS bun
FROM python:3.12.10-slim
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun
