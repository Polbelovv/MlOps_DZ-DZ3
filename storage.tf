# Файл: storage.tf
# Object Storage Service Account and Bucket

# Service Account
resource "yandex_iam_service_account" "sa" {
  folder_id = var.folder_id
  name      = var.sa_name
}

# Статические ключи для SA
resource "yandex_iam_service_account_static_access_key" "sa-static-key" {
  service_account_id = yandex_iam_service_account.sa.id
  description        = "static access key for object storage"
}

# Назначение ролей SA через IAM Binding (вместо отдельных members)
resource "yandex_resourcemanager_folder_iam_binding" "sa_editor" {
  folder_id = var.folder_id
  role      = "editor"
  members = [
    "serviceAccount:${yandex_iam_service_account.sa.id}",
  ]
}

resource "yandex_resourcemanager_folder_iam_binding" "sa_storage_admin" {
  folder_id = var.folder_id
  role      = "storage.admin"
  members = [
    "serviceAccount:${yandex_iam_service_account.sa.id}",
  ]
}

resource "yandex_resourcemanager_folder_iam_binding" "sa_vpc_user" {
  folder_id = var.folder_id
  role      = "vpc.user"
  members = [
    "serviceAccount:${yandex_iam_service_account.sa.id}",
  ]
}

resource "yandex_resourcemanager_folder_iam_binding" "sa_compute_admin" {
  folder_id = var.folder_id
  role      = "compute.admin"
  members = [
    "serviceAccount:${yandex_iam_service_account.sa.id}",
  ]
}

# IAM Binding для Dataproc
resource "yandex_resourcemanager_folder_iam_binding" "dataproc_agent" {
  folder_id = var.folder_id
  role      = "dataproc.agent"
  members = [
    "serviceAccount:${yandex_iam_service_account.sa.id}",
  ]
}

# Создание бакета БЕЗ ACL
resource "yandex_storage_bucket" "bucket" {
  access_key = yandex_iam_service_account_static_access_key.sa-static-key.access_key
  secret_key = yandex_iam_service_account_static_access_key.sa-static-key.secret_key
  bucket     = var.bucket_name

  anonymous_access_flags {
    read = true
    list = true
  }

  force_destroy = true

  depends_on = [
    yandex_resourcemanager_folder_iam_binding.sa_editor,
    yandex_resourcemanager_folder_iam_binding.sa_storage_admin
  ]
}
