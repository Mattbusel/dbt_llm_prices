# Changelog

## [0.2.0] - 2026-12-14

- Macro `tensorust_live_prices(api_key=none)`: the current LLM API price table read over HTTPS at build time,
  one row per model, USD per 1M tokens. Public table without a key; the live hourly llm-prices Pro table with one.
- Macro `tensorust_screen(relation, name_column, country_column=none, api_key=...)`: screens every distinct
  business name in a model against US restricted-party lists (DoD 1260H, Section 889, FCC Covered List, UFLPA,
  BIOSECURE, OFAC SDN and Consolidated) and the companies they own or control; one row per name with
  `decision` (hit, review or clear) and `reasons`. Needs a Restricted Parties key.
- Both run on DuckDB and MotherDuck (httpfs); other adapters get a clear compile error.

## [0.1.0] - 2026-11-15

First release.

- Seeds `llm_prices_models` (146 models, 10 providers) and `llm_prices_keys` (model ids,
  aliases and provider/model ids), generated from llm-prices v1.3.0 (prices checked
  2026-11-15) by `scripts/build_seeds.py`.
- Model `llm_prices_lookup`: one row per model key and provider, prices cast to
  `dbt.type_numeric()`, every column prefixed `llm_prices_`.
- Macros `cost`, `price`, `input_cost`, `output_cost`. `cost` handles cache reads, cache
  writes (5m, 1h, 30m, 12h), the batch tier and an optional provider column, and returns null
  for a model it cannot price.
- Integration tests on DuckDB and Postgres compare every macro result with costs worked out
  in exact decimals from the same release.
