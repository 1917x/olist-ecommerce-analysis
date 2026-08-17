# 产品与品类核验预期

在 Navicat 导入 `products` 和 `category_translation` 后，执行
`08_product_category_quality.sql`，将结果与以下只读基线对照：

- products：32,951 行
- category_translation：71 行
- products 缺失 `product_category_name`：610 行
- 非空葡萄牙语品类中，未找到英文翻译的品类数：2
- order_items 到 products 的孤儿记录：0
- 各项负数检查：0

说明：产品表原始字段名中的 `lenght` 是数据集拼写错误；目标表统一改为
`length`。缺失或未翻译的品类不删除，在业务分析中统一映射为 `Unknown`。

若行数、孤儿记录或负数检查不符合预期，先停止后续地区与品类分析，将结果
截图或复制给 Codex。
