#!/bin/bash
# Railway entrypoint for ToolJet CE. Does what upstream's ce-entrypoint.sh does (bundled Redis,
# wait for Postgres, database setup and migrations), and on top of it:
#  - checks the variables and the memory first, and serves a notice page instead of crash-looping;
#  - sizes Node's heap to the service's memory (the image hard-codes 4 GB);
#  - creates the first super admin on a loopback port before the public port opens.
set -u
cd /app

notice() {
	echo "railway: $1" >&2
	exec node /app/railway-notice.js "$1"
}

# --- variables -------------------------------------------------------------------------
for v in PG_HOST PG_USER PG_PASS PG_DB TOOLJET_DB TOOLJET_DB_HOST TOOLJET_DB_USER TOOLJET_DB_PASS PGRST_HOST; do
	[ -n "${!v:-}" ] || notice "The variable $v is empty. It is wired to the bundled Postgres and PostgREST services by the template; restore it."
done
[[ "${LOCKBOX_MASTER_KEY:-}" =~ ^[0-9a-fA-F]{64}$ ]] \
	|| notice "LOCKBOX_MASTER_KEY must be 64 hexadecimal characters (it encrypts data source credentials; never change it once set)."
[[ "${SECRET_KEY_BASE:-}" =~ ^[0-9a-fA-F]{64,}$ ]] \
	|| notice "SECRET_KEY_BASE must be at least 64 hexadecimal characters (the template generates 128)."
[ "${#PGRST_JWT_SECRET}" -ge 32 ] 2>/dev/null \
	|| notice "PGRST_JWT_SECRET must be at least 32 characters, and the same on the ToolJet and PostgREST services."
[[ "${TOOLJET_HOST:-}" =~ ^https?://[^/]+ ]] \
	|| notice "TOOLJET_HOST must be the public address with its scheme, e.g. https://tooljet.example.com."
[[ "${TOOLJET_ADMIN_EMAIL:-}" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] \
	|| notice "TOOLJET_ADMIN_EMAIL must be an email address (the first administrator's login)."
[ "${#TOOLJET_ADMIN_PASSWORD}" -ge 12 ] 2>/dev/null \
	|| notice "TOOLJET_ADMIN_PASSWORD must be at least 12 characters."

# --- memory ----------------------------------------------------------------------------
MIN_MB=${MIN_MEMORY_MB:-900}
mem_mb=0
if [ -r /sys/fs/cgroup/memory.max ] && [[ "$(cat /sys/fs/cgroup/memory.max)" =~ ^[0-9]+$ ]]; then
	mem_mb=$(( $(cat /sys/fs/cgroup/memory.max) / 1048576 ))
fi
if [ "$mem_mb" -gt 0 ] && [ "${MEMORY_CHECK:-true}" != false ] && [ "$mem_mb" -lt "$MIN_MB" ]; then
	notice "ToolJet needs at least 1 GB of memory and this service has ${mem_mb} MB (the Free plan gives 0.5 GB per service). Move to a plan with more memory, or set MEMORY_CHECK=false to try anyway."
fi
if [ "$mem_mb" -gt 0 ]; then
	heap=$(( mem_mb * 7 / 10 ))
	[ "$heap" -gt 4096 ] && heap=4096
	[ "$heap" -lt 256 ] && heap=256
	export NODE_OPTIONS="--max-old-space-size=$heap"
	echo "railway: $mem_mb MB available, Node heap capped at $heap MB"
fi

# --- upstream ce-entrypoint.sh: bundled Redis, Postgres, migrations ----------------------
if { [ -z "${REDIS_HOST:-}" ] || [ "$REDIS_HOST" = localhost ]; } && ! pgrep -x redis-server >/dev/null 2>&1; then
	export REDIS_PASSWORD="${REDIS_PASSWORD:-$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')}"
	conf=$(mktemp); chmod 600 "$conf"
	printf 'include %s\nrequirepass %s\n' /app/redis.conf "$REDIS_PASSWORD" >"$conf"
	redis-server "$conf" && echo "railway: bundled Redis started"
fi

./server/scripts/wait-for-it.sh "$PG_HOST:${PG_PORT:-5432}" --strict --timeout=300 -- true \
	|| notice "Postgres at $PG_HOST:${PG_PORT:-5432} did not answer within 5 minutes. Check that the Postgres service is running, then redeploy ToolJet."
npm run db:setup:prod \
	|| notice "Database setup failed (see the deploy logs). Usually the Postgres password variables don't match; fix them and redeploy."

# --- first super admin, before the public port opens -----------------------------------
users=$(PGPASSWORD="$PG_PASS" psql -h "$PG_HOST" -p "${PG_PORT:-5432}" -U "$PG_USER" -d "$PG_DB" -tAc 'SELECT count(*) FROM users' 2>/dev/null)
if [ "$users" = 0 ]; then
	echo "railway: no users yet, creating the first super admin on a loopback port"
	PORT=3999 LISTEN_ADDR=127.0.0.1 npm run start:prod &
	pid=$!
	ok=
	for _ in $(seq 1 180); do
		kill -0 "$pid" 2>/dev/null || break
		if curl -fsS -o /dev/null http://127.0.0.1:3999/api/health; then ok=1; break; fi
		sleep 2
	done
	[ -n "$ok" ] && node /app/railway-setup-admin.js 3999 && created=1 || created=
	kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
	pkill -f 'node.*dist/src/main' 2>/dev/null; sleep 1
	[ -n "$created" ] || notice "Creating the first administrator failed (see the deploy logs). Redeploy to try again."
elif ! [[ "$users" =~ ^[0-9]+$ ]]; then
	notice "Could not read the users table after setup (see the deploy logs)."
fi

exec npm run start:prod
