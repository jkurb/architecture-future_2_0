# --- Окружение DEV: минимальные ресурсы, прерываемая ВМ ---
# ssh_public_key намеренно НЕ задан в tfvars: значение из -var-file
# перекрывало бы секрет TF_VAR_ssh_public_key, передаваемый в CI.

cloud_id    = "b1g0000000000000dev0"
folder_id   = "b1g0000000000000fdev"
environment = "dev"

vm_name = "vm-dev-01"
zone    = "ru-central1-a"

# Ресурсы
cores         = 2
core_fraction = 20
memory        = 2
preemptible   = true

# Диски
boot_image_id  = "fd80bm0rh4rkepi5ksdi" # Ubuntu 22.04 LTS
boot_disk_size = 20
data_disk_size = 30
data_disk_type = "network-hdd"

# Сеть
subnet_id        = "e9b0000000000000sdev"
assign_public_ip = true

# Доступ
ssh_user = "ubuntu"
