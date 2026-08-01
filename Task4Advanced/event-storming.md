# Event Storming «Будущего 2.0»

Нотация классического Event Storming: **оранжевый** — доменное событие (свершившийся факт, прошедшее время), **голубой** — команда, **жёлтый** — агрегат, **сиреневый** — политика/автоматика («когда X — сделай Y»), **розовый** — внешняя система, **зелёный** — read model (витрина). Время течёт слева направо.

Смоделированы два сквозных потока, покрывающих все ключевые домены; полный каталог событий с контрактами — в [events.md](events.md).

## Поток 1. Путь пациента: от записи до оплаты и витрины

```plantuml
@startuml es-patient-journey
left to right direction
skinparam defaultTextAlignment center
skinparam rectangle {
    FontSize 12
}

title Event Storming — путь пациента (домены: медицина, ИИ, финтех, аналитика)

actor "Пациент" as patient
actor "Оператор / врач" as doctor

rectangle "Записаться\nна приём" as cmd_book #87CEEB
rectangle "Запись на приём\n(агрегат)" as agg_appt #FFEB3B
rectangle "Пациент записан\nна приём" as ev_booked #FFA500
rectangle "Зарегистрирован\nновый пациент" as ev_registered #FFA500
rectangle "Политика:\nновый клиент → завести\nпрофиль в «Профиле клиента»" as pol_party #D1B3FF

rectangle "Начать визит" as cmd_visit #87CEEB
rectangle "Визит\n(агрегат)" as agg_visit #FFEB3B
rectangle "Визит начат" as ev_vstart #FFA500

rectangle "Назначить\nисследование" as cmd_study #87CEEB
rectangle "Назначение\n(агрегат, ЭМК)" as agg_order #FFEB3B
rectangle "Исследование\nназначено" as ev_ordered #FFA500
rectangle "Политика:\nназначение → запрос\nк ИИ-диагностике" as pol_ai #D1B3FF
rectangle "ИИ-inference\n(защищённый контур)" as ext_ai #FFC0CB
rectangle "Пройдено\nисследование ИИ" as ev_ai #FFA500

rectangle "Завершить визит" as cmd_done #87CEEB
rectangle "Визит завершён" as ev_vdone #FFA500

rectangle "Политика:\nвизит завершён →\nвыставить счёт" as pol_bill #D1B3FF
rectangle "Счёт\n(агрегат)" as agg_invoice #FFEB3B
rectangle "Счёт выставлен" as ev_invoice #FFA500

rectangle "Оплатить" as cmd_pay #87CEEB
rectangle "Платёж\n(агрегат)" as agg_payment #FFEB3B
rectangle "Платёж\nподтверждён" as ev_paid #FFA500
rectangle "Политика:\nплатёж → проводки" as pol_ledger #D1B3FF
rectangle "Проводка\nвыполнена" as ev_posted #FFA500

rectangle "Витрина выручки клиник\n(near-real-time)" as rm_revenue #90EE90
rectangle "Витрина загрузки врачей" as rm_load #90EE90

patient --> cmd_book
cmd_book --> agg_appt
agg_appt --> ev_booked
agg_appt --> ev_registered : первый визит
ev_registered --> pol_party
doctor --> cmd_visit
ev_booked --> cmd_visit : день приёма
cmd_visit --> agg_visit
agg_visit --> ev_vstart
doctor --> cmd_study
cmd_study --> agg_order
agg_order --> ev_ordered
ev_ordered --> pol_ai
pol_ai --> ext_ai
ext_ai --> ev_ai
doctor --> cmd_done
cmd_done --> agg_visit
agg_visit --> ev_vdone
ev_vdone --> pol_bill
pol_bill --> agg_invoice
agg_invoice --> ev_invoice
ev_invoice --> cmd_pay : пациент оплачивает
cmd_pay --> agg_payment
agg_payment --> ev_paid
ev_paid --> pol_ledger
pol_ledger --> ev_posted
ev_vdone --> rm_load
ev_paid --> rm_revenue

@enduml
```

**Источники и подписчики потока 1:** события `Пациент записан`, `Визит начат/завершён` публикует BC «Пациентский поток»; подписчики — «Расчёты экосистемы» (биллинг), «Профиль клиента» (регистрация), аналитика (витрины). `Пройдено исследование ИИ` публикует BC «Диагностический вывод»; подписчики — «Клиническая документация» (внутри контура) и аналитика (только факт и метаданные, без результата). `Счёт выставлен` → «Платежи»; `Платёж подтверждён` → «Счета и проводки», «Расчёты экосистемы», аналитика.

## Поток 2. Кредитный конвейер: от заявки до выдачи

```plantuml
@startuml es-lending
left to right direction
skinparam defaultTextAlignment center
skinparam rectangle {
    FontSize 12
}

title Event Storming — кредитный конвейер (домены: финтех, ИИ, корпоративный)

actor "Клиент банка" as client

rectangle "Подать заявку\nна кредит" as cmd_apply #87CEEB
rectangle "Кредитная заявка\n(агрегат)" as agg_app #FFEB3B
rectangle "Заявка подана" as ev_applied #FFA500

rectangle "Политика:\nзаявка → запрос профиля\nи согласий клиента" as pol_kyc #D1B3FF
rectangle "Профиль клиента\n(BC, corp)" as ext_party #FFC0CB
rectangle "Согласие\nподтверждено" as ev_consent #FFA500

rectangle "Политика:\nданные собраны →\nскоринг" as pol_scoring #D1B3FF
rectangle "Скоринг-модель\n(ИИ-домен)" as ext_scoring #FFC0CB
rectangle "Скоринг\nрассчитан" as ev_scored #FFA500

rectangle "Одобрить кредит" as cmd_approve #87CEEB
rectangle "Кредитный договор\n(агрегат)" as agg_loan #FFEB3B
rectangle "Создан кредитный\nдоговор" as ev_contract #FFA500

rectangle "Выдать кредит" as cmd_disburse #87CEEB
rectangle "Кредит выдан" as ev_disbursed #FFA500
rectangle "Политика:\nвыдача → проводки\nи график платежей" as pol_post #D1B3FF
rectangle "Проводка\nвыполнена" as ev_posted2 #FFA500

rectangle "Витрина кредитного\nпортфеля (для ЦБ и офиса)" as rm_portfolio #90EE90

client --> cmd_apply
cmd_apply --> agg_app
agg_app --> ev_applied
ev_applied --> pol_kyc
pol_kyc --> ext_party
ext_party --> ev_consent
ev_consent --> pol_scoring
pol_scoring --> ext_scoring
ext_scoring --> ev_scored
ev_scored --> cmd_approve : андеррайтер\nили автоправило
cmd_approve --> agg_loan
agg_loan --> ev_contract
cmd_disburse --> agg_loan
ev_contract --> cmd_disburse
agg_loan --> ev_disbursed
ev_disbursed --> pol_post
pol_post --> ev_posted2
ev_contract --> rm_portfolio
ev_disbursed --> rm_portfolio

@enduml
```

**Источники и подписчики потока 2:** `Заявка подана`, `Создан кредитный договор`, `Кредит выдан` публикует BC «Кредитование»; подписчики — «Счета и проводки» (открытие ссудного счёта, проводки), «Профиль клиента» (история продуктов), аналитика (портфель, регуляторная отчётность). `Скоринг рассчитан` публикует ИИ-домен; подписчик — «Кредитование». Скоринг использует **финансовую** историю и события экосистемы; медицинские данные в скоринге запрещены (граница контекстов + классификация схем).

## Наблюдения из шторминга (hot spots)

1. **Согласия клиента — сквозная зависимость**: и ИИ-диагностика, и скоринг, и аналитика упираются в BC «Профиль клиента» (событие `Согласие подтверждено/отозвано`). Выделение согласий в мастер-контекст — прямое следствие шторминга.
2. **Биллинг слушает медицину, но не наоборот** — подтверждение однонаправленной связи Published Language: финтех не вызывает медицину синхронно нигде на критическом пути.
3. **Единственная синхронная связь на критическом пути** — «Назначение → ИИ-inference» внутри защищённого контура (врач ждёт заключение). Она намеренно не событийная: латентность важнее развязки, данные не покидают контур.
4. **Проводки — всегда реакция на событие** (`Платёж подтверждён`, `Кредит выдан`), а не прямой вызов ядра банка из других контекстов — ядро изолировано политиками.
