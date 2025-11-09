# OTUS Data Engineering Project - Обработка больших данных в Yandex Cloud

## 📊 Обзор проекта

Успешное развертывание Spark-кластера в Yandex Cloud и обработка **1.88 миллиарда строк** транзакционных данных через полный ETL пайплайн.

### 🎯 Ключевые результаты
- **Обработано данных**: 1 879 791 585 строк
- **Исходный объем**: ~120 GB транзакционных данных
- **Формат хранения**: Parquet + Snappy compression
- **Эффективность**: ~50% экономия места за счет компрессии

## 🏗️ Архитектура решения
Public S3 (source) → Yandex Object Storage → Spark Cluster → Cleaned Data → Yandex Object Storage


### Конфигурация кластера
| Компонент | Конфигурация | Ресурсы |
|-----------|--------------|---------|
| **Master Node** | s3-c2-m8 | 2 vCPU, 8GB RAM, 40GB SSD |
| **Data Nodes** | 3 × s3-c4-m16 | 12 vCPU, 48GB RAM, 384GB SSD |
| **Всего** | - | **14 vCPU, 56GB RAM, 424GB Storage** |

## 📁 Структура данных

### Исходные данные
- **Источник**: Публичный S3 бакет `s3://otus-mlops-source-data/`
- **Формат**: CSV с разделителем `|`
- **Схема**: Транзакционные данные финансовых операций

### Колонки dataset:
- `transaction_id` - идентификатор транзакции
- `tx_datetime` - дата и время транзакции  
- `customer_id` - идентификатор клиента
- `terminal_id` - идентификатор терминала
- `tx_amount` - сумма транзакции
- `tx_time_seconds` - время в секундах
- `tx_time_days` - время в днях
- `tx_fraud` - флаг мошенничества
- `tx_fraud_scenario` - сценарий мошенничества

## 🔧 Процесс обработки

### 1. Развертывание инфраструктуры (Terraform)
```hcl
# Создание VPC сети, NAT gateway, security groups
# Настройка Dataproc кластера с 1 master и 3 worker нодами
# Создание Object Storage бакета

# Из публичного S3 в Yandex Object Storage
s3cmd sync s3://otus-mlops-source-data/ s3://otus-bucket-bel0vv1982-7f315346/

# Из Object Storage в HDFS
hadoop distcp s3a://otus-bucket-bel0vv1982-7f315346/ /user/ubuntu/source-data/

# Анализ и очистка данных
Выполненные операции:

- Автоматическое определение формата данных (разделитель |)

-  Анализ пропущенных значений

-  Удаление полных дубликатов

-  Заполнение пропущенных значений (медианой для числовых, 'unknown' для строковых)

-  Нормализация строковых данных (trim, lower case)

-  Валидация типов данных

# 4. Сохранение результатов
Формат: Parquet с Snappy компрессией

Локации:

HDFS: /user/ubuntu/cleaned-data-debug/

S3: s3://otus-bucket-bel0vv1982-7f315346/cleaned-data/

# Публичный доступ к данным

## URL для доступа к обработанным данным:

https://otus-bucket-bel0vv1982-7f315346.storage.yandexcloud.net

# Доступные endpoints:

## Основные данные: /cleaned-data/ - очищенные данные в Parquet формате

## Исходные данные: / - исходные CSV файлы

# Скрипт обработки данных
## Основной скрипт анализа (data_quality_analysis.py)

# Запуск пайплайна

spark-submit --master yarn --deploy-mode client \
  data_quality_analysis.py \
  /user/ubuntu/source-data/ \
  /user/ubuntu/cleaned-data/ \
  s3a://otus-bucket-bel0vv1982-7f315346/cleaned-data/
 
# Метрики качества

До обработки:
❌ Дубликаты присутствовали

❌ Пропущенные значения обнаружены

❌ Несогласованные форматы данных

После обработки:
✅ Дубликаты удалены

✅ Пропущенные значения обработаны

✅ Данные нормализованы

✅ Типы данных валидированы