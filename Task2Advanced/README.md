# Task2Advanced — CI/CD и удалённое хранение состояния

Инфраструктура из Task1 (модуль `vm`, окружения dev/stage/prod) с удалённым state в S3-совместимом хранилище (Yandex Object Storage / MinIO / AWS S3) и pipeline GitHub Actions: `init → plan → apply` с ручным одобрением.

## Структура

```
Task2Advanced/
├── modules/vm/                  # модуль (ВМ + диск + сеть) и unit-тесты
├── envs/{dev,stage,prod}/       # main.tf, backend.hcl, <env>.tfvars, variables.tf, outputs.tf
└── ci/terraform-task2.yml       # копия pipeline для ревью
.github/workflows/terraform-task2.yml   # рабочий pipeline (обязательный путь GitHub)
```

## Удалённый state

В `main.tf` — пустой блок `backend "s3" {}`; параметры в `backend.hcl` окружения:

- `bucket = future20-tfstate`, `key = task2/<env>/terraform.tfstate` — свой state на окружение;
- `use_lockfile = true` — блокировка от параллельных apply (Terraform ≥ 1.10);
- `use_path_style`, `skip_*` — совместимость с не-AWS S3; для MinIO меняется только `endpoints.s3`.

Креды backend — только через env `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`.

### Подготовка (однократно)

Предварительная подготовка требует создать сервисный аккаунт, от имени которого работают CI и Terraform; static key — доступ к бакету state по S3 API; авторизованный ключ — аутентификация провайдера `yandex`; бакет с версионированием — само хранилище state с возможностью отката.

```bash
yc iam service-account create --name sa-terraform
FOLDER_ID=$(yc config get folder-id)
for role in storage.editor compute.editor vpc.user; do
  yc resource-manager folder add-access-binding "$FOLDER_ID" --role "$role" --service-account-name sa-terraform
done
yc iam access-key create --service-account-name sa-terraform          # static key → секреты TFSTATE_*
yc iam key create --service-account-name sa-terraform --output sa-key.json   # → секрет YC_SA_KEY_JSON
yc storage bucket create --name future20-tfstate
yc storage bucket update --name future20-tfstate --versioning versioning-enabled
```

### Локальный запуск

```bash
export AWS_ACCESS_KEY_ID=... AWS_SECRET_ACCESS_KEY=...
export YC_TOKEN=$(yc iam create-token)
export TF_VAR_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"

cd envs/dev
terraform init -backend-config=backend.hcl
terraform plan  -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
```

## Pipeline

| Триггер | Что выполняется |
|---|---|
| `pull_request` в `Task2Advanced/**` | `checks`: fmt, validate всех сред (без backend), `terraform test` модуля на мок-провайдере |
| Кнопка **Run workflow** (выбор среды и действия `plan`/`apply`/`destroy`) | `checks` → `plan` → `apply` (после одобрения) |

**`plan`**: init с `backend.hcl` → `terraform plan -var-file=<env>.tfvars -out=tfplan` (`-destroy` для удаления) → план печатается в Summary, бинарный `tfplan` сохраняется артефактом.

**`apply`**: привязан к GitHub Environment (`dev`/`stage`/`prod`) с required reviewers — стоит до нажатия **Review deployments → Approve**. Применяется ровно одобренный план: `terraform apply tfplan`, без var-file (переменные вшиты в план).

Гонки исключены дважды: `concurrency.group` на окружение + lock-файл в бакете.

### Секреты (Settings → Secrets → Actions)

| Секрет | Содержимое |
|---|---|
| `TFSTATE_ACCESS_KEY` / `TFSTATE_SECRET_KEY` | static key сервисного аккаунта — доступ к бакету state |
| `YC_SA_KEY_JSON` | JSON-ключ сервисного аккаунта — аутентификация провайдера `yandex` |
| `SSH_PUBLIC_KEY` | публичный SSH-ключ (`TF_VAR_ssh_public_key`); в tfvars не хранится, иначе var-file перекрыл бы секрет |

Одобрение: Settings → Environments → `dev`/`stage`/`prod` → Required reviewers (для prod — плюс ограничение на ветку `main`).

## Компромиссы

- Модуль скопирован из Task1 для самодостаточности директории; в реальном проекте — registry или git-source с тегом.
- Один бакет на все среды (разные `key`); при жёсткой изоляции prod — отдельный бакет и сервисный аккаунт.
- Lock-файл требует условной записи (Object Storage и свежий MinIO поддерживают); альтернатива в AWS — DynamoDB, в Yandex Cloud — YDB (`dynamodb_endpoint`).
- GitHub Actions выбран по месту размещения репозитория; эквивалент одобрения в GitLab CI — `when: manual`, в Jenkins — `input`.
