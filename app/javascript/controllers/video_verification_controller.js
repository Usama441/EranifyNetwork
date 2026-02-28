import { Controller } from "@hotwired/stimulus"

// Video Verification Controller for auto-verifying video watch tasks
// Handles YouTube Shorts and other video platforms

export default class extends Controller {
  static targets = [
    "video",
    "progressBar",
    "progressText",
    "statusMessage",
    "completeButton",
    "player"
  ]
  
  static values = {
    taskId: Number,
    videoId: String,
    videoPlatform: String,
    videoDuration: Number,
    startUrl: String,
    completeUrl: String,
    heartbeatUrl: String,
    statusUrl: String,
    deviceFingerprint: String
  }

  connect() {
    console.log("Video Verification Controller connected")
    this.sessionToken = null
    this.watchDuration = 0
    this.heartbeatInterval = null
    this.isWatching = false
    this.player = null
    
    // Check if already completed
    this.checkStatus()
  }

  disconnect() {
    this.stopHeartbeat()
    this.abandonSession()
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

  // Start video session when user clicks play
  async startSession() {
    if (this.sessionToken) return // Already started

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
        this.startHeartbeat()
        this.isWatching = true
        this.updateStatusMessage("Watching video...", "info")
        console.log("Video session started:", this.sessionToken)
      } else {
        this.showError(data.errors?.join(", ") || "Failed to start session")
      }
    } catch (error) {
      console.error("Failed to start session:", error)
      this.showError("Failed to start video session")
    }
  }

  // Complete video session
  async completeSession() {
    if (!this.sessionToken) {
      this.showError("No active session")
      return
    }

    this.stopHeartbeat()

    try {
      const response = await fetch(this.completeUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken,
          watch_duration: this.watchDuration,
          device_fingerprint: this.deviceFingerprintValue
        })
      })

      const data = await response.json()

      if (data.success) {
        this.showSuccess(data.points_awarded)
        this.dispatch("completed", { detail: { points: data.points_awarded } })
      } else {
        this.showError(data.errors?.join(", ") || "Verification failed")
      }
    } catch (error) {
      console.error("Failed to complete session:", error)
      this.showError("Failed to complete verification")
    }
  }

  // Heartbeat to track watching
  startHeartbeat() {
    this.heartbeatInterval = setInterval(async () => {
      if (!this.isWatching || !this.sessionToken) return

      try {
        const response = await fetch(this.heartbeatUrlValue, {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-CSRF-Token': this.getCSRFToken()
          },
          body: JSON.stringify({
            session_token: this.sessionToken,
            increment: 5,
            device_fingerprint: this.deviceFingerprintValue
          })
        })

        const data = await response.json()

        if (data.success) {
          this.watchDuration = data.watch_duration
          this.updateProgress(data.watch_percentage)
        }
      } catch (error) {
        console.error("Heartbeat failed:", error)
      }
    }, 5000) // Every 5 seconds
  }

  stopHeartbeat() {
    if (this.heartbeatInterval) {
      clearInterval(this.heartbeatInterval)
      this.heartbeatInterval = null
    }
  }

  // Abandon session if user leaves
  async abandonSession() {
    if (!this.sessionToken) return

    try {
      await fetch(this.completeUrlValue.replace('complete', 'abandon'), {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken()
        },
        body: JSON.stringify({
          session_token: this.sessionToken
        })
      })
    } catch (error) {
      console.error("Failed to abandon session:", error)
    }
  }

  // YouTube Player Events
  onYouTubeReady(event) {
    this.player = event.target
    console.log("YouTube player ready")
  }

  onYouTubeStateChange(event) {
    // YT.PlayerState: -1 (unstarted), 0 (ended), 1 (playing), 2 (paused), 3 (buffering), 5 (video cued)
    switch (event.data) {
      case 1: // Playing
        this.startSession()
        this.isWatching = true
        break
      case 2: // Paused
        this.isWatching = false
        break
      case 0: // Ended
        this.isWatching = false
        this.watchDuration = this.videoDurationValue
        this.completeSession()
        break
    }
  }

  // Progress updates
  updateProgress(percentage) {
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${Math.min(percentage, 100)}%`
    }
    
    if (this.hasProgressTextTarget) {
      this.progressTextTarget.textContent = `${Math.round(percentage)}% watched`
    }

    // Check if video is complete
    if (percentage >= 95 && !this.completionTriggered) {
      this.completionTriggered = true
      this.completeSession()
    }
  }

  // UI Updates
  showAlreadyCompleted() {
    this.updateStatusMessage("✓ Task already completed", "success")
    if (this.hasCompleteButtonTarget) {
      this.completeButtonTarget.disabled = true
      this.completeButtonTarget.textContent = "Completed"
    }
  }

  showSuccess(points) {
    this.updateStatusMessage(`✓ Verified! +${points} points earned`, "success")
    if (this.hasCompleteButtonTarget) {
      this.completeButtonTarget.disabled = true
      this.completeButtonTarget.textContent = "Completed"
      this.completeButtonTarget.classList.add("bg-green-500")
    }
  }

  showError(message) {
    this.updateStatusMessage(`✗ ${message}`, "error")
  }

  updateStatusMessage(message, type) {
    if (this.hasStatusMessageTarget) {
      this.statusMessageTarget.textContent = message
      this.statusMessageTarget.className = "status-message"
      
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
}