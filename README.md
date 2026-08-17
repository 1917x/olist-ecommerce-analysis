# Olist 电商经营与履约诊断

基于 2016-2018 年 Olist 巴西电商公开数据的可复现数据分析项目。项目以 MySQL 8.0+ 完成数据建模、质量校验和分析，以 Power BI 呈现经营、地区与品类结构，以及履约评价诊断。

## 项目问题

1. 已完成订单的交易规模集中在哪些客户州，规模主要来自订单量还是客单价？
2. 品类价格、运费和地区品类结构呈现哪些差异？
3. 配送时效与客户评价之间是否存在跨州稳定的历史关联？

## 核心结果

- 在 96,478 笔已完成订单中，商品 GMV 为 13,221,498.11（仅商品 `price`，不含运费）。前十州贡献 87.90% 的商品 GMV；SP 的订单占比为 41.98%，GMV 占比为 38.33%。
- 品类 GMV 的集中度低于地区集中度。`office_furniture` 与 `luggage_accessories` 在稳定样本中同时具有较高的平均单件运费和运费/GMV。
- 在评价和配送日期完整的 95,824 笔订单中，准时/提前与逾期订单的平均评分为 4.29 / 2.27，低分率为 9.23% / 62.36%。该结果为历史结构性关联，不构成因果证明。

完整口径、结果解释和限制见 [分析报告](05_docs/analysis_report.md)。

## 看板预览

![经营概览](04_dashboard/screenshots/01_business_overview.png)

![地区与品类结构](04_dashboard/screenshots/02_region_category_structure.png)

![履约与评价](04_dashboard/screenshots/03_fulfillment_review.png)

## 复现方式

项目不包含原始数据、Power BI `.pbix` 文件或本地 CSV 导出。请先阅读 [复现说明](REPRODUCIBILITY.md)，下载数据、建立 MySQL 表、执行质量校验与分析 SQL；Power BI 的字段与度量值见 [看板设计](04_dashboard/dashboard_plan.md) 和 [DAX 度量值](04_dashboard/powerbi_measures.md)。

## 目录

- `00_project_control/`：项目范围、数据来源与指标定义。
- `01_data/`：本地数据目录说明，原始数据不提交。
- `02_sql/`：数据库建表、质量校验、业务分析与看板导出 SQL。
- `04_dashboard/`：看板设计、DAX 度量值和最终截图。
- `05_docs/`：数据模型、质量基线、正式报告和局限性。

## 分析边界

- 经营、地区、品类与履约主线均限定 `order_status = 'delivered'`。
- GMV 为商品 `price` 之和；运费单独统计；支付金额不替代或校验 GMV。
- 多条评价先聚合为订单平均评分；缺失或未映射品类保留为 `Unknown`。
- 数据仅覆盖 2016-2018 年。履约、运费和评价结论仅描述历史关联，不能直接推断运营动作的因果效果。

## 数据与许可

数据来源为 [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)。本仓库不重新分发数据；使用数据前请自行阅读并遵守数据源页面显示的使用条款。仓库中的 SQL、文档和项目材料采用 [MIT License](LICENSE)。
