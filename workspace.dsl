workspace "HoopsLake" "Модель C4 B2B-системи телеметрії НБА HoopsLake (ЛР № 8, Якимчук О. В., ОІ-32)" {

  !impliedRelationships false

  model {

    // Особи - основні актори ЛР № 6
    clubUser = person "Користувач клубу" "Аналітик, скаут або генеральний менеджер клубу: будує теплові карти, працює зі звітами, дашбордом і порогами сповіщень"
    clubAdmin = person "Адміністратор клубу" "Запрошує співробітників клубу, призначає ролі, переглядає журнал аудиту"
    dataEngineer = person "Інженер даних" "Налаштовує розклад конвеєра даних, стежить за його станом і перезапускає завантаження"

    // Зовнішні системи - другорядні актори ЛР № 6
    entra = softwareSystem "Microsoft Entra ID" "Підтверджує особу співробітників клубу (SSO)" "External"
    nbaApi = softwareSystem "NBA API" "Надає дані матчів і кидків НБА" "External"
    sendGrid = softwareSystem "SendGrid" "Доставляє email-сповіщення скаутам і запрошення новим користувачам" "External"

    hoopslake = softwareSystem "HoopsLake" "Збирає й очищує дані матчів НБА, обчислює xPoints, будує теплові карти кидків і сповіщає скаутів" {

      web = container "Веб-застосунок" "Інтерфейс для всіх ролей: теплові карти, звіти, дашборд, пороги, облікові записи, стан конвеєра" "TypeScript, React (SPA), MSAL.js" "Browser"

      api = container "HoopsLake API" "Логіка прецедентів UC-02…UC-12, UC-14, автентифікація й ізоляція даних клубів" "C#, ASP.NET Core 8" {
        group "Шар представлення" {
          authFilter = component "Фільтр автентифікації" "Перевіряє токен Entra ID, роль і клуб користувача (UC-01, усі запити)" "ASP.NET Core middleware, Microsoft.Identity.Web"
          analyticsEp = component "Ендпоінти аналітики" "Теплові карти, звіти, експорт, дашборд (UC-02…UC-08, UC-10)" "ASP.NET Core controllers"
          adminEp = component "Ендпоінти адміністрування" "Облікові записи й журнал аудиту (UC-11, UC-12)" "ASP.NET Core controllers"
          opsEp = component "Ендпоінти скаутингу й моніторингу" "Пороги сповіщень і стан конвеєра (UC-09, UC-14)" "ASP.NET Core controllers"
        }
        group "Шар застосунку й домену" {
          heatMapMgmt = component "Керування тепловими картами" "Відбір кидків з xPoints, фільтри, агрегація за гексагонами, накладання карт (UC-03…UC-05)" "C#-модуль"
          reportMgmt = component "Керування звітами" "Збереження й відкриття звітів, аудит експорту, дашборд ефективності (UC-06…UC-08, UC-10)" "C#-модуль"
          accountMgmt = component "Керування обліковими записами" "Запрошення, зміна ролі, блокування, журнал аудиту (UC-11, UC-12)" "C#-модуль"
          opsMgmt = component "Керування порогами й моніторинг" "Пороги скаутів і статуси запусків конвеєра (UC-09, UC-14)" "C#-модуль"
        }
        group "Шар інфраструктури" {
          lakeRepo = component "Репозиторії Lakehouse" "Реалізують IGameRepository і читання статусів конвеєра через SQL Warehouse (патерн Repository)" "C#, Databricks SQL Statement API"
          mysqlRepo = component "Репозиторії MySQL" "Реалізують IUserRepository, IAuditLog, IThresholdRepository і репозиторій звітів (патерн Repository)" "C#, EF Core, Pomelo MySQL"
          sendGridAdapter = component "Адаптер SendGrid" "Реалізує INotificationSender: надсилає запрошення (патерн Adapter)" "C#, SendGrid SDK"
        }
      }

      pipeline = container "Конвеєр даних" "Щодобове завантаження, очищення, обчислення xPoints, перевірка точності, сповіщення скаутів (UC-13)" "Python, PySpark, Databricks Workflows"

      lakehouse = container "Lakehouse hoopslake" "Bronze: raw_payload; Silver: season, team, player, game, player_game, shot; Gold: shot_xpoints, v_shot_xpoints, model_version; службова: pipeline_run" "Delta Lake, Azure Data Lake Storage Gen2" "Database"

      opsDb = container "Операційна БД hoopslake" "club, app_user, saved_report, saved_report_player, scout_threshold, scout_alert, audit_log" "Azure Database for MySQL 8.0" "Database"
    }

    // Рівень 1 - системний контекст (без технологій)
    clubUser -> hoopslake "Будує теплові карти, зберігає й експортує звіти, задає пороги сповіщень"
    clubAdmin -> hoopslake "Керує обліковими записами співробітників клубу"
    dataEngineer -> hoopslake "Налаштовує й контролює конвеєр даних"
    hoopslake -> entra "Перевіряє особу користувачів"
    hoopslake -> nbaApi "Запитує дані матчів за минулу добу"
    hoopslake -> sendGrid "Передає сповіщення скаутам і запрошення"
    sendGrid -> clubUser "Доставляє email-сповіщення й запрошення"

    // Рівень 2 - контейнери
    clubUser -> web "Будує карти, працює зі звітами, дашбордом і порогами" "HTTPS"
    clubAdmin -> web "Запрошує користувачів, змінює ролі, переглядає аудит" "HTTPS"
    dataEngineer -> web "Переглядає стан конвеєра" "HTTPS"
    dataEngineer -> pipeline "Налаштовує розклад, перезапускає завантаження" "HTTPS (Databricks Workflows UI)"
    web -> entra "Перенаправляє користувача на вхід" "OIDC/HTTPS"
    web -> api "Викликає API з токеном доступу" "JSON/HTTPS"
    api -> entra "Отримує ключі перевірки токенів" "OIDC/HTTPS (JWKS)"
    api -> opsDb "Читає й записує облікові записи, звіти, пороги, аудит" "SQL/TCP (TLS)"
    api -> lakehouse "Читає кидки з xPoints, агрегати й статуси запусків" "SQL/HTTPS (Databricks SQL Warehouse)"
    api -> sendGrid "Надсилає запрошення новим користувачам" "JSON/HTTPS"
    pipeline -> nbaApi "Запитує дані матчів за минулу добу" "JSON/HTTPS"
    pipeline -> lakehouse "Записує Bronze, Silver, Gold і статуси запусків" "Delta Lake/ABFS (HTTPS)"
    pipeline -> opsDb "Читає пороги скаутів, зберігає сповіщення" "JDBC/TCP (TLS)"
    pipeline -> sendGrid "Передає email-сповіщення скаутам" "JSON/HTTPS" "Async"

    // Рівень 3 - компоненти HoopsLake API
    web -> authFilter "Надсилає запити з токеном доступу" "JSON/HTTPS"
    authFilter -> entra "Отримує відкриті ключі" "OIDC/HTTPS (JWKS)"
    authFilter -> mysqlRepo "Читає роль і клуб користувача"
    authFilter -> analyticsEp "Передає запит користувача клубу"
    authFilter -> adminEp "Передає запит адміністратора"
    authFilter -> opsEp "Передає запит скаута чи інженера даних"
    analyticsEp -> heatMapMgmt "Будує теплову карту"
    analyticsEp -> reportMgmt "Зберігає, відкриває й експортує звіти"
    adminEp -> accountMgmt "Викликає"
    opsEp -> opsMgmt "Викликає"
    reportMgmt -> heatMapMgmt "Формує карту збереженого звіту"
    heatMapMgmt -> lakeRepo "Читає опубліковані кидки з xPoints"
    reportMgmt -> lakeRepo "Читає агрегати для дашборду"
    reportMgmt -> mysqlRepo "Зберігає звіти й події експорту"
    accountMgmt -> mysqlRepo "Зберігає облікові записи й події аудиту"
    accountMgmt -> sendGridAdapter "Передає запрошення"
    opsMgmt -> mysqlRepo "Зберігає пороги скаутів"
    opsMgmt -> lakeRepo "Читає статуси запусків"
    lakeRepo -> lakehouse "Виконує SQL-запити до шару Gold" "SQL/HTTPS (Databricks SQL Warehouse)"
    mysqlRepo -> opsDb "Читає й записує дані" "SQL/TCP (TLS)"
    sendGridAdapter -> sendGrid "Надсилає лист" "JSON/HTTPS"

    // Розгортання
    prod = deploymentEnvironment "Production" {
      deploymentNode "Пристрій користувача" "" "ПК або планшет від 1024×768, веб-браузер" {
        webInst = containerInstance web
      }
      deploymentNode "Microsoft Azure" "" "Регіон West Europe" {
        frontDoor = infrastructureNode "Azure Front Door" "TLS, WAF, роздача статичних файлів SPA, маршрутизація /api" "Azure Front Door Standard"
        keyVault = infrastructureNode "Azure Key Vault" "Рядки підключення, ключ SendGrid, токени Databricks" "Azure Key Vault"
        deploymentNode "Azure App Service" "" "Linux, план Premium v3, автомасштабування" "" 2 {
          apiInst = containerInstance api
        }
        deploymentNode "Azure Database for MySQL" "" "Flexible Server, зонально-резервована висока доступність" {
          opsDbInst = containerInstance opsDb
        }
        deploymentNode "Azure Databricks" "" "Робоча область Premium, Unity Catalog" {
          deploymentNode "Jobs compute" "" "Standard_D8s_v3, автомасштабування 2–8 робочих вузлів" {
            pipelineInst = containerInstance pipeline
          }
          sqlWarehouse = infrastructureNode "Serverless SQL Warehouse" "Виконує SQL-запити API до шару Gold" "Databricks SQL"
        }
        deploymentNode "Azure Data Lake Storage Gen2" "" "Standard ZRS, шифрування AES-256" {
          lakehouseInst = containerInstance lakehouse
        }
      }
    }
    webInst -> frontDoor "Завантажує SPA й надсилає запити до API" "HTTPS, порт 443"
    frontDoor -> apiInst "Передає запити до API" "HTTPS"
    apiInst -> sqlWarehouse "Надсилає SQL-запити до шару Gold" "HTTPS (SQL Statement API)"
    sqlWarehouse -> lakehouseInst "Читає Delta-таблиці Gold" "ABFS (HTTPS)"
    apiInst -> keyVault "Читає секрети" "HTTPS, керована ідентичність"
    pipelineInst -> keyVault "Читає секрети" "HTTPS, Databricks secret scope"
  }

  views {
    systemContext hoopslake "Context" "Діаграма системного контексту HoopsLake" {
      include *
      autoLayout lr
    }

    container hoopslake "Containers" "Діаграма контейнерів HoopsLake" {
      include *
      // зв'язок показано на діаграмі контексту
      exclude relationship==sendGrid->clubUser
      autoLayout tb
    }

    component api "Components" "Діаграма компонентів контейнера HoopsLake API" {
      include *
      // зв'язок показано на діаграмі контейнерів
      exclude relationship==web->entra
      autoLayout tb
    }

    dynamic hoopslake "UC13" "Динамічна діаграма UC-13 «Завантажити й обробити дані матчів»" {
      pipeline -> nbaApi "Запитує дані матчів за минулу добу (до 3 повторних спроб)"
      pipeline -> lakehouse "Реєструє запуск і зберігає сирі дані в Bronze"
      pipeline -> lakehouse "Записує очищені матчі й кидки в Silver (MERGE)"
      pipeline -> lakehouse "Обчислює xPoints і за точності від 80 % публікує їх у Gold"
      pipeline -> lakehouse "Фіксує статус Success у pipeline_run"
      pipeline -> opsDb "Читає активні пороги скаутів"
      pipeline -> opsDb "Зберігає сповіщення про перевищений поріг"
      pipeline -> sendGrid "Передає email-сповіщення скауту"
      sendGrid -> clubUser "Доставляє email скауту"
      autoLayout lr
    }

    deployment hoopslake prod "Deployment" "Діаграма розгортання, середовище Production" {
      include *
      // запити браузера проходять через Azure Front Door
      exclude relationship==webInst->apiInst
      // API читає Lakehouse лише через Serverless SQL Warehouse
      exclude relationship==apiInst->lakehouseInst
      autoLayout lr
    }

    styles {
      element "Element" {
        color #ffffff
      }
      element "Person" {
        shape Person
        background #08427b
      }
      element "Software System" {
        background #438dd5
      }
      element "External" {
        background #8b8b8b
      }
      element "Container" {
        background #438dd5
      }
      element "Browser" {
        shape WebBrowser
      }
      element "Database" {
        shape Cylinder
      }
      element "Queue" {
        shape Pipe
      }
      element "Component" {
        background #b7d6f4
        color #000000
      }
      element "Infrastructure Node" {
        background #e5e5e5
        color #000000
      }
      element "Deployment Node" {
        background #ffffff
        color #000000
      }
      relationship "Relationship" {
        style dashed
      }
      relationship "Async" {
        style dotted
      }
    }
  }
}
