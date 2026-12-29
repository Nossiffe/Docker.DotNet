SOCK="${SOCK:-$XDG_RUNTIME_DIR/podman/podman.sock}"

podman pull -q docker.io/library/alpine:3.20
podman create --name filter-test docker.io/library/alpine:3.20 sleep 600
ID="sha256:$(podman image inspect --format '{{.Id}}' docker.io/library/alpine:3.20)"
echo "ID = $ID"

echo "=== ancestor = $ID"
curl -s --unix-socket "$SOCK" -G http://d/containers/json --data-urlencode all=true --data-urlencode "filters={\"ancestor\":[\"$ID\"]}"; echo
echo "=== ancestor = ${ID#sha256:}"
curl -s --unix-socket "$SOCK" -G http://d/containers/json --data-urlencode all=true --data-urlencode "filters={\"ancestor\":[\"${ID#sha256:}\"]}"; echo

for VALUE in "$ID" "${ID#sha256:}"; do
  echo "=== events, image = $VALUE"
  timeout 5 curl -s -N --unix-socket "$SOCK" -G http://d/events --data-urlencode "filters={\"image\":[\"$VALUE\"]}" &
  sleep 1
  podman tag docker.io/library/alpine:3.20 localhost/filter-test:latest
  podman rmi localhost/filter-test:latest
  wait
done

podman rm filter-test
