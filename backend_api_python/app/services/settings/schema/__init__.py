"""Administrator setting definitions, grouped by functional ownership.

Keep group order stable for existing API consumers. HTTP authorization and
request-specific visibility remain in the settings route facade.
"""

from ..branding import BRAND_DEFAULTS
from .product import SCHEMA as PRODUCT_SCHEMA
from .ai import SCHEMA as AI_SCHEMA
from .trading import SCHEMA as TRADING_SCHEMA
from .research import SCHEMA as RESEARCH_SCHEMA
from .operations import SCHEMA as OPERATIONS_SCHEMA
from .billing import SCHEMA as BILLING_SCHEMA


def _product_schema_with_brand_defaults():
    """Use the public brand defaults without changing authentication settings."""
    groups = dict(PRODUCT_SCHEMA)
    for name in ("brand", "contact", "social"):
        group = PRODUCT_SCHEMA[name]
        items = []
        for item in group["items"]:
            field = item["key"].removeprefix("BRAND_").lower()
            if item["key"].startswith("BRAND_") and field in BRAND_DEFAULTS:
                items.append({**item, "default": BRAND_DEFAULTS[field]})
            else:
                items.append(dict(item))
        groups[name] = {**group, "items": items}
    return groups


CONFIG_SCHEMA = {
    **_product_schema_with_brand_defaults(),
    **AI_SCHEMA,
    **TRADING_SCHEMA,
    **RESEARCH_SCHEMA,
    **OPERATIONS_SCHEMA,
    **BILLING_SCHEMA,
}
