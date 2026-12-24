variable "bucket_name" {
  description = "Имя S3-бакета для хранения стейта Terraform"
  type        = string
  default     = "tfstate-backend"
}

variable "sa_name" {
  description = "Имя сервисного аккаунта для Terraform"
  type        = string
  default     = "terraform-sa"
}
variable "folder_id" {
  description = "ID каталога Yandex Cloud"
  type        = string
}
