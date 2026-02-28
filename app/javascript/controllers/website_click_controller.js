import { Controller } from "@hotwired/stimulus"

// Website Click Verification Controller
// Handles tracking and verification for website click tasks

export default class extends Controller {
  static targets = [
    "link",
    "statusMessage",
    "verifyButton",
    "progressIndicator"
  ]
  
  static values = {
    taskId: Number,
    startUrl: String,
    statusUrl: String,
    targetUrl: String,
    deviceFingerprint: String
  }

  connect() {
    console.log("Website Click Controller connected")
    this.trackingUrl = null
    this.checkStatus()
  }

  // Check current verification status
  async checkStatus() {
    try {
      const response = await fetch(this.statusUrlValue, {
        method: 'GET',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        }
      })

      const data = await response.json()
      
      if (data.completed) {
        this.showAlreadyCompleted()
      }
    } catch (error) {
      console.error("Status check failed:", error)
    }
  }

  // Generate tracking link and redirect
  async generateTrackingLink(event) {
    event.preventDefault()

    if (this.trackingUrl) {
      // Already have a tracking URL, just open it
      this.openTrackingLink()
      return
    }

    this.showLoading()

    try {
      const response = await fetch(this.startUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          device_fingerprint: this.deviceFingerprintValue
        })
      })

      const data = await response.json()

      if (data.success) {
        this.trackingUrl = data.tracking_url
        this.openTrackingLink()
        
        // Start polling for verification
        this.startVerificationPolling()
      } else {
        this.showError(data.errors?.join(", ") || "Failed to generate tracking link")
      }
    } catch (error) {
      console.error("Failed to generate tracking link:", error)
      this.showError("Failed to generate tracking link")
    }
  }

  // Open tracking link in new tab
  openTrackingLink() {
    if (this.trackingUrl) {
      window.open(this.trackingUrl, '_blank')
      this.updateStatusMessage("Link opened in new tab. Waiting for verification...", "info")
    }
  }

  // Poll for verification status
  startVerificationPolling() {
    this.pollCount = 0
    this.maxPolls = 60 // Poll for up to 2 minutes

    this.pollInterval = setInterval(async () => {
      this.pollCount++

      if (this.pollCount > this.maxPolls) {
        this.stopVerificationPolling()
        this.showError("Verification timed out. Please try again.")
        return
      }

      try {
        const response = await fetch(this.statusUrlValue, {
          method: 'GET',
          headers: {
            'Content-Type': 'application/json',
            'X-CSRF-Token': this.getCSRFToken()
          }
        })

        const data = await response.json()

        if (data.completed) {
          this.stopVerificationPolling()
          this.showSuccess(data.points_awarded)
          this.dispatch("completed", { detail: { points: data.points_awarded } })
        }
      } catch (error) {
        console.error("Poll failed:", error)
      }
    }, 2000) // Poll every 2 seconds
  }

  stopVerificationPolling() {
    if (this.pollInterval) {
      clearInterval(this.pollInterval)
      this.pollInterval = null
    }
  }

  // UI Updates
  showLoading() {
    if (this.hasProgressIndicatorTarget) {
      this.progressIndicatorTarget.classList.remove("hidden")
    }
    this.updateStatusMessage("Generating secure link...", "info")
  }

  showAlreadyCompleted() {
    this.updateStatusMessage("✓ Task already completed", "success")
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = true
      this.verifyButtonTarget.textContent = "Completed"
      this.verifyButtonTarget.classList.add("bg-green-500")
    }
  }

  showSuccess(points) {
    this.updateStatusMessage(`✓ Verified! +${points} points earned`, "success")
    if (this.hasProgressIndicatorTarget) {
      this.progressIndicatorTarget.classList.add("hidden")
    }
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = true
      this.verifyButtonTarget.textContent = "Completed"
      this.verifyButtonTarget.classList.add("bg-green-500")
    }
  }

  showError(message) {
    this.updateStatusMessage(`✗ ${message}`, "error")
    if (this.hasProgressIndicatorTarget) {
      this.progressIndicatorTarget.classList.add("hidden")
    }
  }

  updateStatusMessage(message, type) {
    if (this.hasStatusMessageTarget) {
      this.statusMessageTarget.textContent = message
      this.statusMessageTarget.className = "status-message text-sm"
      
      switch (type) {
        case "success":
          this.statusMessageTarget.classList.add("text-green-500")
          break
        case "error":
          this.statusMessageTarget.classList.add("text-red-500")
          break
        case "info":
          this.statusMessageTarget.classList.add("text-blue-500")
          break
      }
    }
  }

  // CSRF Token helper
  getCSRFToken() {
    const meta = document.querySelector('meta[name="csrf-token"]')
    return meta ? meta.getAttribute('content') : ''
  }

  disconnect() {
    this.stopVerificationPolling()
  }
}