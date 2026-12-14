{{ config(enabled=target.type == 'duckdb' and env_var('TENSORUST_FEED_API_KEY', '') != '') }}
select 'Huawei Technologies' as vendor_name, 'CN' as country_code
union all select 'Acme Plumbing LLC', 'US'
union all select 'O''Brien Supply Co', null
