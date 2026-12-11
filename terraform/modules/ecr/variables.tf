variable "ecr_namespace" {
  description = "Namespace prefix for ECR repositories"
  type        = string
  default     = "online-boutique"
}

variable "services" {
  description = "List of microservice names to create ECR repositories for"
  type        = list(string)
  default = [
    "adservice",
    "cartservice",
    "checkoutservice",
    "currencyservice",
    "emailservice",
    "frontend",
    "loadgenerator",
    "paymentservice",
    "productcatalogservice",
    "recommendationservice",
    "shippingservice",
  ]
}

variable "max_image_count" {
  description = "Maximum number of images to retain per ECR repository"
  type        = number
  default     = 5
}
