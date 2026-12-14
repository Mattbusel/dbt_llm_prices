{{ config(enabled=target.type == 'duckdb') }}
{{ llm_prices.tensorust_live_prices(api_key=env_var('TENSORUST_PRICES_API_KEY', '')) }}
