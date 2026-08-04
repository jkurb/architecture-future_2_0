variable "cloud_id" {
  description = "ID облака Yandex Cloud"
  type        = string
}

variable "folder_id" {
  description = "ID каталога Yandex Cloud"
  type        = string
}

variable "environment" {
  description = "Имя окружения"
  type        = string
}

variable "vm_name" {
  description = "Имя виртуальной машины"
  type        = string
}

variable "zone" {
  description = "Зона доступности"
  type        = string
}

variable "cores" {
  description = "Количество ядер vCPU"
  type        = number
}

variable "core_fraction" {
  description = "Гарантированная доля vCPU, %"
  type        = number
  default     = 100
}

variable "memory" {
  description = "Объём RAM, ГБ"
  type        = number
}

variable "preemptible" {
  description = "Прерываемая ВМ"
  type        = bool
  default     = false
}

variable "boot_image_id" {
  description = "ID образа загрузочного диска"
  type        = string
}

variable "boot_disk_size" {
  description = "Размер загрузочного диска, ГБ"
  type        = number
  default     = 20
}

variable "data_disk_size" {
  description = "Размер подключаемого диска, ГБ"
  type        = number
}

variable "data_disk_type" {
  description = "Тип подключаемого диска"
  type        = string
  default     = "network-ssd"
}

variable "subnet_id" {
  description = "ID подсети"
  type        = string
}

variable "assign_public_ip" {
  description = "Назначить публичный IP"
  type        = bool
  default     = false
}

variable "ssh_user" {
  description = "Имя пользователя для SSH-доступа"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key" {
  description = "Содержимое публичного SSH-ключа. В CI передаётся через переменную окружения TF_VAR_ssh_public_key (секрет), в tfvars не хранится."
  type        = string
}
