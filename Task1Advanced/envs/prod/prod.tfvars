# --- Окружение PROD: максимальные ресурсы, без прерываемости ---

cloud_id    = "b1g0000000000000prd0"
folder_id   = "b1g0000000000000fprd"
environment = "prod"

vm_name = "vm-prod-01"
zone    = "ru-central1-d"

# Ресурсы
cores         = 8
core_fraction = 100
memory        = 16
preemptible   = false

# Диски
boot_image_id  = "fd80bm0rh4rkepi5ksdi" # Ubuntu 22.04 LTS
boot_disk_size = 50
data_disk_size = 500
data_disk_type = "network-ssd-nonreplicated"

# Сеть
subnet_id        = "e9b0000000000000sprd"
assign_public_ip = false

# Доступ
ssh_user            = "ubuntu"
ssh_public_key_path = "~/.ssh/id_ed25519.pub"
