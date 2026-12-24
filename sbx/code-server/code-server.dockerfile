# syntax=docker/dockerfile:1
ARG CODESERVER_VERSION
FROM codercom/code-server:${CODESERVER_VERSION} AS code-server

FROM scratch
COPY --from=code-server /usr/lib/code-server /usr/lib/code-server
COPY --from=code-server /usr/bin/code-server /usr/bin/code-server
