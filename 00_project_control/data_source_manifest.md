# 数据来源清单

## 来源

- 数据集：Brazilian E-Commerce Public Dataset by Olist
- 来源链接：https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- 本仓库不包含、也不重新分发原始 CSV。复现者应从上述来源自行下载，并遵守其页面显示的使用条款。
- 本项目使用的七个文件、导入映射和执行顺序见根目录 `REPRODUCIBILITY.md`。

## 已盘点规模

| 文件 | 数据行数（不含表头） |
|------|----------------------|
| orders | 99,441 |
| order_items | 112,650 |
| customers | 99,441 |
| order_payments | 103,886 |
| order_reviews | 99,224 |
| products | 32,951 |
| category_translation | 71 |

本项目未使用 sellers 和 geolocation 文件；它们不属于本次公开分析流程。

## 数据使用原则

- 原始数据不提交版本库。
- `order_reviews` 的评论字段可能含换行，必须用 CSV 解析器读取，不能按物理文本行数统计记录数。
- 任何导出结果都标注生成 SQL、生成日期和筛选条件。
- 原项目结果仅作为待验证参考，不能默认视为正确结果。
