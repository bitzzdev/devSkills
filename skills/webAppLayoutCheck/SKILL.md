---
name: webAppLayoutCheck
description: Verify coded website layout across screen sizes using global Playwright MCP and WebKit on Linux/macOS (Chromium only where required) before considering UI work complete.
trigger: web app, website, or UI layout implemented or changed
personal: false
---

# Web App Layout Check

Check for a global Playwright MCP server; if unavailable, install it globally first. Check for a global browser engine; use WebKit on Linux and macOS, and Chromium only where required.

Render the coded website/layout at multiple screen sizes (mobile, tablet, desktop). Compare rendered output to the intended layout; report any misalignment or breakage.

Block completion until layout is verified across all target screen sizes.

If Playwright or the required browser engine is unavailable, install globally first. If write access to bitzzdev or bitzzzdev is not available, switch to repo owner through gh cli.

## Do
- Check for a global Playwright MCP server; if unavailable, install it globally first
- Check for a global browser engine; use WebKit on Linux and macOS, Chromium only where required
- Render the coded website/layout at multiple screen sizes (mobile, tablet, desktop)
- Compare rendered output to the intended layout; report any misalignment or breakage
- Block completion until layout is verified across all target screen sizes

## Don't
- Do not mark UI work complete without cross-screen-size verification
- Do not skip Playwright/browser engine installation when unavailable
