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


def _bind_product_brand_defaults():
    """Bind the public brand defaults once, preserving original schema ownership.

    Only branding metadata is updated; authentication and other product groups
    remain untouched. Both the public endpoint and administrator schema use the
    same source of truth for brand defaults.
    """
    for name in ("brand", "contact", "social"):
        for item in PRODUCT_SCHEMA[name]["items"]:
            field = item["key"].removeprefix("BRAND_").lower()
            if item["key"].startswith("BRAND_") and field in BRAND_DEFAULTS:
                item["default"] = BRAND_DEFAULTS[field]


_bind_product_brand_defaults()

CONFIG_SCHEMA = {
    **PRODUCT_SCHEMA,
    **AI_SCHEMA,
    **TRADING_SCHEMA,
    **RESEARCH_SCHEMA,
    **OPERATIONS_SCHEMA,
    **BILLING_SCHEMA,
}
