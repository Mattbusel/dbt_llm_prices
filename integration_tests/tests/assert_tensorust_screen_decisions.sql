{{ config(enabled=target.type == 'duckdb' and env_var('TENSORUST_FEED_API_KEY', '') != '') }}
-- Huawei is a hit; every vendor gets a decision.
select 1 where (select count(*) from {{ ref('tensorust_vendors_screened') }} where decision in ('hit', 'review', 'clear')) <> 3
   or (select decision from {{ ref('tensorust_vendors_screened') }} where name = 'Huawei Technologies') <> 'hit'
