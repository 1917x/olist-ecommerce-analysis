# Power BI 度量值

导入 CSV 后，将表名分别改为 `fact_orders` 和 `fact_items`。

## 订单级度量值

```DAX
Delivered Orders = COUNTROWS(fact_orders)
Product GMV = SUM(fact_orders[order_gmv])
Freight Total = SUM(fact_orders[order_freight])
Average Order GMV = DIVIDE([Product GMV], [Delivered Orders])
Late Orders = CALCULATE(COUNTROWS(fact_orders), fact_orders[is_late] = 1)
Late Rate = DIVIDE([Late Orders], CALCULATE(COUNTROWS(fact_orders), NOT ISBLANK(fact_orders[is_late])))
Reviewed Orders = CALCULATE(COUNTROWS(fact_orders), NOT ISBLANK(fact_orders[average_review_score]))
Average Review Score = AVERAGE(fact_orders[average_review_score])
Low Score Orders = CALCULATE(COUNTROWS(fact_orders), fact_orders[is_low_score] = 1)
Low Score Rate = DIVIDE([Low Score Orders], [Reviewed Orders])
Average Delivery Days = AVERAGE(fact_orders[delivery_days])
```

## 商品与品类度量值

```DAX
Delivered Items = COUNTROWS(fact_items)
Item GMV = SUM(fact_items[item_price])
Item Freight = SUM(fact_items[item_freight])
Average Item Price = AVERAGE(fact_items[item_price])
Average Item Freight = AVERAGE(fact_items[item_freight])
Category Orders = DISTINCTCOUNT(fact_items[order_id])
Freight to GMV = DIVIDE([Item Freight], [Item GMV])
```

订单级度量值不要从 `fact_items` 计算，品类级度量值不要直接替代订单级 GMV。

## 第 3 页履约与评价

第 3 页的分析范围为：`delivery_time_quartile` 非空，即已完成、存在订单平均评分、实际送达日期和预计送达日期完整的订单。该范围为 95,824 笔订单。

```DAX
Fulfillment Analysis Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

On-Time Average Review Score =
CALCULATE(
    AVERAGE(fact_orders[average_review_score]),
    fact_orders[delivery_status_group] = "on_time_or_early",
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Late Average Review Score =
CALCULATE(
    AVERAGE(fact_orders[average_review_score]),
    fact_orders[delivery_status_group] = "late",
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Review Score Gap =
[On-Time Average Review Score] - [Late Average Review Score]

Late Low Score Rate =
DIVIDE(
    CALCULATE(
        COUNTROWS(fact_orders),
        fact_orders[delivery_status_group] = "late",
        fact_orders[is_low_score] = 1,
        NOT ISBLANK(fact_orders[delivery_time_quartile])
    ),
    CALCULATE(
        COUNTROWS(fact_orders),
        fact_orders[delivery_status_group] = "late",
        NOT ISBLANK(fact_orders[delivery_time_quartile])
    )
)

Fulfillment Low Score Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    fact_orders[is_low_score] = 1,
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Fulfillment Non-Low Score Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    fact_orders[is_low_score] = 0,
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Fulfillment Low Score Rate =
DIVIDE(
    [Fulfillment Low Score Orders],
    [Fulfillment Analysis Orders]
)

Fulfillment State Reviewed Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Fulfillment State Late Orders =
CALCULATE(
    COUNTROWS(fact_orders),
    fact_orders[is_late] = 1,
    NOT ISBLANK(fact_orders[delivery_time_quartile])
)

Fulfillment State Late Rate =
DIVIDE(
    [Fulfillment State Late Orders],
    [Fulfillment State Reviewed Orders]
)
```

计算列：

```DAX
Fulfillment Status =
SWITCH(
    fact_orders[delivery_status_group],
    "on_time_or_early", "准时/提前",
    "late", "逾期",
    BLANK()
)

Delivery Time Quartile Label =
SWITCH(
    fact_orders[delivery_time_quartile],
    1, "Q1（最短）",
    2, "Q2",
    3, "Q3",
    4, "Q4（最长）",
    BLANK()
)
```

将 `Delivery Time Quartile Label` 按 `delivery_time_quartile` 排序。州级散点图的 Y 轴使用 `[Average Review Score]`；已在保留的 17 个州中复核，其结果与履约分析人群的州级平均评分最大差异为 0.0002，不影响两位小数展示。
