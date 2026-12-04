
Olist E-Commerce Sales & Operations SQL Analysis

In this project, real order, product, customer, and payment data from the Brazilian e-commerce platform Olist were analyzed in MySQL to extract actionable insights into sales and operational performance. The analysis addresses key business questions including top-revenue products and categories, month-over-month revenue growth rates, state-level seller rankings, customer retention segments, and delivery lead times. Multi-table `JOIN`s, Common Table Expressions (`CTE`), and window functions (`ROW_NUMBER`, `LAG`) were utilized to build a scalable and structured SQL analysis pipeline.

## Tools & Techniques Used
- **Database:** MySQL 8.0 / DBeaver Community
- **Dataset:** [Brazilian E-Commerce Public Dataset by Olist (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- **SQL Techniques:** Multi-Table `JOIN`s, `CTE (WITH)`, Window Functions (`ROW_NUMBER()`, `LAG()`, `SUM() OVER()`), Conditional Logic (`CASE WHEN`), Date & Time Functions (`DATE_FORMAT`, `DATEDIFF`)

## Repository Structure
- `olist_sales_analysis.sql`: Commented SQL queries answering 12 distinct business and operational questions.

<img width="1288" height="747" alt="Ekran görüntüsü 2026-12-04 232149" src="https://github.com/user-attachments/assets/9f5e87a7-6c51-4ec6-84a3-7bee23d75888" />
<img width="1287" height="746" alt="Ekran görüntüsü 2026-12-04 232211" src="https://github.com/user-attachments/assets/f70c1ae3-6f4a-479f-8874-70bb8974f63f" />
<img width="1285" height="716" alt="Ekran görüntüsü 2026-12-04 232224" src="https://github.com/user-attachments/assets/611a77bc-d57c-4610-8970-038254006722" />
