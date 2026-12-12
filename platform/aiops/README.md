# AIOps — K8sGPT Operator + Google Gemini (`gemini-2.5-flash`)

Thư mục này cấu hình **K8sGPT Operator** chạy theo mô hình GitOps trên Amazon EKS để tự động phát hiện, ẩn danh hóa (`anonymize: true`) và phân tích nguyên nhân gốc rễ (Root Cause Analysis) các sự cố Kubernetes bằng **Google Gemini API**, đồng thời xuất metrics sang Prometheus/Grafana.

---

## 1. Danh sách file cấu hình

| File | Mục đích |
| :--- | :--- |
| `k8sgpt-values.yaml` | Helm values cho `k8sgpt/k8sgpt-operator` (requests `50m/128Mi`, limits `200m/256Mi`, bật `ServiceMonitor` cho `kube-prometheus-stack`) |
| `k8sgpt-cr.yaml` | Custom Resource `K8sGPT` (`k8sgpt-eks-analyzer`) dùng backend `google`, model `gemini-2.5-flash`, `anonymize: true` |
| `secret-template.yaml` | Template tham khảo cấu trúc Secret `k8sgpt-secret` (tuyệt đối không lưu API Key thật trong Git) |

---

## 2. Tạo Secret chứa Google Gemini API Key (Chạy trên terminal)

> [!CAUTION]
> Không bao giờ commit API Key thật lên Git. Luôn tạo Secret trực tiếp qua `kubectl` trước khi sync `k8sgpt-cr.yaml`.

```bash
kubectl create namespace k8sgpt-operator-system --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic k8sgpt-secret \
  --from-literal=api-key="<GEMINI_API_KEY>" \
  -n k8sgpt-operator-system
```

---

## 3. Kiểm thử AIOps (Fault Injection Test)

Tạo một Pod cố tình sai tên Docker image để kích hoạt lỗi `ImagePullBackOff`:

```bash
kubectl run aiops-fault-test \
  --image=ducthinhahihi/sai-ten-image:v1 \
  -n online-boutique
```

Đợi khoảng 15–30 giây để K8sGPT Operator quét sự cố và gọi Google Gemini API, sau đó xem kết quả chẩn đoán:

```bash
kubectl get results -n k8sgpt-operator-system
kubectl get results -n k8sgpt-operator-system -o yaml
```

Dọn dẹp Pod kiểm thử sau khi xác nhận kết quả:

```bash
kubectl delete pod aiops-fault-test -n online-boutique
```
