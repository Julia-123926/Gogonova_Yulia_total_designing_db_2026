-- FOOD-108. Финансовый отчёт

CREATE OR REPLACE VIEW ygogonova_food.how_much_money AS
WITH RECURSIVE

-- Суммы заказов по месяцам
orders_by_month AS (
    SELECT date_trunc('month', order_timestamp)::date AS month_date,
           sum(order_amount) AS sum_no_commission,
           sum(total_amount) AS sum_with_commission
    FROM ygogonova_food."order"
    WHERE status = 'доставлен'
    GROUP BY month_date
),

-- Последовательность месяцев
months AS (
    SELECT min(month_date) AS month_date
    FROM orders_by_month
    HAVING count(*) > 0

    UNION ALL

    SELECT (month_date + interval '1 month')::date
    FROM months
    WHERE month_date < (
        SELECT max(month_date)
        FROM orders_by_month
    )
),

-- Выплаты курьерам по месяцам
salary AS (
    SELECT make_date(year, month, 1) AS month_date,
           sum(amount) AS courier_pay
    FROM ygogonova_food.courier_pay
    GROUP BY month_date
),

-- Доходы и расходы
finance AS (
    SELECT m.month_date,
           coalesce(o.sum_no_commission, 0) AS sum_no_commission,
           coalesce(o.sum_with_commission, 0) AS sum_with_commission,
           coalesce(o.sum_with_commission, 0)
               - coalesce(o.sum_no_commission, 0) AS commission,
           coalesce(s.courier_pay, 0) AS courier_pay
    FROM months m
    LEFT JOIN orders_by_month o
        ON m.month_date = o.month_date
    LEFT JOIN salary s
        ON m.month_date = s.month_date
)

SELECT to_char(month_date, 'YYYY-MM') AS year_month,
       sum_no_commission,
       sum_with_commission,
       commission,
       lag(commission) OVER (ORDER BY month_date) AS prev_commission,
       commission - lag(commission) OVER (ORDER BY month_date)
           AS commission_diff,
       courier_pay,
       commission - courier_pay AS net_profit
FROM finance
ORDER BY month_date;