# QuantSquirrel Branding Migration V1.0
Independent derivative of QuantDinger; original Apache license, copyright, trademark policy and attribution retained. Modified files are identified in the PR. No deployment, image publication or live order execution is part of this change.

| Scope | Baseline |
|---|---|
| Backend | 3.0.31, a595bd98abedbd8de66a4e190a4736ef56c62319 |
| Frontend migration baseline (user selected) | upstream tag v7.2.2, ec6e899deb0c9472a20406eb82d9ebbb01dade11 (Apache 2.0) |
| Brand Kit | V1.0 SHA-256 23df1076ffceb7755720eea03cc49fdbb5b831e37051ba1ef493f35dec5d7796 |

## Asset mapping
- README hero: readme-banner.png; social-preview.png intended for manual GitHub social preview (not repository settings).
- MCP presentation: mcp-icon.svg and mcp-icon-128.png (client acceptance unverified); Python module, protocol name, environment variables and package identifiers unchanged.
- Palette reference: design-tokens.json, as shipped; market semantic colors are proposed, not applied to order/price charts.
- Backend public BRAND_* defaults now use QuantSquirrel. Operator environment overrides remain respected; existing persisted configurations do not change automatically. Set BRAND_APP_NAME=QuantSquirrel and BRAND_COPYRIGHT="QuantSquirrel | Powered by QuantDinger | © 2025-2026 QuantDinger. All rights reserved." in the deployment environment; clear outdated upstream contact/social values or replace with your own. Do not commit a real .env.
- For a compatible, authorized branded Vue checkout, use the existing docker-compose.build.yml with FRONTEND_SRC_PATH pointing to that checkout. Do not use latest upstream images for a branded deployment. No default images, database, authentication, API paths, live-trading guards, or secrets are changed.
- Upstream README content, links, screenshots and technical identifiers are historical references, not claims of official QuantSquirrel operation.

## Release gates
Vue v3.0.31 has historically distinct Source-Available License and was rejected for public brand migration. Latest upstream Vue v7.2.2 is Apache 2.0 but is not assumed compatible with backend 3.0.31. Do not deploy these together until the compatibility gap is resolved. Local tests never connect to broker or exchange APIs. Docker stack unavailable in current execution environment; full integration, authenticated flows, paper execution, accessibility, mobile and MCP client tests are required before merge/release.
