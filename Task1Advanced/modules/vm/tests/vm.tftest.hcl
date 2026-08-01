# Локальные тесты модуля: tofu test (провайдер замокан, облако не требуется)

mock_provider "yandex" {}

variables {
  vm_name          = "vm-test-01"
  zone             = "ru-central1-a"
  cores            = 4
  memory           = 8
  boot_image_id    = "fd80bm0rh4rkepi5ksdi"
  data_disk_size   = 50
  data_disk_type   = "network-ssd"
  subnet_id        = "e9btest0000000000000"
  ssh_user         = "deploy"
  ssh_public_key   = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA test@local"
  assign_public_ip = true

  labels = {
    environment = "test"
  }
}

run "vm_resources_match_inputs" {
  command = plan

  assert {
    condition     = yandex_compute_instance.vm.resources[0].cores == var.cores
    error_message = "Количество ядер ВМ не совпадает с входным параметром cores."
  }

  assert {
    condition     = yandex_compute_instance.vm.resources[0].memory == var.memory
    error_message = "Объём RAM ВМ не совпадает с входным параметром memory."
  }

  assert {
    condition     = yandex_compute_instance.vm.name == var.vm_name
    error_message = "Имя ВМ не совпадает с параметром vm_name."
  }
}

run "data_disk_created_with_requested_size" {
  command = plan

  assert {
    condition     = yandex_compute_disk.data.size == var.data_disk_size
    error_message = "Размер подключаемого диска не совпадает с data_disk_size."
  }

  assert {
    condition     = yandex_compute_disk.data.type == var.data_disk_type
    error_message = "Тип подключаемого диска не совпадает с data_disk_type."
  }

  assert {
    condition     = yandex_compute_disk.data.zone == var.zone
    error_message = "Диск создаётся не в той зоне, что ВМ."
  }
}

run "network_and_ssh_wiring" {
  command = plan

  assert {
    condition     = yandex_compute_instance.vm.network_interface[0].subnet_id == var.subnet_id
    error_message = "ВМ подключена не к той подсети."
  }

  assert {
    condition     = yandex_compute_instance.vm.network_interface[0].nat == true
    error_message = "NAT не включён, хотя assign_public_ip = true."
  }

  assert {
    condition     = yandex_compute_instance.vm.metadata["ssh-keys"] == "deploy:ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA test@local"
    error_message = "SSH-ключ не передан в metadata в формате user:key."
  }
}

run "cores_validation_rejects_too_small" {
  command = plan

  variables {
    cores = 1
  }

  expect_failures = [var.cores]
}
