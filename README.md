<img width="1287" height="771" alt="Ekran görüntüsü 2026-12-04 230707" src="https://github.com/user-attachments/assets/7ca9347f-4df1-4eea-8ab7-91cf8758456b" />
<img width="1292" height="776" alt="Ekran görüntüsü 2026-12-04 230718" src="https://github.com/user-attachments/assets/8c63a007-b442-4fc5-bef6-5629d9a74843" />
<img width="1301" height="747" alt="Ekran görüntüsü 2026-12-04 230733" src="https://github.com/user-attachments/assets/170449cc-bdbf-47f6-9964-510e09c68886" />
# Olist E-Commerce Sales & Operations SQL Analysis

In this project, real order, product, customer, and payment data from the Brazilian e-commerce platform Olist were analyzed in MySQL to extract actionable insights into sales and operational performance. The analysis addresses key business questions including top-revenue products and categories, month-over-month revenue growth rates, state-level seller rankings, customer retention segments, and delivery lead times. Multi-table `JOIN`s, Common Table Expressions (`CTE`), and window functions (`ROW_NUMBER`, `LAG`) were utilized to build a scalable and structured SQL analysis pipeline.

## Tools & Techniques Used
- **Database:** MySQL 8.0 / DBeaver Community
- **Dataset:** [Brazilian E-Commerce Public Dataset by Olist (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- **SQL Techniques:** Multi-Table `JOIN`s, `CTE (WITH)`, Window Functions (`ROW_NUMBER()`, `LAG()`, `SUM() OVER()`), Conditional Logic (`CASE WHEN`), Date & Time Functions (`DATE_FORMAT`, `DATEDIFF`)

## Repository Structure
- `olist_sales_analysis.sql`: Commented SQL queries answering 12 distinct business and operational questions.
