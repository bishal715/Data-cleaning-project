# Layoffs Data Cleaning & Analysis in MySQL

## 📋 Project Overview

This project involves a comprehensive data cleaning and exploratory data analysis (EDA) of a layoffs dataset from Kaggle. The primary goal is to transform the raw, messy data into a clean, structured, and reliable format suitable for analysis. The entire process is performed using MySQL, showcasing a variety of data manipulation and analysis techniques.

* **Dataset:** [Layoffs 2022 Dataset on Kaggle](https://www.kaggle.com/datasets/swaptr/layoffs-2022)
* **Tool:** MySQL

---

## 🧹 Data Cleaning Pipeline

To ensure the integrity of the original data, a staging table (`layoffs_staging2`) was created to perform all cleaning operations. The process followed these key steps:

### 1. Remove Duplicates
Identical rows can skew analysis and create inaccuracies. Duplicates were identified and removed using a robust method:
* A Common Table Expression (CTE) with the `ROW_NUMBER()` window function was used to assign a unique row number to each record, partitioned by all columns.
* Any row with `row_num` greater than 1 was considered a duplicate.
* These duplicates were then systematically deleted from the staging table.

### 2. Standardize Data
Consistency is key for accurate grouping and filtering. Several columns required standardization:
* **Company Names:** Whitespace was removed from company names using the `TRIM()` function.
* **Industry:** Similar industry names (e.g., 'Crypto', 'Crypto Currency', 'Cryptocurrency') were consolidated into a single category, 'Crypto'.
* **Country:** A specific data entry error ('United States.') was corrected by removing the trailing period.
* **Date Format:** The `date` column, originally a text type, was converted to the standard `DATE` data type using `STR_TO_DATE()` for proper chronological sorting and analysis.

### 3. Handle NULL or Blank Values
Missing data can hinder analysis. It was handled in two ways:
* **Imputation for `industry`:** Many records were missing an `industry` value. Since a company operates in the same industry, a self-join was performed on the `layoffs_staging2` table. This allowed populating `NULL` industry values with the correct industry from other records of the same company.
* **Deletion of Unusable Records:** Rows where both `total_laid_off` and `percentage_laid_off` were `NULL` were deemed not useful for the analysis and were deleted. These records lacked the core information this dataset is about.

### 4. Remove Unnecessary Columns
The temporary `row_num` column, which was instrumental in the deduplication process, was dropped from the final cleaned table to keep the schema tidy.

---

## 📊 Exploratory Data Analysis (EDA)

After cleaning, the data was analyzed to uncover insights. The key questions explored were:

### 1. What is the trend of layoffs over time?
A query was written to calculate the monthly sum of layoffs and a **rolling total** to visualize the cumulative trend of layoffs. This helps in understanding the magnitude and momentum of job cuts over the months.

### 2. Which companies laid off the most people?
A simple `GROUP BY` query was used to find the total number of layoffs for each company, identifying the companies with the highest overall numbers.

### 3. Which companies were the top 5 for layoffs in each year?
A more advanced query using CTEs and the `DENSE_RANK()` window function was developed. This query ranks companies by their total layoffs within each year, filtering to show only the top 5 for every year present in the dataset. This provides a year-by-year view of the hardest-hit companies.

---

## 🚀 How to Use

To replicate this project, follow these steps:

1.  **Download the Data:** Get the `layoffs.csv` file from the [Kaggle dataset page](https://www.kaggle.com/datasets/swaptr/layoffs-2022).
2.  **Create a Database:** Create a new database in your MySQL instance (e.g., `world_layoffs`).
3.  **Import Data:** Import the `layoffs.csv` file into a table named `layoffs` within your new database.
4.  **Run the Script:** Execute the provided `.sql` file in your MySQL client. The script will create the staging tables, perform all the cleaning steps, and run the final EDA queries.
