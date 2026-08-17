# 数据模型

## 核心事实表

| 表 | 粒度 | 主键/业务键 | 用途 |
|----|------|-------------|------|
| orders | 一行一笔订单 | `order_id` | 订单状态、下单/送达时间、客户连接 |
| order_items | 一行一个订单商品明细 | `order_id + order_item_id` | 商品 GMV、运费、商品和卖家连接 |
| order_payments | 一行一笔支付记录 | `order_id + payment_sequential` | 支付金额与支付方式结构 |
| order_reviews | 一行一条评价记录 | 不将 `review_id` 视为唯一键 | 客户评分与评论信息 |

## 维度表

| 表 | 连接键 | 作用 |
|----|--------|------|
| customers | `orders.customer_id = customers.customer_id` | 客户州、城市和真实客户标识 |
| products | `order_items.product_id = products.product_id` | 商品品类与商品属性 |
| category_translation | `products.product_category_name` | 英文品类名称 |

`sellers` 和 `geolocation` 不进入本项目的导入和分析范围。若后续使用卖家或地理位置数据，需先补充建表、导入、邮编去重与地理粒度规则。

## 关系与粒度规则

- `orders -> order_items`：一对多。订单数使用去重的 `order_id`，GMV 累加商品明细的 `price`。
- `orders -> order_payments`：一对多。支付表不得直接连接商品明细后对 `price` 求和。
- `orders -> order_reviews`：多数为一对一，但有订单对应多条评价。履约与评分分析前先将评价聚合到一行一订单。
- `customers.customer_id` 是订单级客户连接键；`customer_unique_id` 用于识别跨订单的真实客户。

## 分析范围

地区、品类和履约问题默认使用 `order_status = 'delivered'`。支付金额结构使用支付记录粒度；支付方式与订单金额比较时，先聚合到订单并单列混合支付订单。
