# ToolJet Community Edition's official image, pinned to an LTS release (ce-lts-latest points at
# the 3.21 line). The wrapper creates the first administrator from Railway variables on an
# internal port before the public port opens, sizes Node's heap to the service's memory, and
# shows a page that says what to fix instead of a crash loop.
FROM tooljet/tooljet-ce:v3.21.101-lts

COPY --chown=appuser:0 --chmod=0755 railway-entrypoint.sh /app/railway-entrypoint.sh
COPY --chown=appuser:0 railway-notice.js railway-setup-admin.js /app/

ENV SERVE_CLIENT=true \
	LISTEN_ADDR=:: \
	PORT=3000 \
	DEPLOYMENT_PLATFORM=railway

ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/app/railway-entrypoint.sh"]
