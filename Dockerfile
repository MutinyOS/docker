FROM alpine:3.21

RUN apk add --no-cache qemu-system-x86_64

COPY entrypoint /entrypoint
RUN chmod +x /entrypoint

WORKDIR /mutiny
ENTRYPOINT ["/entrypoint"]
