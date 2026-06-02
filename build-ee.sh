#!/usr/bin/env bash
# Build the AddCisco2EDA execution environment and push it to a registry your
# AAP cluster can pull from.
#
# The AAP 2.5 supported base already contains ansible.controller, ansible.eda,
# cisco.ios, kubernetes.core, netcommon/utils, sshpass + ssh, and all required
# python libs - so the build (see Containerfile) only layers in nokia.srlinux.
# Because cisco.ios is already present, NO rebuild is needed when attendees add
# a licensed Cisco IOL image (router_nos=cisco_iol).
#
# Usage:
#   ./build-ee.sh                      # build only (image: add-cisco2eda-ee:latest)
#   REGISTRY=quay.io/me ./build-ee.sh  # build + push to quay.io/me/add-cisco2eda-ee
#   ./build-ee.sh --openshift          # build + push to the cluster's internal registry
#
# Prereqs: podman, and `podman login registry.redhat.io` done (base image is gated).
# For --openshift you also need `oc login`.
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-add-cisco2eda-ee}"
TAG="${TAG:-latest}"
REGISTRY="${REGISTRY:-}"

need() { command -v "$1" >/dev/null 2>&1 || { echo "ERROR: '$1' not found in PATH." >&2; exit 1; }; }
need podman

echo ">> Building ${IMAGE_NAME}:${TAG} from Containerfile ..."
podman build -f Containerfile -t "${IMAGE_NAME}:${TAG}" .

# ---- Push to the OpenShift internal registry -------------------------------
if [[ "${1:-}" == "--openshift" ]]; then
  need oc
  NS="${EE_NAMESPACE:-aap}"   # push into AAP's namespace so its pods can pull it
  REG_ROUTE="$(oc get route default-route -n openshift-image-registry -o jsonpath='{.spec.host}' 2>/dev/null || true)"
  if [[ -z "${REG_ROUTE}" ]]; then
    echo "ERROR: internal registry route not exposed. Run:" >&2
    echo "  oc patch configs.imageregistry.operator.openshift.io/cluster --type merge -p '{\"spec\":{\"defaultRoute\":true}}'" >&2
    exit 1
  fi
  echo ">> Logging into internal registry ${REG_ROUTE} ..."
  podman login -u "$(oc whoami)" -p "$(oc whoami -t)" "${REG_ROUTE}" --tls-verify=false
  DEST="${REG_ROUTE}/${NS}/${IMAGE_NAME}:${TAG}"
  podman tag "${IMAGE_NAME}:${TAG}" "${DEST}"
  podman push "${DEST}" --tls-verify=false
  echo ""
  echo ">> Pushed. In AAP, create an Execution Environment with image:"
  echo "     image-registry.openshift-image-registry.svc:5000/${NS}/${IMAGE_NAME}:${TAG}"
  echo "   (Pull type: Always. No registry credential needed when it lives in the AAP namespace.)"
  exit 0
fi

# ---- Push to an external registry (e.g. quay.io) ---------------------------
if [[ -n "${REGISTRY}" ]]; then
  DEST="${REGISTRY}/${IMAGE_NAME}:${TAG}"
  echo ">> Tagging + pushing to ${DEST} (run 'podman login ${REGISTRY%%/*}' first if needed) ..."
  podman tag "${IMAGE_NAME}:${TAG}" "${DEST}"
  podman push "${DEST}"
  echo ""
  echo ">> Pushed. In AAP: add a 'Container Registry' credential for ${REGISTRY%%/*},"
  echo "   then create an Execution Environment with image: ${DEST}"
  exit 0
fi

echo ""
echo ">> Built ${IMAGE_NAME}:${TAG} locally (not pushed)."
echo "   Push with:  REGISTRY=quay.io/<you> ./build-ee.sh   or   ./build-ee.sh --openshift"
