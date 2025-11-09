#!/usr/bin/env python3
"""
Комплексный скрипт для анализа качества данных и их очистки
Автоматически определяет проблемы и выполняет очистку
"""

from pyspark.sql import SparkSession
from pyspark.sql.functions import *
from pyspark.sql.types import *
import sys

class DataQualityAnalyzer:
    def __init__(self):
        self.spark = SparkSession.builder \
            .appName("DataQualityAnalysis") \
            .config("spark.sql.adaptive.enabled", "true") \
            .config("spark.sql.adaptive.coalescePartitions.enabled", "true") \
            .getOrCreate()
        
        self.spark.sparkContext.setLogLevel("WARN")

    def load_data(self, input_path):
        """Загрузка данных из HDFS с правильным разделителем"""
        print(f"Загрузка данных из: {input_path}")
        
        # Данные используют разделитель | вместо запятой
        df = self.spark.read \
            .option("header", "true") \
            .option("inferSchema", "true") \
            .option("sep", "|") \
            .csv(input_path)
        
        print(f"Загружено {df.count()} строк, {len(df.columns)} колонок")
        return df

    def analyze_data_quality(self, df):
        """Комплексный анализ качества данных"""
        print("=" * 80)
        print("АНАЛИЗ КАЧЕСТВА ДАННЫХ")
        print("=" * 80)
        
        results = {}
        total_rows = df.count()
        
        # 1. Анализ пропущенных значений
        print("1. АНАЛИЗ ПРОПУЩЕННЫХ ЗНАЧЕНИЙ:")
        missing_analysis = []
        
        for col_name in df.columns:
            null_count = df.filter(col(col_name).isNull()).count()
            empty_count = df.filter((col(col_name) == "") | (col(col_name) == " ")).count() 
            total_missing = null_count + empty_count
            missing_percentage = (total_missing / total_rows) * 100
            
            missing_analysis.append({
                'column': col_name,
                'null_count': null_count,
                'empty_count': empty_count,
                'total_missing': total_missing,
                'missing_percentage': missing_percentage
            })
            
            if total_missing > 0:
                print(f"   {col_name}: {total_missing} пропущенных ({missing_percentage:.2f}%)")
        
        results['missing_values'] = missing_analysis
        
        # 2. Анализ дубликатов
        print("\n2. АНАЛИЗ ДУБЛИКАТОВ:")
        duplicate_count = df.count() - df.distinct().count()
        print(f"   Полных дубликатов: {duplicate_count} строк")
        results['duplicates'] = duplicate_count
        
        # 3. Анализ типов данных
        print("\n3. АНАЛИЗ ТИПОВ ДАННЫХ:")
        numeric_cols = [col for col, dtype in df.dtypes if dtype in ['int', 'bigint', 'double', 'float']]
        string_cols = [col for col, dtype in df.dtypes if dtype == 'string']
        
        print(f"   Числовые колонки: {len(numeric_cols)}")
        print(f"   Строковые колонки: {len(string_cols)}")
        
        # Статистика для числовых колонок
        if numeric_cols:
            print("\n   СТАТИСТИКА ДЛЯ ЧИСЛОВЫХ КОЛОНОК:")
            df.select(numeric_cols).describe().show()
        
        return results

    def clean_data(self, df, quality_results):
        """Очистка данных на основе анализа"""
        print("\n" + "=" * 80)
        print("ОЧИСТКА ДАННЫХ")
        print("=" + 80)
        
        original_count = df.count()
        cleaned_df = df
        
        # 1. Удаление полных дубликатов
        print("1. Удаление дубликатов...")
        cleaned_df = cleaned_df.dropDuplicates()
        print(f"   Удалено {original_count - cleaned_df.count()} дубликатов")
        
        # 2. Обработка пропущенных значений
        print("2. Обработка пропущенных значений...")
        for col_info in quality_results['missing_values']:
            col_name = col_info['column']
            missing_pct = col_info['missing_percentage']
            
            if missing_pct > 0:
                col_type = next(dtype for col, dtype in cleaned_df.dtypes if col == col_name)
                if col_type == 'string':
                    cleaned_df = cleaned_df.fillna({col_name: 'unknown'})
                    print(f"   Заполнение '{col_name}' значением 'unknown'")
                elif col_type in ['int', 'bigint', 'double', 'float']:
                    median_val = cleaned_df.approxQuantile(col_name, [0.5], 0.01)[0]
                    cleaned_df = cleaned_df.fillna({col_name: median_val})
                    print(f"   Заполнение '{col_name}' медианой: {median_val}")
        
        # 3. Нормализация строковых данных
        print("3. Нормализация строковых данных...")
        string_columns = [col for col, dtype in cleaned_df.dtypes if dtype == 'string']
        for col_name in string_columns:
            cleaned_df = cleaned_df.withColumn(col_name, trim(lower(col(col_name))))
        
        final_count = cleaned_df.count()
        print(f"\nРЕЗУЛЬТАТ ОЧИСТКИ:")
        print(f"   Исходное количество строк: {original_count:,}")
        print(f"   После очистки: {final_count:,}")
        print(f"   Удалено строк: {original_count - final_count:,}")
        
        return cleaned_df

    def save_cleaned_data(self, df, output_path, s3_path):
        """Сохранение очищенных данных в HDFS и S3"""
        print(f"\nСохранение очищенных данных...")
        
        # Сохранение в HDFS (Parquet)
        df.write \
          .mode("overwrite") \
          .option("compression", "snappy") \
          .parquet(output_path)
        print(f"✅ Данные сохранены в HDFS: {output_path}")
        
        # Сохранение в S3
        df.write \
          .mode("overwrite") \
          .option("compression", "snappy") \
          .parquet(s3_path)
        print(f"✅ Данные сохранены в S3: {s3_path}")

    def run_pipeline(self, input_path, output_path, s3_path):
        """Запуск полного пайплайна анализа и очистки"""
        try:
            # Загрузка данных
            df = self.load_data(input_path)
            
            # Анализ качества
            quality_results = self.analyze_data_quality(df)
            
            # Очистка данных
            cleaned_df = self.clean_data(df, quality_results)
            
            # Сохранение результатов
            self.save_cleaned_data(cleaned_df, output_path, s3_path)
            
            print("\n" + "=" * 80)
            print("ПАЙПЛАЙН УСПЕШНО ЗАВЕРШЕН!")
            print("=" * 80)
            
        except Exception as e:
            print(f"ОШИБКА: {str(e)}")
            raise

def main():
    if len(sys.argv) != 4:
        print("Использование: python data_quality_analysis.py <input_path> <output_path> <s3_path>")
        print("Пример: python data_quality_analysis.py /user/ubuntu/source-data/ /user/ubuntu/cleaned-data/ s3a://bucket/cleaned-data/")
        sys.exit(1)
    
    input_path = sys.argv[1]
    output_path = sys.argv[2]
    s3_path = sys.argv[3]
    
    analyzer = DataQualityAnalyzer()
    analyzer.run_pipeline(input_path, output_path, s3_path)

if __name__ == "__main__":
    main()