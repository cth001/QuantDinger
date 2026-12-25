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
