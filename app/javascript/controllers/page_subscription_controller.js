// Generic Page Subscription Controller
// Adds real-time WebSocket connection indicator to any page

import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["indicator", "statusText"]
  static values = { 
    page: String
  }

  connect() {
    console.log(`Page subscription controller connected for: ${this.pageValue}`)
    this.updateStatus("connecting")
    
    setTimeout(() => {
      this.subscribe()
    }, 100)
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribe() {
    try {
      const consumer = createConsumer()
      
      this.subscription = consumer.subscriptions.create(
        {
          channel: "AdvertiserDashboardChannel"
        },
        {
          connected: () => this.handleConnected(),
          disconnected: () => this.handleDisconnected(),
          rejected: () => this.handleRejected(),
          received: (data) => this.handleReceived(data)
        }
      )
    } catch (error) {
      console.error("Failed to subscribe:", error)
      this.updateStatus("error")
    }
  }

  handleConnected() {
    console.log(`Connected to live updates for: ${this.pageValue}`)
    this.updateStatus("live")
  }

  handleDisconnected() {
    console.log("Disconnected from live updates")
    this.updateStatus("offline")
    this.scheduleReconnect()
  }

  handleRejected() {
    console.log("Subscription rejected")
    this.updateStatus("error")
  }

  handleReceived(data) {
    console.log("Received live data:", data)
    
    // Handle page-specific updates
    if (data.action && data.target) {
      this.applyUpdate(data)
    }
  }

  applyUpdate(data) {
    // Handle chart data updates
    if (data.target === 'spending_chart' || data.target === 'spending-chart') {
      this.updateSpendingChart(data.content)
      return
    }
    
    const target = document.getElementById(data.target)
    if (!target) {
      console.log(`Target #${data.target} not found`)
      return
    }
    
    console.log(`Applying update to #${data.target}`)
    
    switch (data.action) {
      case 'update':
      case 'replace':
        target.outerHTML = data.content
        break
      case 'append':
        target.insertAdjacentHTML('beforeend', data.content)
        break
      case 'prepend':
        target.insertAdjacentHTML('afterbegin', data.content)
        break
    }
    
    // Flash effect
    const newTarget = document.getElementById(data.target)
    if (newTarget) {
      newTarget.style.transition = 'background-color 0.3s'
      newTarget.style.backgroundColor = 'rgba(59, 130, 246, 0.1)'
      setTimeout(() => {
        newTarget.style.backgroundColor = ''
      }, 300)
    }
  }

  updateStatus(status) {
    if (!this.hasIndicatorTarget) return
    
    const indicator = this.indicatorTarget
    
    indicator.classList.remove("live", "offline", "connecting", "error")
    
    switch(status) {
      case "live":
        indicator.classList.add("live")
        indicator.style.backgroundColor = "#34d399"
        indicator.style.boxShadow = "0 0 8px rgba(52, 211, 153, 0.6)"
        if (this.hasStatusTextTarget) this.statusTextTarget.textContent = "Live"
        break
      case "offline":
        indicator.classList.add("offline")
        indicator.style.backgroundColor = "#ef4444"
        indicator.style.boxShadow = "0 0 8px rgba(239, 68, 68, 0.6)"
        if (this.hasStatusTextTarget) this.statusTextTarget.textContent = "Offline"
        break
      case "connecting":
        indicator.classList.add("connecting")
        indicator.style.backgroundColor = "#fbbf24"
        indicator.style.boxShadow = "0 0 8px rgba(251, 191, 36, 0.6)"
        if (this.hasStatusTextTarget) this.statusTextTarget.textContent = "Connecting..."
        break
      case "error":
        indicator.classList.add("error")
        indicator.style.backgroundColor = "#6b7280"
        indicator.style.boxShadow = "none"
        if (this.hasStatusTextTarget) this.statusTextTarget.textContent = "Error"
        break
    }
  }

  scheduleReconnect() {
    setTimeout(() => {
      this.updateStatus("connecting")
      this.subscribe()
    }, 5000)
  }

  updateSpendingChart(content) {
    // Use global renderSpendingChart function
    if (typeof window.renderSpendingChart === 'function') {
      // If content is array of data, pass it directly
      if (Array.isArray(content)) {
        window.renderSpendingChart(content)
        console.log('Chart updated via global function with array data')
        return
      }
      
      // If content is HTML string with chart bars
      if (typeof content === 'string' && content.includes('chart-bar')) {
        const chartContainer = document.getElementById('spending-chart')
        if (chartContainer) {
          chartContainer.innerHTML = content
          console.log('Chart HTML replaced')
        }
        return
      }
      
      // Default: just re-render with current data
      window.renderSpendingChart()
      console.log('Chart re-rendered')
    } else {
      console.log('renderSpendingChart function not found')
    }
  }
}
