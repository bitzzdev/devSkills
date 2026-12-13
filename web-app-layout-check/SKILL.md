---
name: web-app-layout-check
description: Verifies a coded website or web app layout renders correctly across device screen sizes using the global Playwright MCP server and global Chromium. Activate for web projects before finalizing layout, UI, or responsive behavior.
---

# Web App Layout Check

This skill applies to every web project (HTML/CSS, React, Vue, Svelte, Next.js, or any frontend stack) whenever layout, responsive behavior, or visual output is written or changed. It ensures the coded page layout is checked at multiple screen sizes before the work is considered complete.

## Prerequisites (MUST USE)

Before any layout check, the following are verified to be installed globally **first**:

- **Global Playwright MCP server**: confirmed available on the system. If unavailable, it is installed globally before any layout check proceeds (e.g. `npm install -g @playwright/mcp` or the project's configured package), and the installation is reported.
- **Global Chromium**: confirmed available on the system (Chromium browser binary installed with Playwright browsers, e.g. `npx playwright install chromium` or system Chromium). If unavailable, Chromium is installed globally before any layout check proceeds, and the installation is reported.

Playwright and Chromium are never assumed present. Their absence is resolved by global installation before any layout check runs; the layout check is not performed until both are verified installed.

## Layout screen sizes (MUST USE)

Every coded website or web app page is checked at these viewport widths:

| Device | Viewport width | Purpose |
|---|---|---|
| Mobile | 375 px | Narrow single-column phone layout |
| Mobile large | 414 px | Wider phone layout |
| Tablet | 768 px | Tablet layout, breakpoint transition |
| Laptop | 1024 px | Small desktop/laptop layout |
| Desktop | 1280 px | Standard desktop layout |
| Desktop wide | 1440 px | Wide desktop layout |
| Desktop ultrawide | 1920 px | Ultrawide desktop layout |

At each width, the rendered page is checked for:

- Horizontal overflow or content clipped at viewport edges
- Navigation, header, and footer reflowing correctly
- Grid and column counts matching the intended layout per breakpoint
- Typography, spacing, gaps, and max-widths holding at each size
- Interactive elements (buttons, links, forms, tabs, accordions) remaining reachable and not overlapping
- Images, media, and placeholders scaling without breaking the layout

## Workflow

### 1. Confirm prerequisites

Check that the global Playwright MCP server and global Chromium are installed. If either is missing, install it and report the installation before proceeding. Do not proceed with a layout check without both.

### 2. Build/serve the page

Start the project's dev server or open the built HTML file so Playwright can load the page at its local URL (e.g. `http://localhost:PORT` or `file:///path/to/index.html`). Record the URL used.

### 3. Screenshot and compare at each screen size

Using the Playwright MCP server (or `npx playwright` if MCP is unavailable), open the page at each viewport width in the table above. Take a full-page screenshot at each size and visually verify:

- No horizontal scrollbar appears unless intentionally designed
- No content is cut off or clipped
- Sections stack in the intended order
- Text does not overlap other elements
- Breakpoints trigger at the expected widths

### 4. Report

Report the following for every screen size checked:
- Viewport width and result (pass/fail)
- Any layout defect found (overflow, clipping, overlap, breakpoint issue) with the width where it appears
- Whether global Playwright MCP and global Chromium were present or had to be installed

A layout is considered acceptable only when all seven screen sizes pass without defects.

## Check for skill folder updates

Before applying this skill, identify its installed directory. Run
`git status --short --branch` from that directory, or run
`git -C <skill-folder> status --short --branch` from elsewhere. When network
access is available, run `git -C <skill-folder> fetch --dry-run`. Pull
available updates before proceeding. If the skill is not installed from a Git
repository, use the current installed files and report that no upstream check
was available.
