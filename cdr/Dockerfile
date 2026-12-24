FROM alpine:latest

RUN apk add --no-cache bash curl jq netcat-openbsd

COPY cdr.sh /cdr.sh

ENTRYPOINT ["/cdr.sh"]
