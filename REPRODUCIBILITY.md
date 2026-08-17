# 复现说明

本项目不提交 Olist 原始 CSV、Power BI `.pbix` 文件或本地 CSV 导出。以下流程可从公开数据源重新生成 SQL 结果和 Power BI 数据源。

## 运行环境

- MySQL 8.0+。
- 可导入 UTF-8 CSV 的数据库客户端。原项目使用 Navicat；其他客户端需使用等效的 CSV 解析选项。
- Power BI Desktop（仅当需要重建看板时）。

## 下载数据

从 [Olist Kaggle 数据集页面](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) 下载数据，并自行遵守该页面的使用条款。不要将下载后的 CSV 加入 Git 仓库。

本项目使用以下七个文件：

| CSV 文件 | 目标表 |
|---|---|
| `olist_customers_dataset.csv` | `customers` |
| `olist_orders_dataset.csv` | `orders` |
| `olist_order_items_dataset.csv` | `order_items` |
| `olist_order_payments_dataset.csv` | `order_payments` |
| `olist_products_dataset.csv` | `products` |
| `product_category_name_translation.csv` | `category_translation` |
| `olist_order_reviews_dataset.csv` | `order_reviews` |

## 建表与导入

1. 依次执行 `02_sql/00_schema/01_create_database.sql`、`02_sql/00_schema/02_create_core_tables.sql`、`02_sql/00_schema/04_create_product_category_tables.sql` 与 `02_sql/00_schema/05_create_order_reviews_table.sql`。
2. 按上表顺序将七个 CSV 导入对应表。CSV 使用 UTF-8、逗号分隔、双引号文本限定符，首行作为列名。
3. 导入 `orders`、`order_items` 和 `order_reviews` 时，日期采用 `YMD` 顺序、`-` 作为日期分隔符、`:` 作为时间分隔符。
4. `order_reviews` 不导入数据库自动生成的 `review_row_id`。必须开启“处理带引号字段中的换行”或等效选项，不能按物理文本行数导入评论文件。

原项目的本机导入脚本不公开，因为其中含有机器绝对路径；本说明提供了与实际导入一致的可移植步骤。

## 质量校验

依次执行 `02_sql/01_quality/` 中的 SQL。关键预期结果：

- `customers`、`orders`、`order_items`、`order_payments` 的行数分别为 99,441、99,441、112,650、103,886。
- `products` 为 32,951 行，`category_translation` 为 71 行，`order_reviews` 为 99,224 行。
- 已完成订单为 96,478，商品 GMV 为 13,221,498.11，运费为 2,198,275.64。
- `order_items` 到 `orders/products`、`order_reviews` 到 `orders` 的孤儿记录均应为 0。

如结果不一致，应停止后续解读，先确认数据版本、CSV 导入设置和数据库编码。

## 运行分析与重建看板

1. 按编号执行 `02_sql/02_analysis/01` 至 `09`。`08_dashboard_order_fact.sql` 输出订单级快照，`09_dashboard_item_fact.sql` 输出商品明细级快照。
2. 将两个结果集以 UTF-8 CSV 导出并导入 Power BI。建立 `fact_orders[order_id]` 到 `fact_items[order_id]` 的一对多、单向过滤关系。
3. 使用 [看板设计](04_dashboard/dashboard_plan.md) 与 [DAX 度量值](04_dashboard/powerbi_measures.md) 重建三页看板。最终视觉证据见 `04_dashboard/screenshots/`。

分析范围、指标定义与解释边界分别见 [指标口径](00_project_control/metric_definitions.md)、[数据质量基线](05_docs/data_quality_baseline.md) 和 [局限性](05_docs/limitations.md)。
