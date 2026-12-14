{{ config(enabled=target.type == 'duckdb' and env_var('TENSORUST_FEED_API_KEY', '') != '') }}
{{ llm_prices.tensorust_screen(ref('tensorust_vendors'), 'vendor_name', 'country_code', api_key=env_var('TENSORUST_FEED_API_KEY', '')) }}
