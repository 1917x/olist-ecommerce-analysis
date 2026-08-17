# SQL 分析目录

- `00_schema/`：建表、字段类型和索引。
- `01_quality/`：行数、主键、重复、空值、连接完整性校验。
- `02_analysis/`：三个业务问题的主查询。
- `03_validation/`：独立重算、分母核对和多表连接防重复验证。

当前质量增量：`04_payment_order_summary.sql` 输出订单级明细，`05_payment_order_summary_aggregate.sql` 输出便于阅读的支付结构汇总。

SQL 文件应按执行顺序编号，并在文件头写明粒度、输入表和输出指标。

公开复现时，先执行 `00_schema/01_create_database.sql`、`02_create_core_tables.sql`、`04_create_product_category_tables.sql` 和 `05_create_order_reviews_table.sql`，再按根目录 `REPRODUCIBILITY.md` 导入七个原始 CSV。`03_load_core_data.sql` 保留为本机历史辅助脚本，因包含本地路径不进入公开仓库。
