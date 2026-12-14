# Hindsight Control Plane (web UI) on Render.
#
# Runs the official image unchanged, with a small start script that builds the
# API's private URL (see render-start.sh). Keep the tag in step with the API
# image in render.yaml.
FROM ghcr.io/vectorize-io/hindsight-control-plane:1.3.2

COPY render-start.sh /app/render-start.sh

CMD ["sh", "/app/render-start.sh"]
