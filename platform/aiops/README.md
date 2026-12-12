# AIOps — Bộ đôi K8sGPT Operator + HolmesGPT (Google Gemini `gemini-2.5-flash`)

Thư mục này triển khai đồng thời **2 công cụ AIOps bổ trợ nhau** theo chuẩn GitOps trên Amazon EKS:

| Công cụ | Vai trò chính | Nguồn dữ liệu |
| :--- | :--- | :--- |
| **K8sGPT Operator** | Quét cấu hình cụm định kỳ (*Proactive Static/Config Analysis*) | Pod, Deployment, Service, Ingress, PVC, HPA |
| **HolmesGPT** | Điều tra sự cố theo cảnh báo (*Alert-driven Multi-source RCA*) | Alertmanager + Prometheus Metrics + Loki Logs + Kubernetes Events |

---

## 1. Danh sách file cấu hình

| File | Mục đích |
| :--- | :--- |
| `k8sgpt-values.yaml` | Helm values cho `k8sgpt/k8sgpt-operator` (requests `50m/128Mi`, limits `200m/256Mi`, bật `ServiceMonitor`) |
| `k8sgpt-cr.yaml` | Custom Resource `K8sGPT` (`k8sgpt-eks-analyzer`) dùng backend `google`, model `gemini-2.5-flash`, `anonymize: true` |
| `holmesgpt-values.yaml` | Helm values cho Robusta `holmes` (requests `50m/128Mi`, limits `250m/256Mi`, toolsets `kubernetes/core`, `prometheus/metrics`, `loki/logs`, Alertmanager webhook) |
| `secret-template.yaml` | Template tham khảo cấu trúc Secret (tuyệt đối không lưu API Key thật trong Git) |

---

## 2. Tạo Secret chứa Google Gemini API Key (Chạy trên terminal)

> [!CAUTION]
> Không bao giờ commit API Key thật lên Git. Luôn tạo Secret trực tiếp qua `kubectl`.

```bash
kubectl create namespace k8sgpt-operator-system --dry-run=client -o yaml | kubectl apply -f -

# Secret cho K8sGPT Operator
kubectl create secret generic k8sgpt-secret \
  --from-literal=api-key="<GEMINI_API_KEY>" \
  -n k8sgpt-operator-system

# Secret cho HolmesGPT
kubectl create secret generic holmesgpt-secret \
  --from-literal=api-key="<GEMINI_API_KEY>" \
  -n k8sgpt-operator-system
```

---

## 3. Tích hợp Alertmanager Webhook cho HolmesGPT

Trong cấu hình `Alertmanager` (`kube-prometheus-stack`), thêm receiver trỏ về service của HolmesGPT trong cụm để tự động điều tra khi có cảnh báo (`KubePodCrashLooping`, `TargetDown`, `HighCPU`):

```yaml
receivers:
  - name: "holmesgpt-webhook"
    webhook_configs:
      - url: "http://holmesgpt.k8sgpt-operator-system.svc.cluster.local:8080/api/alertmanager"
        send_resolved: false
```

---

## 4. Kiểm thử Bộ đôi AIOps

### 4.1. Kiểm thử K8sGPT Operator (Fault Injection Test)
```bash
kubectl run aiops-fault-test \
  --image=ducthinhahihi/sai-ten-image:v1 \
  -n online-boutique

# Đợi 15-30s rồi xem kết quả chẩn đoán
kubectl get results -n k8sgpt-operator-system -o yaml

# Dọn dẹp
kubectl delete pod aiops-fault-test -n online-boutique
```

### 4.2. Kiểm thử HolmesGPT (Truy vấn đa nguồn Metrics + Logs)
Port-forward tới API của HolmesGPT và gửi câu hỏi điều tra sự cố:

```bash
kubectl port-forward svc/holmesgpt -n k8sgpt-operator-system 8080:8080

curl -X POST http://localhost:8080/api/chat \
  -H "Content-Type: application/json" \
  -d '{
    "ask": "Tại sao service checkoutservice bị tăng độ trễ hoặc restart?"
  }'
```
Hoặc dùng HolmesGPT CLI trực tiếp từ máy trạm:
```bash
export GEMINI_API_KEY="<GEMINI_API_KEY>"
holmes ask "Tại sao service checkoutservice bị tăng độ trễ hoặc restart?" \
  --model="gemini/gemini-2.5-flash"
```
