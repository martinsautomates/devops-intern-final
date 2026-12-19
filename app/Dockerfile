FROM nginx:1.30.9-alpine-slim

ARG BUILD_SHA

LABEL org.opencontainers.image.revision="${BUILD_SHA}"

COPY nginx.conf /etc/nginx/nginx.conf
COPY index.html /usr/share/nginx/html/index.html

RUN test -n "${BUILD_SHA}" && \
    sed -i "s/__BUILD_SHA__/${BUILD_SHA}/g" \
    /usr/share/nginx/html/index.html

USER 101:101

EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s \
    --start-period=5s --retries=3 \
    CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1

ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]
