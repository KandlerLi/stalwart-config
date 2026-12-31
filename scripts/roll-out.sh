#!/usr/bin/env bash
# Local plan/apply through a port-forward to Stalwart's private Service. Run aws login as julian first. See docs/README.md.

set -euo pipefail

usage() {
  echo "usage: $(basename "$0") plan|apply" >&2
  exit 1
}

[ $# -eq 1 ] || usage
mode="$1"
case "$mode" in
  plan | apply) ;;
  *) usage ;;
esac

fail() {
  echo "roll-out.sh: $1" >&2
  exit 1
}

cd "$(dirname "${BASH_SOURCE[0]}")/.."

export KUBECONFIG="${HOME}/.kube/k3s-node-1.yaml"
[ -f "${KUBECONFIG}" ] || fail "${KUBECONFIG} is missing"
aws sts get-caller-identity >/dev/null || fail "no AWS session, run aws login as julian"

# Own local port, so an open or stale tunnel on 6443 doesn't matter.
work_dir="$(mktemp -d)"
forward_pid=""
cleanup() {
  [ -z "${forward_pid}" ] || kill "${forward_pid}" 2>/dev/null || true
  ssh -S "${work_dir}/ssh" -O exit homeserver 2>/dev/null || true
  rm -rf "${work_dir}"
}
trap cleanup EXIT

ssh -M -S "${work_dir}/ssh" -f -N -o ExitOnForwardFailure=yes -o ConnectTimeout=10 \
  -L 16443:192.168.101.10:6443 julian@192.168.178.100
kubectl --server https://127.0.0.1:16443 -n apps port-forward svc/stalwart-internal 18083:8080 \
  >"${work_dir}/forward.log" 2>&1 &
forward_pid=$!

for _ in $(seq 20); do
  # A dead port-forward must not let the check pass against someone else's listener.
  kill -0 "${forward_pid}" 2>/dev/null || fail "port-forward failed: $(cat "${work_dir}/forward.log")"
  curl -fsS -m 2 -o /dev/null http://127.0.0.1:18083/healthz/live 2>/dev/null && ready=1 && break
  sleep 1
done
[ "${ready:-0}" -eq 1 ] || fail "Stalwart's API did not answer on 127.0.0.1:18083"

terraform init -input=false
terraform fmt -check -recursive
terraform validate
if [ "${mode}" = "plan" ]; then
  terraform plan -input=false
else
  # Interactive on purpose: apply prints the plan itself and its confirm prompt is the review step.
  terraform apply -input=false
fi
