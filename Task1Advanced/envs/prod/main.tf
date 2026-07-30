terraform {
  required_version = ">= 1.5"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = ">= 0.100"
    }
  }
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}

module "vm" {
  source = "../../modules/vm"

  vm_name          = var.vm_name
  zone             = var.zone
  cores            = var.cores
  core_fraction    = var.core_fraction
  memory           = var.memory
  preemptible      = var.preemptible
  boot_image_id    = var.boot_image_id
  boot_disk_size   = var.boot_disk_size
  data_disk_size   = var.data_disk_size
  data_disk_type   = var.data_disk_type
  subnet_id        = var.subnet_id
  assign_public_ip = var.assign_public_ip
  ssh_user         = var.ssh_user
  ssh_public_key   = file(var.ssh_public_key_path)

  labels = {
    environment = var.environment
    managed-by  = "terraform"
  }
}
