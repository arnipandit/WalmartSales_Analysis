create database Walmart;
use Walmart;

select * from walmart.sales_walmart;

 -- EDA Summary --
DELIMITER $$
create procedure eda_summary()
begin
    -- Dataset Overview --
select count(*) as total_rows,count(DISTINCT invoice_id) as unique_invoices,round(avg(unit_price),2) as avg_price,round(avg(quantity),2) as avg_quantity,
round(avg(rating),2) as avg_rating,round(avg(profit_margin),2) as avg_profit_margin 
from sales_walmart;

    -- Top product categories by total sales --
select category, sum(quantity) as total_quantity, round(avg(unit_price),2) as avg_price
from sales_walmart
group by category
order by total_quantity desc;

    -- Branch performance --
select Branch, count(*) as transactions, round(avg(rating),2) as avg_rating,round(avg(profit_margin),2) as avg_margin
from sales_walmart
group by Branch
order by transactions desc;

    -- Payment method preference per branch --
select Branch, payment_method, count(*) as txn_count,round(100*count(*)/sum(count(*)) over(partition by Branch),2) as pct_within_branch
from sales_walmart
group by payment_method
order by Branch, txn_count desc;

    -- Busiest hour of the day --
select hour(time) as hour_of_day, count(*) as transactions
from sales_walmart
group by hour_of_day
order by transactions desc;

    -- Ratings distribution --
select floor(rating) as rating_band, count(*) as count
from sales_walmart
group by rating_band
order by rating_band;
end$$

DELIMITER ;
call eda_summary();


 -- Problem statement -- 
-- 1. Branch Profitability Analysis
 -- Which branch has the highest average profit margin per transaction? How does this vary by category? --
 select Branch , round(avg(profit_margin),2) as avg_progit_margin 
 from sales_walmart
 group by Branch
 order by avg_progit_margin desc;
 
  -- 2. Category-Branch Interaction
 -- For each branch, identify the top 3 product categories that drive the highest sales volume.Are the patterns consistent across branches or city-specific? --
select Branch, category, total_quantity, rank_within_branch
from (select Branch,category,sum(quantity) as total_quantity,rank() over (partition by Branch order by sum(quantity) desc) as rank_within_branch
from sales_walmart
group by Branch, category) t
where rank_within_branch <= 3
order by Branch, rank_within_branch;

 -- 3. Payment Method Optimization
  -- What is the most profitable payment method in terms of average profit margin?Does customer rating differ by payment method? --
select payment_method, round(avg(profit_margin), 2) as avg_profit_margin, round(avg(rating), 2) as avg_rating 
from sales_walmart
group by payment_method
order by avg_profit_margin desc;

 -- 4. Customer Experience & Ratings
 -- Do customers who purchase higher unit price items give better or worse ratings on average?Find correlation between profit_margin and rating. -- 
select case
when unit_price < 50 then 'Low Price'
when  unit_price between 50 and 150 then 'Mid Price' else'High Price'
end as price_band,
round(avg(rating), 2) as avg_rating,
round(avg(profit_margin), 2) as avg_margin
from sales_walmart
group by price_band
order by avg_rating desc;

 -- 5. Invoice-Level Insights
  -- What is the largest invoice (highest quantity purchased) and which categories contributed most?Are large invoices associated with better ratings? --
select invoice_id,sum(quantity) as total_items,round(avg(rating), 2) as avg_rating
from sales_walmart
group by invoice_id
order by total_items desc
limit 1;

 -- 6 Branch & City Benchmarking
 -- Compare average unit price across cities.Does a higher price correspond to higher or lower customer ratings? --
select City, Branch,round(avg(unit_price), 2) as avg_price,round(avg(rating), 2) as avg_rating
from sales_walmart
group by City, Branch
order by avg_price desc;

 -- 7. Profit Margin Anomalies
 -- Detect outlier transactions with unusually high or low profit margins compared to category averages.Are these anomalies concentrated in specific branches? --
select sales_walmart.invoice_id, sales_walmart.Branch, sales_walmart.category, sales_walmart.profit_margin,round(cat_stats.avg_margin, 2) as category_avg,round(cat_stats.std_margin, 2) as category_std
from sales_walmart
join (select category, avg(profit_margin) as avg_margin,stddev(profit_margin) as std_margin
from sales_walmart
group by category) cat_stats
on sales_walmart.category = cat_stats.category
where abs(sales_walmart.profit_margin - cat_stats.avg_margin) > 2 * cat_stats.std_margin
order by sales_walmart.profit_margin desc;

 -- 8. Customer Behavior Segmentation
 -- Segment customers by payment method + rating band.Do E-wallet users tend to buy higher quantity items than Cash users? --
 select payment_method,floor(rating) as rating_band,round(avg(quantity), 2) as avg_quantity,count(*) as transactions
from sales_walmart
group by payment_method, rating_band
order by payment_method, rating_band;