# r2d2-hello: the smallest app that exercises the D-092 deploy path end to end, and the reference
# implementation of the watcher contract (/healthz, /metrics, app_needs_agent, /agent/*).
FROM busybox:1.37
ARG BROKEN=0
ARG VERSION=dev
COPY index.html /www/index.html
COPY start.sh handler.sh /
RUN chmod +x /start.sh /handler.sh && echo "$BROKEN" > /broken && echo "$VERSION" > /version
EXPOSE 8080
CMD ["/start.sh"]
