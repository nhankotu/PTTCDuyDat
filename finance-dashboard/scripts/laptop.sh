#!/usr/bin/env sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
action=${1:-start}
archive=${2:-"$root/../artifacts/finra-laptop-images.tar"}
command -v docker >/dev/null 2>&1 || { echo 'Install and start Docker Desktop / Docker Engine first.' >&2; exit 1; }
docker info --format '{{.OSType}}'
docker compose version
if [ ! -f "$root/.env.laptop" ]; then
    cp "$root/.env.laptop.example" "$root/.env.laptop"
    echo 'Created .env.laptop from the local example.'
fi
compose() {
    docker compose --project-directory "$root" --env-file "$root/.env.laptop" -f "$root/compose.laptop.yml" "$@"
}
case "$action" in
    build) compose build --pull ;;
    start)
        compose up -d --wait --wait-timeout 300
        compose ps
        echo 'Ready. Open the frontend localhost port shown above (default http://localhost:3000).'
        ;;
    stop) compose down ;;
    logs) compose logs --tail 200 -f ;;
    status) compose ps ;;
    export)
        compose build --pull
        compose pull db
        mkdir -p "$(dirname -- "$archive")"
        docker image save -o "$archive" finra-backend:laptop finra-frontend:laptop postgres:16-alpine
        if command -v sha256sum >/dev/null 2>&1; then
            (cd "$(dirname -- "$archive")" && sha256sum "$(basename -- "$archive")") > "$archive.sha256"
        elif command -v shasum >/dev/null 2>&1; then
            (cd "$(dirname -- "$archive")" && shasum -a 256 "$(basename -- "$archive")") > "$archive.sha256"
        fi
        echo "Exported $archive"
        ;;
    load) docker image load -i "$archive" ;;
    *) echo 'Usage: sh laptop.sh [build|start|stop|logs|status|export|load] [image-archive.tar]' >&2; exit 1 ;;
esac
