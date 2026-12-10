# HoopsLake — архітектурна модель C4

Лабораторна робота № 8 з дисципліни «Проєктування інформаційних систем».
Виконав: Якимчук Олексій Володимирович, група ОІ-32.

HoopsLake — B2B-система телеметрії НБА. Вона:
- щодобово завантажує дані матчів з NBA API в Lakehouse (Bronze/Silver/Gold);
- обчислює очікувані очки (xPoints);
- будує теплові карти кидків;
- сповіщає скаутів через SendGrid.

## Структура репозиторію

| Шлях | Вміст |
|---|---|
| `workspace.dsl` | Повна модель Structurizr DSL: контекст, контейнери, компоненти HoopsLake API, динамічна діаграма UC-13, розгортання Production |
| `docs/adr/` | Архітектурні рішення ADR-01…ADR-04 |
| `diagrams/` | Експортовані PNG-діаграми |

## Подання (views)

| Ключ | Діаграма | Файл |
|---|---|---|
| `Context` | Системний контекст | `diagrams/01-context.png` |
| `Containers` | Контейнери | `diagrams/02-containers.png` |
| `Components` | Компоненти HoopsLake API | `diagrams/03-components.png` |
| `UC13` | Динамічна діаграма UC-13 | `diagrams/04-dynamic-uc13.png` |
| `Deployment` | Розгортання, Production | `diagrams/05-deployment.png` |

## Як переглянути діаграми

### Варіант 1: у браузері, без встановлення
1. Відкрийте https://playground.structurizr.com.
2. Вставте вміст `workspace.dsl` замість прикладу та натисніть **Render**.
3. Оберіть подання у списку й експортуйте PNG кнопкою експорту.

### Варіант 2: Structurizr local (Docker)
```bash
docker pull structurizr/structurizr
docker run -it --rm -p 8080:8080 -v "$PWD":/usr/local/structurizr structurizr/structurizr local
```
Після запуску відкрийте http://localhost:8080.

## Архітектурні рішення
- [ADR-01](docs/adr/0001-architectural-style.md): клієнт-сервер із модульним монолітом API та окремим пакетним конвеєром даних.
- [ADR-02](docs/adr/0002-two-data-stores.md): два сховища даних — MySQL і Lakehouse на Delta Lake.
- [ADR-03](docs/adr/0003-ports-and-adapters.md): шари з портами й адаптерами всередині HoopsLake API.
- [ADR-04](docs/adr/0004-idempotent-pipeline.md): ідемпотентний конвеєр.
