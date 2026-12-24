# S3-бакет для стейта
resource "yandex_storage_bucket" "tfstate" {
  bucket     = var.bucket_name
  folder_id  = var.folder_id
  max_size   = 1073741824
  force_destroy = true
}

# Статический ключ для доступа к бакету
resource "yandex_iam_service_account_static_access_key" "tf_sa_key" {
  service_account_id = yandex_iam_service_account.tf_sa.id
  description        = "Static key for Terraform state backend"
}
