# AIOps & ChatOps — K8sGPT Operator + HolmesGPT + Telegram Bot

Thư mục này triển khai đồng thời **bộ đôi AIOps (K8sGPT Operator + HolmesGPT)** kết hợp **Telegram Bot Notification** theo chuẩn GitOps trên Amazon EKS:

| Công cụ | Vai trò chính | Nguồn dữ liệu & Kênh thông báo |
| :--- | :--- | :--- |
| **K8sGPT Operator** | Quét cấu hình cụm định kỳ (*Proactive Static/Config Analysis*) | Pod, Deployment, Service, Ingress, PVC, HPA → Metric `k8sgpt_results_by_type` → Alertmanager → **Telegram** |
| **HolmesGPT** | Điều tra sự cố theo cảnh báo (*Alert-driven Multi-source RCA*) | Alertmanager Webhook + Prometheus + Loki → Google Gemini → Gửi báo cáo RCA về **Telegram** |
| **Alertmanager** | Định tuyến cảnh báo song song (`continue: true`) | Gửi đồng thời tới **HolmesGPT Webhook** và **Telegram Bot** (`chat_id: 5760119993`) |

---

## 1. Danh sách file cấu hình

| File | Mục đích |
| :--- | :--- |
| `k8sgpt-values.yaml` | Helm values cho `k8sgpt/k8sgpt-operator` (requests `50m/128Mi`, limits `200m/256Mi`, bật `ServiceMonitor`) |
| `k8sgpt-cr.yaml` | Custom Resource `K8sGPT` (`k8sgpt-eks-analyzer`) dùng backend `google`, model `gemini-2.5-flash`, `anonymize: true` |
| `holmesgpt-values.yaml` | Helm values cho Robusta `holmes` (toolsets `kubernetes/core`, `prometheus/metrics`, `loki/logs`, Alertmanager webhook & Telegram RCA) |
| `telegram-secret.yaml` | Secret `telegram-bot-secret` (chứa `bot-token` và `chat-id`) ở cả 2 namespace `monitoring` và `k8sgpt-operator-system` |
| `secret-template.yaml` | Template tham khảo cấu trúc Secret cho Google Gemini API Key (tuyệt đối không lưu Gemini API Key thật trong Git) |

---

## 2. Tạo Secret chứa Google Gemini API Key (Chạy trên terminal)

```bash
kubectl create namespace k8sgpt-operator-system --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic k8sgpt-secret \
  --from-literal=api-key="<GEMINI_API_KEY>" \
  -n k8sgpt-operator-system

kubectl create secret generic holmesgpt-secret \
  --from-literal=api-key="<GEMINI_API_KEY>" \
  -n k8sgpt-operator-system
```

*(Lưu ý: `telegram-bot-secret` được ArgoCD tự động đồng bộ từ `platform/aiops/telegram-secret.yaml` vào cả 2 namespace `monitoring` và `k8sgpt-operator-system`.)*

---

## 3. Kiểm thử nhận cảnh báo & báo cáo RCA trên Telegram

### 3.1. Giả lập sự cố Pod lỗi (`ImagePullBackOff`)
```bash
kubectl run aiops-fault-test \
  --image=ducthinhahihi/sai-ten-image:v1 \
  -n online-boutique
```

Sau khoảng **1–2 phút**, kiểm tra:
1. **Trên Kubernetes:** `kubectl get results -n k8sgpt-operator-system -o yaml` để xem kết quả chẩn đoán của K8sGPT.
2. **Trên Telegram (Chat ID `5760119993`):**
   - Nhận tin nhắn cảnh báo tức thời từ **Alertmanager** (`alertname`, `severity`, `namespace`, `pod`, `description`).
   - Nhận báo cáo **Root Cause Analysis (RCA)** kèm đề xuất lệnh sửa từ **HolmesGPT**.

Dọn dẹp Pod kiểm thử sau khi xác nhận tin nhắn đã về Telegram:
```bash
kubectl delete pod aiops-fault-test -n online-boutique
```

### 3.2. Kiểm thử gửi tin nhắn thủ công qua Alertmanager (Tuỳ chọn)
```bash
kubectl port-forward svc/prometheus-alertmanager -n monitoring 9093:9093
curl -X POST http://localhost:9093/api/v2/alerts \
  -H "Content-Type: application/json" \
  -d '[{"labels":{"alertname":"TestTelegramAIOps","severity":"warning","namespace":"online-boutique","pod":"frontend-test"},"annotations":{"summary":"Kiểm thử kết nối Alertmanager -> Telegram & HolmesGPT"}}]'
```
