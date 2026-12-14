{#-
    Live data from the Tensorust APIs, read over HTTPS by the warehouse at build time.
    DuckDB (and MotherDuck) only: they read JSON over HTTPS with the httpfs extension.
    On other adapters these macros stop with a compile error that says so.

    tensorust_live_prices(api_key=none)
        The current LLM API price table, one row per model id, USD per 1M tokens.
        Without a key: the public table at https://prices.tensorust.com/export/litellm.
        With an llm-prices Pro key: the live, hourly table.
            -- models/llm_prices_live.sql
            {{ llm_prices.tensorust_live_prices(api_key=env_var('TENSORUST_PRICES_API_KEY', '')) }}

    tensorust_screen(relation, name_column, country_column=none, api_key=none)
        Screens every distinct business name in a model or source against US restricted-party
        lists (DoD 1260H, Section 889, FCC Covered List, UFLPA, BIOSECURE, OFAC SDN and
        Consolidated) and the companies those parties own or control. One row per name with
        decision (hit, review or clear) and reasons. Needs a Restricted Parties key
        (https://tensorust.com/restricted-parties?channel=dbt).
            -- models/vendors_screened.sql
            {{ llm_prices.tensorust_screen(ref('stg_vendors'), 'vendor_name', 'country_code',
                                            api_key=env_var('TENSORUST_FEED_API_KEY')) }}
-#}

{% macro tensorust_live_prices(api_key=none) %}
    {{ return(adapter.dispatch('tensorust_live_prices', 'llm_prices')(api_key)) }}
{% endmacro %}

{% macro default__tensorust_live_prices(api_key) %}
    {{ exceptions.raise_compiler_error("llm_prices.tensorust_live_prices needs DuckDB or MotherDuck (HTTPS reads). On other warehouses use the llm_prices_lookup model.") }}
{% endmacro %}

{% macro duckdb__tensorust_live_prices(api_key) %}
    {%- if api_key -%}
        {%- set url = "https://prices.tensorust.com/v1/export/litellm?key=" ~ api_key -%}
    {%- else -%}
        {%- set url = "https://prices.tensorust.com/export/litellm" -%}
    {%- endif -%}
    {%- if execute -%}{% do run_query("install httpfs; load httpfs;") %}{%- endif %}
with doc as (
    select json from read_json_objects('{{ url }}')
),
models as (
    select unnest(json_keys(json)) as model_key, json from doc
)
select
    model_key as model,
    json_extract_string(json, '$."' || model_key || '".litellm_provider') as provider,
    cast(json_extract_string(json, '$."' || model_key || '".input_cost_per_token') as double) * 1000000 as input_usd_per_1m,
    cast(json_extract_string(json, '$."' || model_key || '".output_cost_per_token') as double) * 1000000 as output_usd_per_1m,
    cast(json_extract_string(json, '$."' || model_key || '".cache_read_input_token_cost') as double) * 1000000 as cache_read_usd_per_1m,
    cast(json_extract_string(json, '$."' || model_key || '".max_input_tokens') as bigint) as max_input_tokens,
    json_extract_string(json, '$."' || model_key || '".llm_prices_checked') as price_checked,
    {{ "'pro'" if api_key else "'public'" }} as price_table
from models
where model_key <> 'sample_spec'
{% endmacro %}

{% macro tensorust_screen(relation, name_column, country_column=none, api_key=none) %}
    {{ return(adapter.dispatch('tensorust_screen', 'llm_prices')(relation, name_column, country_column, api_key)) }}
{% endmacro %}

{% macro default__tensorust_screen(relation, name_column, country_column, api_key) %}
    {{ exceptions.raise_compiler_error("llm_prices.tensorust_screen needs DuckDB or MotherDuck (HTTPS reads).") }}
{% endmacro %}

{% macro duckdb__tensorust_screen(relation, name_column, country_column, api_key) %}
    {%- if not api_key -%}
        {{ exceptions.raise_compiler_error("llm_prices.tensorust_screen needs a Restricted Parties API key: https://tensorust.com/restricted-parties?channel=dbt") }}
    {%- endif -%}
    {%- set urls = [] -%}
    {%- if execute -%}
        {% do run_query("install httpfs; load httpfs;") %}
        {%- set q -%}
            select distinct cast({{ name_column }} as varchar) as n,
                   {{ "cast(" ~ country_column ~ " as varchar)" if country_column else "null" }} as c
            from {{ relation }}
            where {{ name_column }} is not null and length(trim(cast({{ name_column }} as varchar))) >= 2
            order by 1
        {%- endset -%}
        {%- for row in run_query(q).rows -%}
            {%- set u = "https://feed.tensorust.com/v1/screen?key=" ~ api_key ~ "&name=" ~ (row[0] | urlencode) ~ (("&country=" ~ (row[1] | urlencode)) if row[1] else "") -%}
            {%- do urls.append(u) -%}
        {%- endfor -%}
    {%- endif %}
{%- if urls | length == 0 %}
select
    cast(null as varchar) as name, cast(null as varchar) as country, cast(null as varchar) as decision,
    cast(null as varchar[]) as reasons, cast(null as varchar) as screened_on
where false
{%- else %}
with responses as (
    select unnest(results) as r
    from read_json([{% for u in urls %}'{{ u | replace("'", "''") }}'{% if not loop.last %}, {% endif %}{% endfor %}],
                   format = 'auto', union_by_name = true, maximum_object_size = 33554432)
)
select
    r.query.name as name,
    r.query.country as country,
    r.decision as decision,
    r.reasons as reasons,
    r.query.as_of as screened_on
from responses
{%- endif %}
{% endmacro %}
