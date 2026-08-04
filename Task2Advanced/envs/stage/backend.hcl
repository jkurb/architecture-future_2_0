# Конфигурация S3-backend для окружения STAGE (Yandex Object Storage).
# Используется: terraform init -backend-config=backend.hcl
# Для MinIO замените endpoints.s3, например: http://minio.internal:9000

bucket = "future20-tfstate"
key    = "task2/stage/terraform.tfstate"
region = "ru-central1"

endpoints = {
  s3 = "https://storage.yandexcloud.net"
}

# Блокировка состояния lock-файлом в самом бакете (Terraform >= 1.10,
# требуется поддержка условной записи на стороне хранилища).
use_lockfile = true

# Флаги совместимости с не-AWS S3 (Yandex Object Storage / MinIO)
use_path_style              = true
skip_region_validation      = true
skip_credentials_validation = true
skip_requesting_account_id  = true
skip_metadata_api_check     = true
skip_s3_checksum            = true
