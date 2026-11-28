FROM golang:1.27.3-alpine3.24 AS builder

WORKDIR /app
COPY . /app
RUN CGO_ENABLED=0 go build .

FROM alpine:3.24.3

WORKDIR /app

RUN addgroup -S glance && adduser -S glance -G glance

COPY --from=builder /app/glance .
COPY docs/glance.yml /app/config/glance.yml

USER glance

EXPOSE 8080/tcp

ENTRYPOINT ["/app/glance", "--config", "/app/config/glance.yml"]