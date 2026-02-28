// Advertiser Dashboard Subscription Controller
// Manages WebSocket connection for real-time dashboard updates

import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["status", "indicator", "statusText"]
  static values = { 
    userId: Number
  }

  connect() {
    console.log("Dashboard subscription controller connected")
    this.updateConnectionStatus("connecting")
    
    // Small delay to ensure page is fully loaded
    setTimeout(() => {
      this.subscribeToChannel()
    }, 100)
  }

  disconnect() {
    console.log("Dashboard subscription controller disconnected")
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribeToChannel() {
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
      this.updateConnectionStatus("rejected")
    }
  }

  handleConnected() {
    console.log("Connected to AdvertiserDashboardChannel")
    this.updateConnectionStatus("connected")
  }

  handleDisconnected() {
    console.log("Disconnected from AdvertiserDashboardChannel")
    this.updateConnectionStatus("disconnected")
    this.scheduleReconnect()
  }

  handleRejected() {
    console.log("Subscription rejected - user may not be authenticated")
    this.updateConnectionStatus("rejected")
  }

  handleReceived(data) {
    console.log("Received data:", data)
    
    if (data.type === 'connection_established') {
      console.log("Connection confirmed for user:", data.user_id)
      return
    }
    
    // Handle Turbo Stream updates
    if (data.action && data.target) {
      this.applyTurboStreamUpdate(data)
    }
  }

  applyTurboStreamUpdate(data) {
    const target = document.getElementById(data.target)
    
    if (!target) {
      console.warn("Target not found:", data.target)
      return
    }
    
    console.log(`Applying ${data.action} to #${data.target}`)
    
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
      case 'remove':
        target.remove()
        break
    }
    
    // Flash effect to show update
    const newTarget = document.getElementById(data.target)
    if (newTarget) {
      newTarget.style.transition = 'background-color 0.3s'
      newTarget.style.backgroundColor = 'rgba(59, 130, 246, 0.1)'
      setTimeout(() => {
        newTarget.style.backgroundColor = ''
      }, 300)
    }
  }

  updateConnectionStatus(status) {
    if (!this.hasIndicatorTarget) {
      console.log("No indicator target found")
      return
    }
    
    const indicator = this.indicatorTarget
    const statusText = this.hasStatusTextTarget ? this.statusTextTarget : null
    
    // Remove all status classes
    indicator.classList.remove("connected", "disconnected", "connecting", "rejected")
    
    switch(status) {
      case "connected":
        indicator.classList.add("connected")
        indicator.style.backgroundColor = "#34d399"
        indicator.style.boxShadow = "0 0 8px rgba(52, 211, 153, 0.6)"
        if (statusText) statusText.textContent = "Live"
        break
      case "disconnected":
        indicator.classList.add("disconnected")
        indicator.style.backgroundColor = "#ef4444"
        indicator.style.boxShadow = "0 0 8px rgba(239, 68, 68, 0.6)"
        if (statusText) statusText.textContent = "Offline"
        break
      case "connecting":
        indicator.classList.add("connecting")
        indicator.style.backgroundColor = "#fbbf24"
        indicator.style.boxShadow = "0 0 8px rgba(251, 191, 36, 0.6)"
        if (statusText) statusText.textContent = "Connecting..."
        break
      case "rejected":
        indicator.classList.add("rejected")
        indicator.style.backgroundColor = "#6b7280"
        indicator.style.boxShadow = "none"
        if (statusText) statusText.textContent = "Error"
        break
    }
  }

  scheduleReconnect() {
    setTimeout(() => {
      console.log("Attempting to reconnect...")
      this.updateConnectionStatus("connecting")
      this.subscribeToChannel()
    }, 5000)
  }
}