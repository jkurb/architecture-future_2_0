# Целевая архитектура «Будущее 2.0» — C4-модель (горизонт 3 года)

## Контекст и принципы

**Текущее состояние** (см. [data-flows.png](../data-flows.png)): все потоки замкнуты на связку DWH (SQL Server 2008) + ESB (Apache Camel). DWH содержит бизнес-логику под финтех и ИИ, PowerBuilder-интерфейс пишет медицинские данные напрямую в DWH, BI построен поверх DWH с большим числом кастомизаций. Это единая точка отказа, узкое место производительности (отчёты — часами) и главный ограничитель time-to-market.

**Целевое состояние** — слабосвязанная событийная платформа в облаке:

1. **Домены как продукты.** Четыре бизнес-домена (медицина, финтех, ИИ, корпоративный центр) плюс подключаемые новые (фарма, производитель электроники) развиваются независимо, в отдельных облачных средах.
2. **Интеграция через события.** Домены обмениваются событиями через брокер с каталогом схем и DLQ; синхронные вызовы на критическом пути исключены к 36-му месяцу.
3. **Данные — по модели Data Mesh на общей платформе.** Каждый домен владеет своими данными и публикует их как продукт: с владельцем, контрактом и SLA. Инфраструктура при этом одна на всех — lakehouse, витрины, портал, каталог. Отдельный аналитический стек в каждом домене компании не по силам: не хватит data-инженеров, каждый защищённый контур пришлось бы аттестовывать отдельно, а единые KPI развалились бы на «две правды» (риск А4). Когда доменные команды дорастут, витрины можно вынести в домены — общими останутся хранилище, каталог, семантический слой и контракты.
4. **Медицинские данные не покидают защищённый контур.** ЭМК, истории болезни и результаты исследований не попадают в аналитический контур — в витрину данных идут только операционные и финансовые показатели и обезличенные агрегаты (например, количество посещений).
5. **Легаси — только мосты.** DWH и Camel сохраняются до 36-го месяца исключительно как «мосты совместимости» за антикоррупционным слоем, затем выводятся.

## Уровень 1–2. Контейнерная диаграмма целевого ландшафта

```plantuml
@startuml target-landscape
!include <c4/C4_Container.puml>

LAYOUT_TOP_DOWN()
HIDE_STEREOTYPE()
SHOW_PERSON_PORTRAIT()

skinparam linetype polyline
skinparam nodesep 55
skinparam ranksep 75
skinparam defaultTextAlignment center

title Будущее 2.0 — целевой ландшафт, уровень контейнеров (36 мес.)

Person(operator, "Оператор / врач клиники", "Пациентский поток, приём")
Person(client, "Клиент", "Пациент и клиент банка")
Person(analyst, "Бизнес-пользователь", "Отчёты и срезы в пределах своего доступа")

System_Ext(pharma, "Фарма-партнёры", "Заказы, склад, поставки")
System_Ext(devicemaker, "Производитель медоборудования", "IoT-телеметрия оборудования")
System_Ext(regulators, "Регуляторы", "ЦБ РФ, Росздравнадзор")

System_Boundary(med, "Медицинский домен — защищённый контур") {
    Container(clinic_portal, "Клинический портал", "Web SPA, BFF — Java / Spring Boot", "Рабочее место оператора и врача. Замена PowerBuilder")
    Container(patient_flow, "Сервисы пациентского потока", "Java / Spring Boot", "Запись, расписание, маршрутизация. Публикуют события")
    ContainerDb(emr, "ЭМК-система", "PostgreSQL", "Медкарты, истории болезни, исследования. В аналитику не передаются")
}

System_Boundary(fin, "Финтех-домен — банковский контур") {
    Container(core_banking, "Core banking", "Java / Spring Boot", "Счета, проводки, главная книга")
    Container(payments, "Платёжные сервисы", "Java / Spring Boot", "Платежи, эквайринг, переводы")
    Container(fin_calc, "Финансовые расчёты", "Java / Spring Boot", "Биллинг клиник, взаиморасчёты доменов. Пилот событийной модели")
}

System_Boundary(ai, "ИИ-домен") {
    Container(ml_platform, "ML-платформа", "Python / Kubernetes", "Feature store, обучение, реестр моделей")
    Container(inference, "Inference-сервисы", "Python", "Диагностические модели для клиник — внутри медконтура")
}

System_Boundary(evt, "Событийная платформа — ядро интеграции") {
    ContainerQueue(kafka, "Брокер событий", "Managed Kafka", "Доменные топики, DLQ, ретеншн-политики")
    Container(schema_registry, "Каталог схем", "Schema Registry", "Контракты событий, проверка совместимости")
    Container(stream_proc, "Потоковая обработка", "Apache Flink", "Обогащение, агрегация, near-real-time витрины")
}

System_Boundary(dp, "Дата-платформа") {
    ContainerDb(lakehouse, "Lakehouse", "Object Storage + Iceberg", "Слои raw/core/marts; данные доменов как продукты")
    ContainerDb(marts, "Аналитические витрины", "ClickHouse", "Батч- и потоковые витрины для отчётности")
    Container(dataportal, "Портал «Витрина данных»", "Web + semantic layer", "Самообслуживание: отчёты и конструктор, RBAC/RLS")
    Container(catalog, "Каталог данных", "DataHub", "Метаданные, lineage, владельцы, SLA датасетов")
}

System_Boundary(pf, "Платформенные сервисы") {
    Container(apigw, "API Gateway", "Kong", "Внешние API: клиенты, партнёры, регуляторная отчётность")
    Container(idp, "IdP / SSO", "Keycloak, OIDC", "Единая аутентификация, роли и атрибуты доступа")
}

System_Boundary(legacy, "Легаси-мосты — вывод к 36 мес.") {
    Container(acl_layer, "Антикоррупционный слой", "Адаптеры + Debezium", "Транслирует легаси-модели в доменные события и обратно")
    ContainerDb(dwh_legacy, "DWH-мост", "SQL Server 2008", "Остаточная логика на время миграции")
    Container(camel_legacy, "ESB-мост", "Apache Camel", "Немигрированные интеграции")
}

' --- Пользовательские потоки ---
Rel_D(operator, clinic_portal, "работает", "HTTPS")
Rel_D(client, apigw, "запись, платежи, ЛК", "HTTPS")
Rel_D(analyst, dataportal, "строит отчёты", "HTTPS")

' --- Медицинский домен ---
Rel_D(clinic_portal, patient_flow, "команды", "gRPC")
Rel_D(clinic_portal, emr, "чтение и запись ЭМК", "REST API")
Rel_D(patient_flow, kafka, "события визитов и записей", "async, Avro")
Rel_R(emr, inference, "данные для диагностики", "внутри защищённого контура")

' --- Финтех-домен ---
Rel_D(core_banking, kafka, "события проводок", "async, Avro")
Rel_D(payments, kafka, "события платежей", "async, Avro")
Rel_D(fin_calc, kafka, "публикация и подписка", "async, Avro")

' --- Событийная платформа ---
Rel_R(kafka, schema_registry, "валидация схем при публикации", "HTTP")
Rel_D(kafka, stream_proc, "потоки событий", "Kafka protocol")
Rel_D(stream_proc, marts, "NRT-агрегаты", "exactly-once sink")
Rel_D(stream_proc, lakehouse, "приземление событий", "Iceberg commit")

' --- Дата-платформа ---
Rel_U(dataportal, marts, "запросы", "SQL")
Rel_R(dataportal, catalog, "поиск и права датасетов", "REST")
Rel_D(dataportal, idp, "AuthN / AuthZ", "OIDC")
Rel_D(ml_platform, lakehouse, "обезличенные фичи", "S3 / Iceberg")

' --- Внешние участники ---
Rel_D(pharma, apigw, "заказы, поставки", "REST + события")
Rel_D(devicemaker, kafka, "телеметрия оборудования", "MQTT-шлюз")
Rel_D(apigw, regulators, "обязательная отчётность", "защищённые каналы")

' --- Маршрутизация API Gateway в домены ---
Rel_U(apigw, patient_flow, "запись на приём, ЛК пациента", "REST")
Rel_U(apigw, payments, "платёжные операции клиентов", "REST")

' --- Легаси-мосты ---
Rel_D(kafka, acl_layer, "события для немигрированных потребителей", "async, Avro")
Rel_D(acl_layer, dwh_legacy, "CDC-захват и обратная запись", "Debezium / JDBC")
Rel_D(acl_layer, camel_legacy, "адаптация маршрутов", "JMS / HTTP")
Rel_U(acl_layer, kafka, "легаси-данные как события", "async, Avro")

' --- Layout hints ---
Lay_R(operator, client)
Lay_R(client, analyst)
Lay_D(client, med)
Lay_D(analyst, fin)
Lay_R(clinic_portal, core_banking)
Lay_D(kafka, lakehouse)
Lay_D(marts, apigw)
Lay_R(apigw, idp)
Lay_R(pf, legacy)

@enduml
```

### Как меняются ключевые системы

| Сейчас | Целевое состояние | Способ перехода |
|---|---|---|
| PowerBuilder-интерфейс → DWH | Клинический портал (Web) + сервисы пациентского потока; медданные — в ЭМК-системе, а не в DWH | Strangler fig: экраны переводятся постепенно, PowerBuilder гасится к 18 мес. |
| DWH SQL Server 2008 с бизнес-логикой | Логика — в доменных сервисах; аналитика — lakehouse + витрины; DWH остаётся мостом | Инвентаризация логики, перенос по доменам, CDC через антикоррупционный слой |
| Power BI с кастомизациями поверх DWH | Портал «Витрина данных»: semantic layer, конструктор, доступ по ролям | Приоритетные отчёты переносятся первыми; Power BI читает витрины на переходный период |
| ESB Camel — синхронный хаб | Событийная платформа (Kafka + Schema Registry + DLQ); Camel — мост для интеграций | Новые интеграции — только через события; маршруты Camel мигрируют по мере вывода потребителей |
| ИИ-сервисы получают медданные через ESB | Inference внутри медконтура рядом с ЭМК; ML-платформа обучается на обезличенных данных lakehouse | Перенос inference в защищённый контур на 6–18 мес. |
| Новые направления (фарма, электроника) — нет | Подключение через API Gateway и события без доработки ядра | Контракт-first: схемы событий в Schema Registry |

## Уровень 3. Компонентная диаграмма: портал «Витрина данных»

Ключевой контейнер первой задачи бизнеса — портал самообслуживания.

```plantuml
@startuml dataportal-components
!include <c4/C4_Component.puml>

LAYOUT_TOP_DOWN()
HIDE_STEREOTYPE()
SHOW_PERSON_PORTRAIT()

skinparam linetype polyline
skinparam nodesep 55
skinparam ranksep 75
skinparam defaultTextAlignment center

title Портал «Витрина данных» — уровень компонентов

Person(analyst, "Бизнес-пользователь", "Отчёты в пределах своего уровня доступа")

Container_Boundary(portal, "Портал «Витрина данных»") {
    Component(ui, "Web-приложение", "SPA, TypeScript / React", "Каталог отчётов, конструктор срезов, подписки")
    Component(bff, "BFF / API", "Java / Spring Boot", "Единая точка входа UI, агрегация вызовов")
    Component(access, "Сервис доступа", "RBAC + ABAC, RLS", "Права на датасеты, строки и колонки; маскирование ПДн")
    Component(builder, "Конструктор отчётов", "", "Сборка отчёта из метрик, сохранение и шаринг")
    Component(semantic, "Семантический слой", "Metrics store", "Единые определения KPI для всех доменов")
    Component(queryeng, "Федеративный движок запросов", "Trino", "SQL к витринам и lakehouse без копирования данных")
    Component(scheduler, "Планировщик рассылок", "", "Регулярные выгрузки: e-mail, файлы, API")
    Component(audit, "Аудит и usage-аналитика", "", "Кто, что, когда запрашивал; популярность датасетов")
}

Container_Ext(idp, "IdP / SSO", "Keycloak, OIDC", "Аутентификация, роли, атрибуты")
Container_Ext(catalog, "Каталог данных", "DataHub", "Метаданные, lineage, владельцы")
ContainerDb_Ext(marts, "Аналитические витрины", "ClickHouse", "Батч и NRT")
ContainerDb_Ext(lakehouse, "Lakehouse", "Object Storage + Iceberg", "Слои core/marts")

' --- Основной поток: сверху вниз ---
Rel_D(analyst, ui, "работает", "HTTPS")
Rel_D(ui, bff, "вызовы API", "REST / GraphQL")
Rel_R(bff, access, "проверка прав на каждый запрос", "gRPC")
Rel_R(access, idp, "токены, роли, атрибуты", "OIDC")
Rel_D(bff, builder, "создание отчётов")
Rel_D(builder, semantic, "метрики и измерения")
Rel_D(semantic, queryeng, "генерация SQL")
Rel_D(queryeng, marts, "запросы к витринам", "SQL")
Rel_D(queryeng, lakehouse, "федеративные запросы", "SQL")
Rel_L(bff, catalog, "поиск датасетов, описания", "REST")
Rel_R(scheduler, semantic, "выполнение по расписанию")
Rel_R(bff, audit, "журналирование действий", "async")

' --- Layout hints ---
Lay_D(ui, bff)
Lay_D(bff, builder)
Lay_D(builder, semantic)
Lay_D(semantic, queryeng)
Lay_R(marts, lakehouse)
Lay_L(scheduler, semantic)

@enduml
```

**Ключевые решения компонентного уровня:**

- **Семантический слой** — единственный источник определений метрик: устраняет «две правды», когда доменные отчёты расходятся с консолидированными KPI головного офиса.
- **Сервис доступа** объединяет RBAC (роль в домене) и ABAC/RLS (атрибуты: домен, регион, уровень конфиденциальности строк) — требование «отчёт по любым срезам в пределах своего уровня доступа». Маскирование ПДн — на уровне колонок.
- **Федеративный движок** позволяет добавлять новые доменные витрины без изменения портала — масштабирование «вне зависимости от количества бизнес-направлений».
- Медицинские карты и исследования в контуре портала отсутствуют по построению: они не покидают медицинский домен.

## Уровень 3. Компонентная диаграмма: событийная платформа

Ядро трансформации — контейнер, через который идёт вся междоменная интеграция.

```plantuml
@startuml event-platform-components
!include <c4/C4_Component.puml>

LAYOUT_TOP_DOWN()
HIDE_STEREOTYPE()
SHOW_PERSON_PORTRAIT()

skinparam linetype polyline
skinparam nodesep 55
skinparam ranksep 75
skinparam defaultTextAlignment center

title Событийная платформа — уровень компонентов

Container_Ext(producers, "Доменные сервисы-продюсеры", "", "Пациентский поток, платежи, расчёты, IoT-шлюз")
ContainerDb_Ext(dwh, "DWH-мост", "SQL Server 2008", "Легаси — источник CDC")

Container_Boundary(ep, "Событийная платформа") {
    ComponentQueue(topics, "Доменные топики", "Kafka", "Раздельные неймспейсы: med.*, fin.*, ai.*, corp.*, iot.*")
    Component(registry, "Schema Registry", "Avro / Protobuf", "Контракты contract-first; запрет ломающих изменений")
    ComponentQueue(dlq, "DLQ и репроцессинг", "Kafka topics + оператор", "Изоляция «ядовитых» сообщений, повторная обработка")
    Component(cdc, "CDC-коннекторы", "Debezium", "Захват изменений из легаси DWH — мост на миграцию")
    Component(flink, "Потоковые задания", "Flink", "Обогащение, дедупликация, оконные агрегаты")
    Component(sinks, "Sink-коннекторы", "Kafka Connect", "Доставка в витрины и lakehouse exactly-once")
    Component(monitoring, "Мониторинг платформы", "Prometheus + Grafana", "Lag потребителей, throughput, SLO потоков")
}

Container_Ext(consumers, "Потребители", "", "Доменные сервисы, витрины, ML-платформа")
ContainerDb_Ext(storage, "Витрины / Lakehouse", "ClickHouse / Iceberg", "Аналитическое хранение")

' --- Входные потоки ---
Rel_D(producers, topics, "публикация событий", "async, Avro")
Rel_R(dwh, cdc, "захват изменений", "Debezium, CDC")
Rel_R(cdc, topics, "легаси-изменения как события", "async, Avro")

' --- Внутри платформы ---
Rel_R(topics, registry, "проверка схемы при публикации", "HTTP")
Rel_R(topics, dlq, "необработанные сообщения", "async")
Rel_L(dlq, topics, "репроцессинг после исправления", "async")
Rel_D(topics, flink, "входные потоки", "Kafka protocol")
Rel_U(flink, topics, "производные потоки", "async, Avro")
Rel_L(monitoring, topics, "метрики брокера и лага", "JMX / Prometheus")

' --- Выходные потоки ---
Rel_D(topics, consumers, "подписка", "consumer groups")
Rel_D(topics, sinks, "доставка в хранилища", "Kafka Connect")
Rel_D(sinks, storage, "exactly-once запись", "JDBC / Iceberg commit")

' --- Layout hints ---
Lay_R(producers, dwh)
Lay_D(topics, sinks)
Lay_R(consumers, storage)
Lay_D(registry, dlq)

@enduml
```

**Ключевые решения компонентного уровня:**

- **Contract-first со Schema Registry**: продюсер не может опубликовать событие с несовместимой схемой — контракт проверяется в CI и при публикации. Это условие независимого развития доменов.
- **DLQ с оператором репроцессинга** — единые принципы обработки ошибок (требование пилота первого этапа): сбойное сообщение не блокирует поток и не теряется.
- **CDC вместо доработок DWH**: легаси отдаёт данные без внесения новой логики в SQL Server — выполняется требование «интеграция новых направлений без значительных объёмов бизнес-логики в DWH».
- Near-real-time обеспечивают Flink-агрегаты и sink-коннекторы в ClickHouse — переход от batch-отчётности по мере готовности доменов.

## Соответствие этапам трансформации

| Этап | Что вводится из целевой архитектуры |
|---|---|
| 0–6 мес. — пилот | Kafka + Schema Registry + DLQ; домен «финансовые расчёты» публикует события; MVP витрины по финрасчётам |
| 6–18 мес. — расширение | Антикоррупционный слой (CDC из DWH, адаптеры Camel); потоковые витрины ClickHouse; портал «Витрина данных» v1; клинический портал вместо PowerBuilder |
| 18–36 мес. — целевое состояние | Отказ от синхронных интеграций на критическом пути; доменная аналитика на потоках; вывод DWH 2008 и Camel; подключение фармы и IoT-телеметрии |
