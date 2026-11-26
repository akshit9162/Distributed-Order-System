#!/usr/bin/env bash
# Build the four service images, start a kind cluster, install metrics-server and the Helm chart, and wait
# until every pod is ready. Needs docker (Docker Desktop or colima), kind, kubectl and helm.
#   deploy/kind-up.sh          create or update
#   deploy/kind-up.sh --down   delete the cluster
set -euo pipefail
cd "$(dirname "$0")/.."
CLUSTER=orders
TAG=dev

if [[ "${1:-}" == "--down" ]]; then kind delete cluster --name "$CLUSTER"; exit; fi

for s in order inventory payment auction; do
  echo "building $s-service"
  docker build -q -t "$s-service:$TAG" "$s-service" >/dev/null
done

kind get clusters | grep -qx "$CLUSTER" || kind create cluster --config deploy/kind/cluster.yaml --wait 120s
for s in order inventory payment auction; do kind load docker-image "$s-service:$TAG" --name "$CLUSTER"; done

# metrics-server feeds the HPAs. kind's kubelets use self-signed certificates, hence --kubelet-insecure-tls.
if ! kubectl -n kube-system get deploy metrics-server >/dev/null 2>&1; then
  kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.7.2/components.yaml
  kubectl -n kube-system patch deploy metrics-server --type=json \
    -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi

helm upgrade --install orders deploy/helm/order-system --set image.tag="$TAG" --wait --timeout 15m
kubectl get pods,hpa
echo
echo "auction page  http://localhost:8084"
echo "order API     http://localhost:8081/orders"
echo "Grafana       http://localhost:3000   Prometheus http://localhost:9090"
