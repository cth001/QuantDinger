from app.services.settings.branding import build_brand_config


def test_brand_config_does_not_control_frontend_release_version():
    config = build_brand_config()

    assert "app_version" not in config


def test_quantsquirrel_default_brand_and_support(monkeypatch):
    from app.services.settings.branding import BRAND_DEFAULTS

    for key in list(__import__("os").environ):
        if key.startswith("BRAND_"):
            monkeypatch.delenv(key, raising=False)
    config = build_brand_config()
    assert config["app_name"] == "QuantSquirrel"
    assert "QuantDinger" in config["copyright"]
    assert config["contact"]["support_url"] == "https://github.com/cth001/QuantDinger/issues"
    assert config["contact"]["email"] == ""
    assert config["social_accounts"] == [
        {"name": "GitHub", "icon": "github", "url": BRAND_DEFAULTS["social_github"]}
    ]
    assert all(not value for value in config["logos"].values())


def test_operator_brand_overrides_are_preserved(monkeypatch):
    monkeypatch.setenv("BRAND_APP_NAME", "  Custom Brand ")
    monkeypatch.setenv("BRAND_LOGO_LIGHT_URL", "/custom.svg")
    assert build_brand_config()["app_name"] == "Custom Brand"
    assert build_brand_config()["logos"]["light"] == "/custom.svg"


def test_admin_brand_defaults_share_public_source_without_auth_mutation():
    from app.services.settings.branding import BRAND_DEFAULTS
    from app.services.settings.schema import CONFIG_SCHEMA
    from app.services.settings.schema.product import SCHEMA as PRODUCT_SCHEMA

    for group_name in ("brand", "contact", "social"):
        original_items = PRODUCT_SCHEMA[group_name]["items"]
        effective_items = CONFIG_SCHEMA[group_name]["items"]
        assert [item["key"] for item in original_items] == [
            item["key"] for item in effective_items
        ]
        for item in effective_items:
            field = item["key"].removeprefix("BRAND_").lower()
            if field in BRAND_DEFAULTS:
                assert item["default"] == BRAND_DEFAULTS[field]

    # Unrelated groups are not rewritten, including authentication.
    for group_name in ("auth", "features", "legal"):
        assert CONFIG_SCHEMA[group_name] is PRODUCT_SCHEMA[group_name]


def test_deployment_templates_have_public_brand_defaults():
    from pathlib import Path
    from app.services.settings.branding import BRAND_DEFAULTS

    backend = Path(__file__).resolve().parents[1]
    for template in (backend.parent / ".env.example", backend / "env.example"):
        # The backend container does not include the repository root template.
        # The workflow also checks that template in the checkout before build.
        if not template.is_file():
            assert template == backend.parent / ".env.example"
            continue
        entries = dict(
            line.split("=", 1) for line in template.read_text(encoding="utf-8").splitlines()
            if line.startswith("BRAND_")
        )
        for field, value in BRAND_DEFAULTS.items():
            assert entries["BRAND_" + field.upper()] == value
