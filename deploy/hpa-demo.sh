#!/usr/bin/env bash
# Drive order-service with concurrent POST /orders until its HPA scales out, printing CPU and replicas
# every 10 s. Each request carries a fresh idempotency key, so every one creates an order and starts a SAGA.
# With LOG=<dir>, each request's status and time are kept and a summary (requests, success rate, p50/p95
# latency, peak replicas) is printed at the end and written to <dir>/summary.txt.
set -euo pipefail
URL=${URL:-http://localhost:8081}
DURATION=${DURATION:-180}
WORKERS=${WORKERS:-16}
LOG=${LOG:-}
[[ -n "$LOG" ]] && mkdir -p "$LOG"

seed() { kubectl run "seed-$1" --rm -i --restart=Never --quiet --image=curlimages/curl:8.10.1 -- \
  -fsS -X POST "$2" -H 'content-type: application/json' -d "$3" >/dev/null; }
seed inv inventory-service:8082/inventory/seed '{"productId":"load-test-sku","quantity":100000000}'
seed pay payment-service:8083/accounts/seed '{"customerId":"load-test-customer","balance":999999999}'

end=$((SECONDS + DURATION))
for w in $(seq "$WORKERS"); do
  ( i=0; while (( SECONDS < end )); do
      i=$((i + 1))
      out=$(curl -s -o /dev/null -w '%{http_code} %{time_total}' --max-time 10 -X POST "$URL/orders" \
        -H 'content-type: application/json' \
        -d "{\"idempotencyKey\":\"hpa-$$-$w-$i\",\"customerId\":\"load-test-customer\",\"productId\":\"load-test-sku\",\"quantity\":1,\"amount\":1.00}") || true
      [[ -n "$LOG" ]] && echo "$out" >> "$LOG/requests.$w"
    done ) &
done
for _ in $(seq $(( (DURATION + 120) / 10 ))); do
  line="$(date +%T)  $(kubectl get hpa order-service \
    -o jsonpath='cpu {.status.currentMetrics[0].resource.current.averageUtilization}%  replicas {.status.currentReplicas}')"
  echo "$line"; [[ -n "$LOG" ]] && echo "$line" >> "$LOG/hpa.txt"
  sleep 10
done
wait

if [[ -n "$LOG" ]]; then
  cat "$LOG"/requests.* | sort -k2 -n | awk -v dur="$DURATION" -v peak="$(awk '{print $NF}' "$LOG/hpa.txt" | sort -n | tail -1)" '
    { t[NR] = $2; if ($1 ~ /^2/) ok++ }
    END {
      printf "requests     %d over %ds (%.0f/s)\n", NR, dur, NR / dur
      printf "success      %.1f%% (2xx)\n", 100 * ok / NR
      printf "latency p50  %.0f ms\n", 1000 * t[int(NR * 0.50) + 1]
      printf "latency p95  %.0f ms\n", 1000 * t[int(NR * 0.95) + 1]
      printf "replicas     1 -> %s (order-service HPA)\n", peak
    }' | tee "$LOG/summary.txt"
fi
