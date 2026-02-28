import { Controller } from "@hotwired/stimulus"

// Generic Task Verification Controller
// Handles all task types and routes to appropriate verification method

export default class extends Controller {
  static targets = [
    "container",
    "statusMessage",
    "verifyButton",
    "loadingSpinner"
  ]
  
  static values = {
    taskId: Number,
    verificationType: String,
    verificationData: Object,
    startUrl: String,
    completeUrl: String,
    statusUrl: String,
    deviceFingerprint: String
  }

  connect() {
    console.log("Task Verification Controller connected")
    this.verificationStarted = false
    this.verificationComplete = false
    this.checkStatus()
    this.generateDeviceFingerprint()
  }

  // Generate device fingerprint for fraud prevention
  async generateDeviceFingerprint() {
    if (this.deviceFingerprintValue) return

    try {
      const fingerprint = await this.createFingerprint()
      this.deviceFingerprintValue = fingerprint
    } catch (error) {
      console.error("Failed to generate fingerprint:", error)
      this.deviceFingerprintValue = this.generateSimpleFingerprint()
    }
  }

  // Create browser fingerprint
  async createFingerprint() {
    const components = []
    
    // Screen info
    components.push(`screen:${screen.width}x${screen.height}x${screen.colorDepth}`)
    
    // Timezone
    components.push(`tz:${Intl.DateTimeFormat().resolvedOptions().timeZone}`)
    
    // Language
    components.push(`lang:${navigator.language}`)
    
    // Platform
    components.push(`platform:${navigator.platform}`)
    
    // Canvas fingerprint
    try {
      const canvas = document.createElement('canvas')
      const ctx = canvas.getContext('2d')
      ctx.textBaseline = 'top'
      ctx.font = '14px Arial'
      ctx.fillText('fingerprint', 2, 2)
      components.push(`canvas:${canvas.toDataURL().slice(-50)}`)
    } catch (e) {
      // Canvas not available
    }

    // WebGL info
    try {
      const canvas = document.createElement('canvas')
      const gl = canvas.getContext('webgl')
      if (gl) {
        const debugInfo = gl.getExtension('WEBGL_debug_renderer_info')
        if (debugInfo) {
          components.push(`gl:${gl.getParameter(debugInfo.UNMASKED_VENDOR_WEBGL)}`)
        }
      }
    } catch (e) {
      // WebGL not available
    }

    // Hash the components
    const fingerprint = await this.hashString(components.join('|'))
    return fingerprint
  }

  // Simple fallback fingerprint
  generateSimpleFingerprint() {
    return `${screen.width}x${screen.height}-${navigator.platform}-${navigator.language}-${Date.now().toString(36)}`
  }

  // Hash string using SubtleCrypto
  async hashString(str) {
    const encoder = new TextEncoder()
    const data = encoder.encode(str)
    const hashBuffer = await crypto.subtle.digest('SHA-256', data)
    const hashArray = Array.from(new Uint8Array(hashBuffer))
    return hashArray.map(b => b.toString(16).padStart(2, '0')).join('').substring(0, 32)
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
        this.verificationComplete = true
      }
    } catch (error) {
      console.error("Status check failed:", error)
    }
  }

  // Start verification based on task type
  async startVerification(event) {
    if (event) event.preventDefault()
    
    if (this.verificationComplete || this.verificationStarted) return
    
    this.verificationStarted = true
    this.showLoading()

    switch (this.verificationTypeValue) {
      case 'auto_video':
        await this.startVideoVerification()
        break
      case 'website_click':
        await this.startWebsiteClickVerification()
        break
      case 'android_install':
        await this.startAndroidInstallVerification()
        break
      case 'manual':
        this.startManualVerification()
        break
      default:
        this.showError("Unknown verification type")
    }
  }

  // Video verification
  async startVideoVerification() {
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
        this.sessionToken = data.session_token
        this.updateStatusMessage("Video session started. Please watch the video completely.", "info")
        
        // Emit event for video player controller to handle
        this.dispatch("video:started", { 
          detail: { 
            sessionToken: this.sessionToken,
            videoData: this.verificationDataValue
          } 
        })
      } else {
        this.showError(data.errors?.join(", ") || "Failed to start video session")
        this.verificationStarted = false
      }
    } catch (error) {
      console.error("Video verification failed:", error)
      this.showError("Failed to start video verification")
      this.verificationStarted = false
    }
  }

  // Website click verification
  async startWebsiteClickVerification() {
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
        // Open tracking URL in new tab
        window.open(data.tracking_url, '_blank')
        this.updateStatusMessage("Link opened. Click verification in progress...", "info")
        
        // Start polling for verification
        this.startVerificationPolling()
      } else {
        this.showError(data.errors?.join(", ") || "Failed to generate tracking link")
        this.verificationStarted = false
      }
    } catch (error) {
      console.error("Website click verification failed:", error)
      this.showError("Failed to start click verification")
      this.verificationStarted = false
    }
  }

  // Android install verification
  async startAndroidInstallVerification() {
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
        this.installToken = data.install_token
        
        // Open Play Store or deep link
        const playStoreUrl = this.buildPlayStoreUrl(data.install_token)
        window.location.href = playStoreUrl
        
        this.updateStatusMessage("Redirecting to Play Store...", "info")
        this.startVerificationPolling()
      } else {
        this.showError(data.errors?.join(", ") || "Failed to generate install token")
        this.verificationStarted = false
      }
    } catch (error) {
      console.error("Android install verification failed:", error)
      this.showError("Failed to start install verification")
      this.verificationStarted = false
    }
  }

  // Manual verification - redirect to proof submission
  startManualVerification() {
    this.updateStatusMessage("This task requires manual verification. Please submit your proof.", "info")
    this.dispatch("manual:required", { detail: { taskId: this.taskIdValue } })
  }

  // Build Play Store URL with referrer
  buildPlayStoreUrl(installToken) {
    const packageName = this.verificationDataValue?.package_name || 'com.example.app'
    const referrer = `install_token=${installToken}&source=earnyfy&task_id=${this.taskIdValue}`
    return `market://details?id=${packageName}&referrer=${encodeURIComponent(referrer)}`
  }

  // Poll for verification status
  startVerificationPolling() {
    this.pollCount = 0
    this.maxPolls = 120 // Poll for up to 4 minutes

    this.pollInterval = setInterval(async () => {
      this.pollCount++

      if (this.pollCount > this.maxPolls) {
        this.stopVerificationPolling()
        this.showError("Verification timed out. Please try again.")
        this.verificationStarted = false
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
          this.verificationComplete = true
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

  // Complete verification (called by video controller or other sub-controllers)
  async completeVerification(verificationData = {}) {
    if (!this.sessionToken && !this.installToken) {
      this.showError("No active verification session")
      return
    }

    try {
      const response = await fetch(this.completeUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken,
          install_token: this.installToken,
          token: verificationData.token,
          watch_duration: verificationData.watchDuration,
          device_fingerprint: this.deviceFingerprintValue
        })
      })

      const data = await response.json()

      if (data.success) {
        this.showSuccess(data.points_awarded)
        this.verificationComplete = true
        this.dispatch("completed", { detail: { points: data.points_awarded } })
      } else {
        this.showError(data.errors?.join(", ") || "Verification failed")
      }
    } catch (error) {
      console.error("Complete verification failed:", error)
      this.showError("Failed to complete verification")
    }
  }

  // UI Updates
  showLoading() {
    if (this.hasLoadingSpinnerTarget) {
      this.loadingSpinnerTarget.classList.remove("hidden")
    }
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = true
      this.verifyButtonTarget.textContent = "Verifying..."
    }
  }

  showAlreadyCompleted() {
    this.updateStatusMessage("✓ Task already completed", "success")
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = true
      this.verifyButtonTarget.textContent = "Completed"
      this.verifyButtonTarget.classList.add("bg-green-500", "cursor-not-allowed")
    }
    if (this.hasLoadingSpinnerTarget) {
      this.loadingSpinnerTarget.classList.add("hidden")
    }
  }

  showSuccess(points) {
    this.updateStatusMessage(`✓ Verified! +${points} points earned`, "success")
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = true
      this.verifyButtonTarget.textContent = "Completed"
      this.verifyButtonTarget.classList.remove("bg-blue-500")
      this.verifyButtonTarget.classList.add("bg-green-500", "cursor-not-allowed")
    }
    if (this.hasLoadingSpinnerTarget) {
      this.loadingSpinnerTarget.classList.add("hidden")
    }
    
    // Show celebration animation
    this.showCelebration()
  }

  showError(message) {
    this.updateStatusMessage(`✗ ${message}`, "error")
    if (this.hasVerifyButtonTarget) {
      this.verifyButtonTarget.disabled = false
      this.verifyButtonTarget.textContent = "Try Again"
    }
    if (this.hasLoadingSpinnerTarget) {
      this.loadingSpinnerTarget.classList.add("hidden")
    }
    this.verificationStarted = false
  }

  updateStatusMessage(message, type) {
    if (this.hasStatusMessageTarget) {
      this.statusMessageTarget.textContent = message
      this.statusMessageTarget.className = "status-message text-sm font-medium"
      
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

  // Simple celebration effect
  showCelebration() {
    const container = this.hasContainerTarget ? this.containerTarget : this.element
    container.classList.add("animate-pulse")
    setTimeout(() => container.classList.remove("animate-pulse"), 1000)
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