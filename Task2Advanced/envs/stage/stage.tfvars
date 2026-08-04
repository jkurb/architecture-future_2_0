# --- Окружение STAGE: конфигурация, приближенная к prod ---

# ssh_public_key намеренно НЕ задан в tfvars: значение из -var-file
# перекрывало бы секрет TF_VAR_ssh_public_key, передаваемый в CI.
cloud_id    = "b1g0000000000000stg0"
folder_id   = "b1g0000000000000fstg"
environment = "stage"

vm_name = "vm-stage-01"
zone    = "ru-central1-b"

# Ресурсы
cores         = 4
core_fraction = 100
memory        = 8
preemptible   = false

# Диски
boot_image_id  = "fd80bm0rh4rkepi5ksdi" # Ubuntu 22.04 LTS
boot_disk_size = 30
data_disk_size = 100
data_disk_type = "network-ssd"

# Сеть
subnet_id        = "e9b0000000000000sstg"
assign_public_ip = false

# Доступ
ssh_user = "ubuntu"
