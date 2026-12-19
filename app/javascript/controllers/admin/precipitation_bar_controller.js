import { Controller } from "@hotwired/stimulus"
import { chartTheme } from "chart_theme"

// Horizontal bar chart for accumulated rainfall by neighborhood
export default class extends Controller {
  static targets = ["chart"]
  static values = {
    data:  { type: Array, default: [] }, // [{ name, value }, ...]
    title: { type: String, default: "" },
    unit:  { type: String, default: "mm" },
  }

  async connect() {
    const echarts = await import("echarts")
    if (!this.element.isConnected) return // page swapped while ECharts loaded
    this.echarts = echarts

    this.chart = echarts.init(this.chartTarget, null, { renderer: "canvas" })
    this.render()

    this.resizeObserver = new ResizeObserver(() => this.chart.resize())
    this.resizeObserver.observe(this.chartTarget)

    this.onThemeChange = () => this.render()
    window.addEventListener("theme:changed", this.onThemeChange)
  }

  disconnect() {
    window.removeEventListener("theme:changed", this.onThemeChange)
    this.resizeObserver?.disconnect()
    this.chart?.dispose()
  }

  render() {
    const t = chartTheme()
    const items = this.dataValue.sort((a, b) => b.value - a.value)
    const names = items.map((d) => d.name)
    const values = items.map((d) => d.value)
    const unit = this.unitValue

    this.chart.setOption({
      backgroundColor: "transparent",
      title: {
        text: this.titleValue,
        left: "center",
        textStyle: { color: t.tooltip.text, fontSize: 13, fontWeight: 600 },
      },
      tooltip: {
        backgroundColor: t.tooltip.bg,
        borderColor: t.tooltip.border,
        textStyle: { color: t.tooltip.text, fontSize: 11 },
        formatter: (params) => `${params.name}: <strong>${params.value} ${unit}</strong>`,
      },
      grid: { top: 36, right: 16, bottom: 8, left: 100 },
      xAxis: {
        type: "value",
        axisLine: { lineStyle: { color: t.axis.line } },
        axisLabel: { color: t.axis.label, fontSize: 10 },
        splitLine: { lineStyle: { color: t.axis.split, type: "dashed" } },
      },
      yAxis: {
        type: "category",
        data: names,
        inverse: true,
        axisLine: { lineStyle: { color: t.axis.line } },
        axisLabel: { color: t.axis.label, fontSize: 10, width: 90, overflow: "truncate" },
      },
      series: [{
        type: "bar",
        data: values,
        barMaxWidth: 16,
        itemStyle: {
          borderRadius: [0, 4, 4, 0],
          color: {
            type: "linear",
            x: 0, y: 0, x2: 1, y2: 0,
            colorStops: [
              { offset: 0, color: "#3b82f6" },
              { offset: 1, color: "#60a5fa" },
            ],
          },
        },
      }],
    })
  }

  dataValueChanged() {
    if (!this.chart) return
    this.render()
  }
}
