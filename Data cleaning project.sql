-- Data Cleaning
USE world_layoffs;
SELECT * FROM layoffs;

-- 1. Remove duplicates
-- 2. Standardize the data
-- 3. Handle missing values
-- 4. Remove any columns


-- This creates a table having the columns same as layoffs but all are empty
CREATE TABLE layoffs_staging
LIKE layoffs;

SELECT * FROM layoffs_staging;
-- This copies all the data from the table into this
INSERT layoffs_staging
SELECT *
FROM layoffs;

-- Now we are partitioning by all the columns so that if there is a duplicate column they will be grouped and listed and will be having row number as 1,2,... while the unique rows will only have row num as 1, thus row_num>1 out of this selection will give us the duplicate rows.
WITH duplicate_cte AS
(
SELECT *, ROW_NUMBER() OVER(PARTITION BY company, location, industry, total_laid_off,  percentage_laid_off, `date`, stage, country, funds_raised_millions) AS row_num
FROM layoffs_staging
)
SELECT * FROM duplicate_cte
WHERE row_num > 1;

-- Now in order to delete the duplicates we are creating a copy of the layoffs_staging
-- click on layoffs_staging -> copy to clipboard -> CREATE statement -> paste it here and add an extra column `row_num`
-- this creates an empty table having the same columns 
CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

SELECT * FROM layoffs_staging2;

-- Now we will insert the partitioned data of the cte in here
INSERT INTO layoffs_staging2
SELECT *, ROW_NUMBER() OVER(PARTITION BY company, location, industry, total_laid_off,  percentage_laid_off, `date`, stage, country, funds_raised_millions) AS row_num
FROM layoffs_staging;

SELECT * FROM layoffs_staging2
WHERE row_num>1;

-- Deleting the duplicate rows
DELETE FROM layoffs_staging2
WHERE row_num>1;

-- Standardizing data
SELECT company, TRIM(company)
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET company = TRIM(company);

-- some industry names like 'crypto' are present in different forms like 'crypto currency', 'cryptocurrency' so we need to standardize them to 'Crypto'
SELECT DISTINCT industry
FROM layoffs_staging2
ORDER BY 1;

SELECT *
FROM layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging2
SET industry = "Crypto"
WHERE industry LIKE 'Crypto%';

SELECT DISTINCT country
FROM layoffs_staging2
ORDER BY 1;

-- Found a . at the end of united states so fixed it
SELECT country
FROM layoffs_staging2
WHERE country LIKE "United States%";

UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE "United States%";

-- Converting date column from type string to date
SELECT `date`,
str_to_date(`date`, '%m/%d/%Y')
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET `date` = str_to_date(`date`, '%m/%d/%Y');
-- But still we see in the schema that the column type is in text now we need to alter
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;

-- Handling missing values
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL;

SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

-- In the industry we are seeing many are null, so we took an example company where the industry is null, so a same company will be of a same industry so we can fill them
SELECT *
FROM layoffs_staging2
WHERE industry IS NULL
OR industry = '';

SELECT *
FROM layoffs_staging2
WHERE company = 'Airbnb';

-- Perform a self-join on layoffs_staging2 using company and location as join keys.
-- The goal is to identify records (t1) with NULL or empty industry values,
-- and find matching records (t2) that have the same company and location
-- but a valid industry value, which can be used for data imputation.
SELECT *
FROM layoffs_staging2 t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
    AND t1.location = t2.location
WHERE (t1.industry IS NULL OR t1.industry = '')
AND (t2.industry IS NOT NULL AND t2.industry <> '');

-- We are having issue due to the blank data so lets turn them to Null
SET SQL_SAFE_UPDATES = 0;
UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

-- Now see
SELECT *
FROM layoffs_staging2 t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
    AND t1.location = t2.location
WHERE (t1.industry IS NULL)
AND (t2.industry IS NOT NULL);

-- Lets fill the Null industries
UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2
	ON t1.company = t2.company
    AND t1.location = t2.location
SET t1.industry = t2.industry
WHERE (t1.industry IS NULL) AND (t2.industry IS NOT NULL);

-- Now lets check if there are null industries or not
SELECT *
FROM layoffs_staging2
WHERE industry IS NULL
OR industry = '';

-- There are too many rows having these two things null so it becomes totally unwanted so we delete those rows
SELECT * 
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

DELETE FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;

-- Lets get rid off the row_num column
ALTER TABLE layoffs_staging2
DROP COLUMN row_num;



-- Exploratory Data Analysis
WITH Rolling_total AS
(
SELECT SUBSTRING(`date`, 1,7) AS `Month`, SUM(total_laid_off) AS total_off
FROM layoffs_staging2
WHERE SUBSTRING(`date`, 1,7) IS NOT NULL
GROUP BY `Month`
ORDER BY 1 ASC
)
SELECT `Month`, total_off, SUM(total_off) OVER(ORDER BY `Month`) AS rolling_total
FROM Rolling_total;

SELECT company, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;

WITH Company_Year (company, years, total_laid_off) AS
(
SELECT company, YEAR(`date`), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(`date`)
),
Company_Year_Rank AS
(
SELECT *, DENSE_RANK() OVER (PARTITION BY years ORDER BY total_laid_off DESC) AS Ranking
FROM Company_Year
WHERE years IS NOT NULL
)
SELECT * FROM Company_Year_Rank
WHERE Ranking <= 5;

