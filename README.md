# Online Boutique — GitOps & Infrastructure Repository (`online-boutique-gitops`)

Repository quản lý toàn bộ **Infrastructure-as-Code (Terraform)** và **GitOps Kubernetes Manifests (ArgoCD + Kustomize)** cho hệ thống **Online Boutique** chạy trên **Amazon EKS (v1.31)** tại **AWS Academy Learner Lab (`us-east-1`, Account `302913438297`)**, sử dụng **Docker Hub** (`ducthinhahihi/online-boutique-<service-name>`) làm Container Registry.

---

## 1. Kiến trúc tổng thể (Docker Hub + GitOps trên AWS Academy Learner Lab)

```mermaid
flowchart LR
    subgraph GitHub["GitHub (online-boutique-app & online-boutique-gitops)"]
        APP["online-boutique-app\n(11 Microservices + CI)"]
        GITOPS["online-boutique-gitops\n(Terraform + Kustomize + ArgoCD)"]
    end

    subgraph CI["GitHub Actions CI"]
        PF["dorny/paths-filter"]
        TRIVY["Trivy Scan\n(CRITICAL/HIGH)"]
        KUST["kustomize edit set image"]
    end

    DH["Docker Hub\n(ducthinhahihi/online-boutique-*)"]

    subgraph AWS["AWS Academy Learner Lab (us-east-1)"]
        LABROLE["Pre-existing LabRole\n(EKS Cluster + Nodes)"]
        ELB["AWS LoadBalancer"]

        subgraph EKS["Amazon EKS v1.31 (t3.large x4)"]
            ARGO["ArgoCD\n(App-of-Apps)"]
            APP_NS["online-boutique / dev\n(11 Services + Redis)"]
            MON["Monitoring\n(Prometheus + Grafana + Loki)"]
        end
    end

    APP --> PF --> TRIVY
    TRIVY -->|DOCKERHUB_USERNAME + TOKEN| DH
    TRIVY --> KUST -->|GITOPS_TOKEN| GITOPS

    GITOPS -->|Pull & Sync| ARGO
    ARGO --> APP_NS
    DH -->|Pull Images| APP_NS
    LABROLE --> EKS
    ELB --> APP_NS
    APP_NS -->|Metrics & Logs| MON
```

---

## 2. Cấu trúc thư mục

```text
online-boutique-gitops/
├── terraform/
│   ├── bootstrap/              # S3 Bucket (online-boutique-tfstate-302913438297-us-east-1) & DynamoDB
│   ├── modules/
│   │   ├── vpc/                # VPC, Public/Private Subnets, NAT GW, EKS & ELB tags
│   │   └── eks/                # EKS v1.31, Managed Node Groups (t3.large x4) dùng LabRole
│   └── environments/prod/      # Khởi tạo hạ tầng Prod + backend S3/DynamoDB
├── clusters/prod/              # ArgoCD Root App (App-of-Apps pattern)
├── apps/online-boutique/
│   ├── base/                   # 11 microservices + redis-cart (imagePullPolicy: Always, probes & resources)
│   └── overlays/
│       ├── dev/                # Dev overlay (CI tự động cập nhật image tag Docker Hub vào đây)
│       └── prod/               # Prod overlay (replicas cao hơn + frontend LoadBalancer)
├── platform/
│   ├── argocd/                 # AppProject, ApplicationSet (dev/prod) & Platform Apps
│   ├── autoscaling/            # HPA cho frontend và checkoutservice
│   ├── security/               # NetworkPolicy chặn truy cập redis-cart trừ cartservice
│   ├── ingress/                # AWS ALB Ingress manifest (tuỳ chọn)
│   └── monitoring/             # Helm values cho kube-prometheus-stack & loki-stack
└── scripts/
    ├── setup-aws-prereqs.sh    # Tạo S3/DynamoDB remote state
    └── bootstrap-cluster.sh    # Cài Metrics Server, ArgoCD, Monitoring & Root App
```

---

## 3. Hướng dẫn triển khai từ A–Z (AWS Academy Learner Lab + Docker Hub)

### Bước 1: Export AWS Credentials phiên Learner Lab
Lấy credentials từ **AWS Academy → Learner Lab → AWS Details → AWS CLI** và export vào terminal:
```bash
export AWS_ACCESS_KEY_ID="..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_SESSION_TOKEN="..."
export AWS_DEFAULT_REGION="us-east-1"
```

### Bước 2: Tạo Terraform Remote Backend (S3 + DynamoDB)
```bash
chmod +x scripts/*.sh
./scripts/setup-aws-prereqs.sh
```

### Bước 3: Triển khai hạ tầng AWS (VPC, EKS)
```bash
cd terraform/environments/prod
terraform init
terraform plan
terraform apply
```

### Bước 4: Cấu hình GitHub Secrets cho repo `online-boutique-app`
Trong **Settings → Secrets and variables → Actions** của repo `online-boutique-app`, tạo 3 secrets:
- `DOCKERHUB_USERNAME` (`ducthinhahihi`)
- `DOCKERHUB_TOKEN` (Docker Hub Access Token)
- `GITOPS_TOKEN` (Fine-grained PAT quyền `Contents: Read & Write` trên repo `online-boutique-gitops`)

Sau đó vào tab **Actions** → **CI - Build, Scan, Push Docker Hub & Update GitOps** → **Run workflow** (`service: all`).

### Bước 5: Bootstrap EKS Cluster (Metrics Server, ArgoCD, Monitoring)
```bash
./scripts/bootstrap-cluster.sh
```

### Bước 6: Kiểm tra hệ thống
```bash
kubectl get svc frontend -n online-boutique
kubectl get pods -n online-boutique
kubectl get pods -n online-boutique-dev
```

---

## 4. Hướng dẫn Destroy hạ tầng (Tránh tốn phí AWS)

```bash
kubectl delete -f clusters/prod/root-app.yaml
kubectl delete svc frontend -n online-boutique --ignore-not-found
kubectl delete svc argocd-server -n argocd --ignore-not-found
sleep 90

cd terraform/environments/prod
terraform destroy

cd ../../bootstrap
terraform destroy
```
