#!/bin/sh
# Points the control plane at the API over Render's private network, then runs
# the image's own start script.
set -eu

# The Blueprint passes the API's private address as host:port. The control
# plane needs a full URL. The image sets HINDSIGHT_CP_DATAPLANE_API_URL to
# http://localhost:8888 by default, so this overrides it whenever the
# host:port is present.
if [ -n "${HINDSIGHT_API_HOSTPORT:-}" ]; then
  export HINDSIGHT_CP_DATAPLANE_API_URL="http://${HINDSIGHT_API_HOSTPORT}"
fi

# Without an access key, anyone who finds the URL can read and delete every
# memory bank through the UI. Refuse to start rather than leave that open.
if [ -z "${HINDSIGHT_CP_ACCESS_KEY:-}" ]; then
  echo "HINDSIGHT_CP_ACCESS_KEY is required: it protects the control plane UI." >&2
  exit 1
fi

exec /app/start-all.sh
