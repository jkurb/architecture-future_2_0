variable "vm_name" {
  description = "Имя виртуальной машины"
  type        = string
}

variable "zone" {
  description = "Зона доступности для размещения ВМ и диска"
  type        = string
}

variable "platform_id" {
  description = "Платформа виртуальной машины"
  type        = string
  default     = "standard-v3"
}

variable "cores" {
  description = "Количество ядер vCPU"
  type        = number

  validation {
    condition     = var.cores >= 2
    error_message = "Количество ядер должно быть не менее 2."
  }
}

variable "core_fraction" {
  description = "Гарантированная доля vCPU, %"
  type        = number
  default     = 100
}

variable "memory" {
  description = "Объём RAM, ГБ"
  type        = number

  validation {
    condition     = var.memory >= 1
    error_message = "Объём RAM должен быть не менее 1 ГБ."
  }
}

variable "preemptible" {
  description = "Прерываемая ВМ (дешевле, подходит для dev/stage)"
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

variable "boot_disk_type" {
  description = "Тип загрузочного диска"
  type        = string
  default     = "network-hdd"
}

variable "data_disk_size" {
  description = "Размер подключаемого (secondary) диска, ГБ"
  type        = number
}

variable "data_disk_type" {
  description = "Тип подключаемого диска"
  type        = string
  default     = "network-ssd"
}

variable "subnet_id" {
  description = "ID подсети, к которой подключается ВМ"
  type        = string
}

variable "assign_public_ip" {
  description = "Назначить публичный IP (NAT)"
  type        = bool
  default     = false
}

variable "ssh_user" {
  description = "Имя пользователя для SSH-доступа"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key" {
  description = "Содержимое публичного SSH-ключа"
  type        = string
}

variable "labels" {
  description = "Метки ресурсов (например, окружение)"
  type        = map(string)
  default     = {}
}
