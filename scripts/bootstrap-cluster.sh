#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROD_TF_DIR="${REPO_ROOT}/terraform/environments/prod"
AWS_REGION="${AWS_REGION:-us-east-1}"

echo "==> Checking required tools (aws, kubectl, helm, terraform)..."
for cmd in aws kubectl helm terraform; do
  command -v "${cmd}" >/dev/null 2>&1 || { echo "ERROR: ${cmd} is required."; exit 1; }
done

echo "==> Reading Terraform outputs from ${PROD_TF_DIR}..."
cd "${PROD_TF_DIR}"
CLUSTER_NAME="${CLUSTER_NAME:-$(terraform output -raw eks_cluster_name)}"
VPC_ID="${VPC_ID:-$(terraform output -raw vpc_id)}"

echo "==> Updating kubeconfig for EKS cluster: ${CLUSTER_NAME} (${AWS_REGION})..."
aws eks update-kubeconfig --region "${AWS_REGION}" --name "${CLUSTER_NAME}"

echo "==> Adding Helm repositories..."
helm repo add eks https://aws.github.io/eks-charts
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo add argo https://argoproj.github.io/argo-helm
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

echo "==> Installing AWS Load Balancer Controller (using EC2 Node LabRole)..."
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system \
  --set clusterName="${CLUSTER_NAME}" \
  --set region="${AWS_REGION}" \
  --set vpcId="${VPC_ID}" \
  --set serviceAccount.create=true \
  --set serviceAccount.name=aws-load-balancer-controller \
  --wait

echo "==> Installing Metrics Server (required for HPA)..."
helm upgrade --install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --wait

echo "==> Installing ArgoCD..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --set server.service.type=ClusterIP \
  --wait

echo "==> Installing Monitoring Stack (kube-prometheus-stack & loki-stack)..."
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f "${REPO_ROOT}/platform/monitoring/kube-prometheus-stack-values.yaml" \
  --wait

helm upgrade --install loki grafana/loki-stack \
  --namespace monitoring \
  -f "${REPO_ROOT}/platform/monitoring/loki-stack-values.yaml" \
  --wait

echo "==> Applying ArgoCD Root App (App-of-Apps)..."
kubectl apply -f "${REPO_ROOT}/clusters/prod/root-app.yaml"

echo ""
echo "==========================================================================="
echo "Cluster bootstrap completed!"
echo ""
echo "ArgoCD UI (port-forward):"
echo "  kubectl port-forward svc/argocd-server -n argocd 8080:443"
echo "ArgoCD initial admin password:"
echo "  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d && echo"
echo ""
echo "Grafana UI (port-forward):"
echo "  kubectl port-forward svc/prometheus-grafana -n monitoring 3000:80"
echo ""
echo "Frontend ALB URL (wait 1-2 mins for ALB provisioning):"
echo "  kubectl get ingress -n online-boutique"
echo "==========================================================================="
