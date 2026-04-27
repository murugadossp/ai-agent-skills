# Plotly Patterns

Use Plotly only for charts that benefit from tooltips, dense data, legends, axes, or interaction. Keep chart containers dimensioned in CSS and call `Plotly.Plots.resize(chartNode)` when slides become visible.

## CDN

```html
<script src="https://cdn.plot.ly/plotly-2.35.2.min.js"></script>
```

## Responsive Line Chart

```html
<div id="growthChart" class="plotly-chart"></div>
<script>
  Plotly.newPlot("growthChart", [{
    x: ["Q1", "Q2", "Q3", "Q4"],
    y: [12, 18, 24, 31],
    type: "scatter",
    mode: "lines+markers",
    line: { width: 4, color: "#2563eb" }
  }], {
    margin: { t: 20, r: 20, b: 40, l: 48 },
    paper_bgcolor: "transparent",
    plot_bgcolor: "transparent",
    font: { family: "Inter, system-ui, sans-serif", color: "#18202f" }
  }, { responsive: true, displayModeBar: false });
</script>
```

## Grouped Bar Chart

```html
<div id="segmentChart" class="plotly-chart"></div>
<script>
  Plotly.newPlot("segmentChart", [
    { x: ["Enterprise", "Mid-market", "Self-serve"], y: [42, 28, 18], name: "Current", type: "bar" },
    { x: ["Enterprise", "Mid-market", "Self-serve"], y: [31, 24, 22], name: "Prior", type: "bar" }
  ], {
    barmode: "group",
    margin: { t: 20, r: 20, b: 48, l: 44 },
    paper_bgcolor: "transparent",
    plot_bgcolor: "transparent"
  }, { responsive: true, displayModeBar: false });
</script>
```

## Resize On Slide Switch

```js
function resizeVisiblePlotlyCharts() {
  document.querySelectorAll(".slide.is-active .js-plotly-plot").forEach((chart) => {
    Plotly.Plots.resize(chart);
  });
}
```
