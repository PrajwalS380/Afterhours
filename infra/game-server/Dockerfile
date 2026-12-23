# AFTERHOURS dedicated game server image (OPS-004).
# The Godot server binaries are exported by CI first (build/server/afterhours_server.<arch>);
# this image only wraps them. No RUN steps, so the arm64 image builds on an x86 runner without emulation.
#
# Official Debian image via AWS's public mirror of Docker official images (no Docker Hub pull limits, T-15).
# debian-slim: glibc + a shell. (Distroless was tried: Godot runs a shell helper at startup and logs an
# error without one.) The server runs as the unprivileged "nobody" user.
ARG BASE=public.ecr.aws/docker/library/debian:bookworm-slim
FROM ${BASE}

ARG TARGETARCH
COPY --chmod=0555 afterhours_server.${TARGETARCH} /app/afterhours_server

USER 65534:65534
# "nobody" has no home folder; Godot needs a writable one for logs. Nothing here must survive a restart.
ENV HOME=/tmp
EXPOSE 7777/udp
# Token comes from the GAME_SERVER_TOKEN environment variable, never baked into the image.
ENTRYPOINT ["/app/afterhours_server", "--headless"]
CMD ["--", "--port", "7777", "--match-id", "dev"]
