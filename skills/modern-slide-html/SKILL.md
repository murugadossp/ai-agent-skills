---
name: modern-slide-html
description: Create polished, self-contained HTML slide decks sized for PowerPoint 16:9 widescreen. Use when Codex needs to build a modern browser-rendered slide, presentation, or mini deck with collapsible left/right overlay menus, light/dark theme selection, internal slide navigation, inline CSS/JS, and optional Plotly charts for complex data visualization.
---

# Modern Slide HTML

## Overview

When using bundled files, construct `SKILL_ROOT` as the directory containing this `SKILL.md`. Do not assume the current working directory.

Use this skill to create a single HTML file that behaves like a modern PowerPoint-sized slide deck. Start from `"$SKILL_ROOT/assets/template.html"` or run `"$SKILL_ROOT/scripts/create_slide.py"` unless the user already provided a stronger template.

For product or backend workflows, use the same design system but generate a structured slide spec first, then render that spec into self-contained HTML.

## Mode Selection

Use direct HTML mode for one-off slide or deck requests.

Use structured generation mode when the request involves an app, backend, API, database, editor UI, reusable generation workflow, slide regeneration, export pipeline, or any need to store, edit, reorder, or validate slides.

If the request is ambiguous, default to direct HTML mode.

## Workflow

### Direct HTML Mode

1. Create the deck from the starter template:
   - Prefer `python "$SKILL_ROOT/scripts/create_slide.py" output.html --title "Deck title"` for a new file.
   - Otherwise copy `"$SKILL_ROOT/assets/template.html"` into the requested output location and customize it.
2. Keep authored CSS and JavaScript inline in the HTML file.
3. Preserve the 16:9 slide stage using `aspect-ratio: 16 / 9` and a PowerPoint-friendly content frame.
4. Keep the left and right menus as overlay drawers so opening controls does not resize or reflow the slide.
5. Use a compact side control dock to open theme/typography controls and slide navigation. Provide at least light and dark themes.
6. Use the slide navigation drawer for switching between slide sections within the same HTML file.
7. Use CSS, HTML, SVG, or canvas for simple visualizations. Add Plotly from CDN only when charts are complex enough to justify it.

### Structured Generation Mode

For app/backend workflows, do not generate arbitrary raw HTML directly from user prompts. Use this flow:

1. Convert the user prompt and any provided data into a slide spec JSON object.
2. Validate the JSON against the supported deck fields and slide types.
3. Render the validated spec into the same HTML structure and design system as `"$SKILL_ROOT/assets/template.html"`.
4. Preview the rendered HTML in an isolated frame, such as an iframe using `srcDoc`.
5. Export HTML first; add PNG/PDF/PPTX export as separate renderer or capture steps.

Use this minimum v1 deck shape:

```json
{
  "title": "Deck title",
  "theme": "light",
  "font": "modern",
  "slides": [
    {
      "type": "kpi",
      "headline": "Main slide message",
      "takeaway": "Short supporting point",
      "notes": "Speaker notes",
      "metrics": [
        { "label": "Revenue growth", "value": "42%" }
      ]
    }
  ]
}
```

Supported v1 slide types: `title`, `kpi`, `analysis`, `timeline`, `comparison`, `chart`, and `recommendation`.

## Slide Requirements

- Output must be a complete HTML document, not a fragment.
- The primary experience must be the slide deck itself, not a landing page.
- The slide frame must remain export and screenshot friendly: stable dimensions, no layout shift, and no controls inside the content when drawers are closed.
- Standalone controls must use a small rectangular side dock placed just outside the slide frame, with viewport space reserved so it remains visible.
- Keep the side dock outside the content area; include export mode with `body[data-export="true"]` that hides the dock, drawers, and scrims for clean screenshots.
- Use modern but restrained visual design: clear hierarchy, dense enough slide content, accessible contrast, and professional spacing.
- Avoid decorative gradient blobs or oversized marketing-style hero layouts unless the user explicitly asks for them.
- Ensure all text fits at common 16:9 desktop sizes and does not overlap menus, charts, or navigation.

## Content Density

Default to visual-first, executive-slide composition. Aim for roughly 60-75% visual structure and 25-40% text.

- Use KPI cards, charts, timelines, matrices, process diagrams, and callout panels before adding prose.
- For conceptual slides, include inline SVG icons, simple SVG diagrams, or CSS/SVG visual systems that communicate the idea without relying on text cards alone.
- Treat the LLM/user input as the content source and transform it into visual primitives: nodes, arrows, loops, stacks, chips, cards, icons, and labeled flows.
- Keep each slide to one main message.
- Limit visible prose to a headline, one short takeaway, and compact labels.
- Convert text-heavy source material into visual groupings before generating the slide.
- Move detailed explanation into hidden speaker notes.
- Avoid paragraph-heavy slides unless the user explicitly requests a text-heavy format.

## Visual Modules

Compose slides from reusable visual modules instead of loose inner elements. The main slide heading and short takeaway can stand alone; supporting content should live inside a module.

- Use cards for grouped concepts, metrics, comparisons, recommendations, and callouts.
- Use diagram cards for flows, loops, stacks, architectures, and process visuals.
- Use icon tiles for concept maps and category overviews.
- Use chart panels for data visualizations.
- Use timeline items for sequenced events.
- Avoid unframed clusters of headings, paragraphs, and SVGs. Wrap them in a clear module with stable spacing.

## Visual Primitives

Prefer inline SVG for icons and conceptual diagrams because it keeps the deck self-contained and crisp in screenshots.

- Use SVG symbols or repeated inline SVG elements for concepts such as model, chat, agent loop, tool, database, API, file, search, code, and workflow.
- Use arrows, connectors, rings, stacked layers, and node diagrams to show relationships.
- Keep icons simple, stroke-based, and aligned to the slide theme via `currentColor`.
- Do not depend on external icon CDNs by default.
- If a generated slide is mostly cards with text, add a stronger visual diagram before considering it complete.

For flow charts, prefer one inline SVG inside a `.diagram-card` module:

- Draw nodes as rounded rectangles or circles.
- Draw connectors as SVG paths with arrow markers.
- Keep labels short and embedded in the SVG for alignment.
- Use `currentColor`, `var(--accent)`, `var(--accent-soft)`, and `var(--panel-border)` so diagrams follow the selected theme.
- Avoid DOM-positioned arrows between HTML elements; SVG gives more predictable screenshot and export behavior.

## Typography

Use system-safe font stacks by default so the HTML works offline and screenshots match PowerPoint imports reliably. The starter template includes three no-download options:

- Modern: system sans stack for most business decks.
- Editorial: Georgia-based serif display with system sans body.
- Technical: monospace-accented headings for engineering or data-heavy decks.

Only add external web fonts when the user accepts CDN use or provides font files. If font files are provided, embed them with `@font-face` and relative paths or base64 data URLs so the deck remains portable.

## Slide Patterns

The starter template includes title, KPI, analysis, timeline, comparison, chart, and recommendation slides. Delete unused slides and keep the right drawer in sync with the remaining `data-slide` sections.

## Plotly Policy

When Plotly is needed, load it with:

```html
<script src="https://cdn.plot.ly/plotly-2.35.2.min.js"></script>
```

Use responsive Plotly charts with stable container dimensions. Do not add Plotly for simple bars, KPIs, timelines, or diagrams that can be implemented cleanly with CSS/HTML/SVG. See `references/plotly-patterns.md` for copyable chart patterns.

## Validation

Before finishing a generated deck:

- Check that the file opens without a build step.
- Verify theme switching updates the slide appearance.
- Verify font switching updates the slide typography without layout overflow.
- Verify left and right drawers open and close without moving the slide content.
- Verify right-side navigation switches visible slide sections.
- Verify export mode hides all controls before screenshots.
- Verify keyboard navigation works: ArrowRight/Space advances, ArrowLeft goes back, T opens theme controls, S opens slide controls, E toggles export mode, and Escape closes drawers.
- Verify speaker notes stay hidden in normal slide mode.
- If Plotly is used, verify the chart renders and resizes correctly.
