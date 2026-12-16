# r2d2-hello: the smallest app that exercises the D-092 deploy path end to end.
FROM busybox:1.37
ARG BROKEN=0
COPY index.html /www/index.html
COPY start.sh /start.sh
RUN chmod +x /start.sh && echo "$BROKEN" > /broken
EXPOSE 8080
CMD ["/start.sh"]
