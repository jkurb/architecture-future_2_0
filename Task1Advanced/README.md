# Task1Advanced — модульная инфраструктура для нескольких сред

Переиспользуемый Terraform-модуль `vm` (Yandex Cloud) и три окружения — `dev`, `stage`, `prod` — с независимыми конфигурациями через `.tfvars`.

## Структура

```
Task1Advanced/
├── modules/
│   └── vm/                 # переиспользуемый модуль
│       ├── main.tf         # ВМ + подключаемый диск + сетевой интерфейс
│       ├── variables.tf    # входные параметры модуля
│       └── outputs.tf      # выходные значения
└── envs/
    ├── dev/                # main.tf, variables.tf, outputs.tf, dev.tfvars
    ├── stage/              # main.tf, variables.tf, outputs.tf, stage.tfvars
    └── prod/               # main.tf, variables.tf, outputs.tf, prod.tfvars
```

## Что делает модуль `vm`

Создаёт:

1. `yandex_compute_disk.data` — подключаемый (secondary) диск для данных;
2. `yandex_compute_instance.vm` — виртуальную машину с загрузочным диском, подключённым data-диском и сетевым интерфейсом в заданной подсети; SSH-ключ передаётся через metadata.

В модуле нет захардкоженных значений окружений: все параметры задаются переменными, состав ресурсов одинаков для любой среды. Каждое окружение имеет собственный state (отдельная рабочая директория) и собственный `.tfvars`.

## Входные параметры модуля

| Параметр | Тип | Обязательный | По умолчанию | Описание |
|---|---|---|---|---|
| `vm_name` | string | да | — | Имя ВМ |
| `zone` | string | да | — | Зона доступности |
| `platform_id` | string | нет | `standard-v3` | Платформа ВМ |
| `cores` | number | да | — | Количество ядер vCPU (≥ 2) |
| `core_fraction` | number | нет | `100` | Гарантированная доля vCPU, % |
| `memory` | number | да | — | Объём RAM, ГБ |
| `preemptible` | bool | нет | `false` | Прерываемая ВМ |
| `boot_image_id` | string | да | — | ID образа загрузочного диска |
| `boot_disk_size` | number | нет | `20` | Размер загрузочного диска, ГБ |
| `boot_disk_type` | string | нет | `network-hdd` | Тип загрузочного диска |
| `data_disk_size` | number | да | — | Размер подключаемого диска, ГБ |
| `data_disk_type` | string | нет | `network-ssd` | Тип подключаемого диска |
| `subnet_id` | string | да | — | ID подсети |
| `assign_public_ip` | bool | нет | `false` | Публичный IP (NAT) |
| `ssh_user` | string | нет | `ubuntu` | Пользователь для SSH |
| `ssh_public_key` | string | да | — | Содержимое публичного SSH-ключа |
| `labels` | map(string) | нет | `{}` | Метки ресурсов |

## Выходные значения модуля

| Output | Описание |
|---|---|
| `vm_id` | ID виртуальной машины |
| `vm_name` | Имя виртуальной машины |
| `internal_ip` | Внутренний IP-адрес |
| `external_ip` | Публичный IP-адрес (`null`, если NAT отключён) |
| `data_disk_id` | ID подключаемого диска |
| `fqdn` | FQDN виртуальной машины |

## Конфигурации окружений

| Параметр | dev | stage | prod |
|---|---|---|---|
| Ядра / доля vCPU | 2 / 20% | 4 / 100% | 8 / 100% |
| RAM, ГБ | 2 | 8 | 16 |
| Прерываемая ВМ | да | нет | нет |
| Data-диск | 30 ГБ, network-hdd | 100 ГБ, network-ssd | 500 ГБ, network-ssd-nonreplicated |
| Публичный IP | да | нет | нет |
| Зона | ru-central1-a | ru-central1-b | ru-central1-d |

## Как запустить

Предварительно: аутентификация в Yandex Cloud (например, `export YC_TOKEN=$(yc iam create-token)`), в `.tfvars` подставлены реальные `cloud_id`, `folder_id`, `subnet_id` и путь к SSH-ключу.

### dev

```bash
cd envs/dev
terraform init
terraform plan  -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

### stage

```bash
cd envs/stage
terraform init
terraform plan  -var-file=stage.tfvars
terraform apply -var-file=stage.tfvars
```

### prod

```bash
cd envs/prod
terraform init
terraform plan  -var-file=prod.tfvars
terraform apply -var-file=prod.tfvars
```

Удаление окружения: `terraform destroy -var-file=<env>.tfvars` из соответствующей директории.

## Локальная проверка (без доступа к облаку)

```bash
# 1. Форматирование
terraform fmt -recursive -check

# 2. Синтаксис и согласованность ссылок (для каждого окружения)
cd envs/dev && terraform init -backend=false && terraform validate

# 3. Тесты модуля с мок-провайдером (Terraform >= 1.7 / OpenTofu)
cd modules/vm && terraform init -backend=false && terraform test
```

Тесты в [modules/vm/tests/vm.tftest.hcl](modules/vm/tests/vm.tftest.hcl) проверяют без создания реальных ресурсов: соответствие ядер/RAM/имени входным параметрам, размер/тип/зону подключаемого диска, привязку к подсети и NAT, формат SSH-ключа в metadata, срабатывание валидации `cores`. Полная проверка `terraform plan / apply` требует аутентификации в Yandex Cloud и реальных ID в `.tfvars`.

## Принятые решения и компромиссы

- **Отдельные директории окружений вместо workspaces.** Изоляция state и невозможность применить не тот `.tfvars` к не тому окружению. Компромисс: дублирование обвязки (`main.tf`, `variables.tf`) в трёх директориях; при росте числа сред целесообразно перейти на Terragrunt или workspaces с backend-разделением.
- **SSH-ключ передаётся содержимым (`ssh_public_key`) в модуль, а путь к файлу (`ssh_public_key_path`) — параметр окружения.** Модуль не зависит от файловой системы вызывающей стороны.
- **Data-диск создаётся отдельным ресурсом с `auto_delete = false`** — данные переживают пересоздание ВМ.
- **Backend не задан (local state).** Для командной работы в prod следует настроить удалённый backend (S3-совместимый + lock).
