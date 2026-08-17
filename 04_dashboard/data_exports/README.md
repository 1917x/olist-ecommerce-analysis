# Power BI 本地数据导出

本目录保存从 MySQL 查询导出的本地 CSV 快照，不提交到 GitHub。

## 导出文件

- `dashboard_order_fact.csv`：一行一笔已完成订单，负责订单级 KPI、履约和评价。
- `dashboard_item_fact.csv`：一行一条已完成订单商品明细，负责品类和商品级指标。

## 当前快照

- 当前 Power BI 使用的 `dashboard_order_fact.csv` 生成于 2026-08-13，含 `delivery_time_quartile` 字段。
- `dashboard_order_fact_before_quartile.csv` 与 `dashboard_order_fact_previous.csv` 为字段扩展前的本地历史快照，不作为当前 PBIX 数据源，也不进入公开发布材料。

## 生成方式

1. 在 Navicat 执行 `02_sql/02_analysis/08_dashboard_order_fact.sql`，导出结果为 `dashboard_order_fact.csv`。
2. 执行 `02_sql/02_analysis/09_dashboard_item_fact.sql`，导出结果为 `dashboard_item_fact.csv`。
3. 导出时保留列名，编码使用 UTF-8，记录导出日期和筛选条件。

## 预期行数

- `dashboard_order_fact.csv`：96,478 行
- `dashboard_item_fact.csv`：110,197 行

Power BI 中将订单表的 `order_id` 作为一端，商品表的 `order_id` 作为多端，关系方向保持订单表到商品表的单向过滤。
