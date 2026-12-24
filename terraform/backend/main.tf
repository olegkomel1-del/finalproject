# Сервисный аккаунт для Terraform
resource "yandex_iam_service_account" "tf_sa" {
  name = var.sa_name
}

# Роли для сервисного аккаунта (минимально необходимые)
resource "yandex_resourcemanager_folder_iam_member" "tf_sa_roles" {
  for_each = toset([
    "vpc.admin",
    "compute.admin",
    "storage.admin",
    "iam.serviceAccounts.user",
  ])
  folder_id = var.folder_id
  role      = each.key
  member    = "serviceAccount:${yandex_iam_service_account.tf_sa.id}"
}
