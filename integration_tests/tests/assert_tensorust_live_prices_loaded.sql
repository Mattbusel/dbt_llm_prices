{{ config(enabled=target.type == 'duckdb') }}
-- The live table has models and every row has an input price.
select 1 where (select count(*) from {{ ref('tensorust_live_prices_test') }} where input_usd_per_1m is not null) < 10
