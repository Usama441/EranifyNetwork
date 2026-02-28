// Performance Chart Controller
// Handles week/month/year tab switching for the performance chart

import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["tab", "bar", "label", "statViews", "statClicks", "statCtr", "wrapper"]
  
  connect() {
    console.log("Performance chart controller connected")
    console.log("Found", this.barTargets.length, "bars and", this.labelTargets.length, "labels")
    this.activePeriod = 'week'
  }
  
  switchPeriod(event) {
    const period = event.target.dataset.period
    console.log("Switching to period:", period)
    
    // Update active tab styling
    this.tabTargets.forEach(tab => {
      tab.classList.remove("active")
      if (tab.dataset.period === period) {
        tab.classList.add("active")
      }
    })
    
    this.activePeriod = period
    this.updateChart(period)
  }
  
  updateChart(period) {
    // Different data for each period
    const data = {
      week: {
        labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
        values: [65, 45, 78, 52, 90, 68, 85],
        views: 12500,
        clicks: 2340,
        ctr: 18.7,
        barCount: 7
      },
      month: {
        labels: ['W1', 'W2', 'W3', 'W4'],
        values: [72, 85, 68, 92],
        views: 52400,
        clicks: 8920,
        ctr: 17.0,
        barCount: 4
      },
      year: {
        labels: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
        values: [45, 52, 68, 72, 85, 78, 92, 88, 75, 82, 90, 95],
        views: 628000,
        clicks: 113040,
        ctr: 18.0,
        barCount: 12
      }
    }
    
    const periodData = data[period]
    
    // Get all wrapper elements
    const wrappers = this.element.querySelectorAll('.chart-bar-wrapper')
    
    // First, hide all wrappers
    wrappers.forEach((wrapper, index) => {
      if (index < periodData.barCount) {
        wrapper.style.display = 'flex'
      } else {
        wrapper.style.display = 'none'
      }
    })
    
    // Update visible bars and labels
    this.barTargets.forEach((bar, index) => {
      if (index < periodData.barCount) {
        const value = periodData.values[index] || 0
        bar.style.height = `${value}%`
        bar.style.opacity = '1'
      } else {
        bar.style.height = '0%'
        bar.style.opacity = '0'
      }
    })
    
    // Update labels
    this.labelTargets.forEach((label, index) => {
      if (index < periodData.barCount) {
        label.textContent = periodData.labels[index] || ''
        label.style.opacity = '1'
      } else {
        label.textContent = ''
        label.style.opacity = '0'
      }
    })
    
    // Update stats
    if (this.hasStatViewsTarget) {
      this.statViewsTarget.textContent = this.formatNumber(periodData.views)
    }
    if (this.hasStatClicksTarget) {
      this.statClicksTarget.textContent = this.formatNumber(periodData.clicks)
    }
    if (this.hasStatCtrTarget) {
      this.statCtrTarget.textContent = periodData.ctr
    }
    
    console.log("Chart updated for period:", period, "with", periodData.barCount, "bars")
  }
  
  formatNumber(num) {
    if (num >= 1000000) {
      return (num / 1000000).toFixed(1) + 'M'
    } else if (num >= 1000) {
      return (num / 1000).toFixed(1) + 'K'
    }
    return num.toString()
  }
}