import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "modal", "player", "progress", "progressBar", "timer",
    "status", "warning", "closeBtn", "overlay", "loader", "successAlert"
  ]
  
  static values = {
    taskId: String,
    videoId: String,
    videoType: String,
    videoDuration: Number,
    requiredSeconds: Number,
    heartbeatInterval: Number,
    checkpointInterval: Number,
    maxCheckpoints: Number,
    startUrl: String,
    completeUrl: String,
    heartbeatUrl: String,
    seekUrl: String,
    checkpointUrl: String,
    abandonUrl: String
  }
  
  connect() {
    this.sessionToken = null
    this.player = null
    this.watchDuration = 0
    this.heartbeatCount = 0
    this.heartbeatTimer = null
    this.checkpointTimer = null
    this.isCompleted = false
    this.seekCount = 0
    this.maxSeeks = 3
    this.lastPlayerTime = 0
    this.playbackSpeed = 1
    this.isPlayerReady = false
    this.hasSeekedBackward = false
  }
  
  disconnect() {
    this.cleanup()
  }
  
  // ========================================
  // MODAL CONTROLS
  // ========================================
  
  open(event) {
    event.preventDefault()
    
    this.modalTarget.classList.remove("hidden")
    this.modalTarget.classList.add("flex")
    document.body.classList.add("overflow-hidden")
    
    // Start session
    this.startSession()
  }
  
  close(event) {
    if (event) event.preventDefault()
    
    if (this.isCompleted) {
      this.cleanup()
      this.modalTarget.classList.add("hidden")
      this.modalTarget.classList.remove("flex")
      document.body.classList.remove("overflow-hidden")
      
      // Reload page to show completion
      window.location.reload()
    } else if (confirm("Are you sure you want to close? Your progress will be lost.")) {
      this.abandonSession()
      this.cleanup()
      this.modalTarget.classList.add("hidden")
      this.modalTarget.classList.remove("flex")
      document.body.classList.remove("overflow-hidden")
    }
  }
  
  // ========================================
  // SESSION MANAGEMENT
  // ========================================
  
  async startSession() {
    try {
      this.showLoader()
      
      const response = await fetch(this.startUrlValue, {
        method: "POST",
        headers: this.headers()
      })
      
      const data = await response.json()
      
      if (data.success) {
        this.sessionToken = data.session_token
        this.videoDurationValue = data.video_duration || this.videoDurationValue
        this.requiredSecondsValue = data.required_seconds || this.requiredSecondsValue
        this.heartbeatIntervalValue = data.heartbeat_interval || 10000
        
        // Check for resumed session
        if (data.resumed && data.checkpoint) {
          this.handleResume(data.checkpoint)
        }
        
        this.loadYouTubeAPI()
      } else {
        this.showError(data.errors?.join(", ") || "Failed to start session")
      }
    } catch (error) {
      console.error("Session start error:", error)
      this.showError("Failed to start video session")
    }
  }
  
  async completeSession() {
    if (this.isCompleted) return
    
    this.isCompleted = true
    this.stopTimers()
    
    // Show loading state
    this.showProcessingLoader()
    
    try {
      const response = await fetch(this.completeUrlValue, {
        method: "POST",
        headers: this.headers(),
        body: JSON.stringify({
          session_token: this.sessionToken,
          watch_duration: this.watchDuration,
          device_fingerprint: this.getDeviceFingerprint()
        })
      })
      
      const data = await response.json()
      
      // Hide loading state
      this.hideProcessingLoader()
      
      if (data.success) {
        this.showSuccess(data.points_awarded, data.task_title)
        this.enableCloseButton()
      } else {
        this.showError(data.errors?.join(", ") || "Verification failed")
      }
    } catch (error) {
      console.error("Complete session error:", error)
      this.hideProcessingLoader()
      this.showError("Failed to complete verification")
    }
  }
  
  async abandonSession() {
    if (!this.sessionToken) return
    
    try {
      await fetch(this.abandonUrlValue, {
        method: "POST",
        headers: this.headers(),
        body: JSON.stringify({
          session_token: this.sessionToken
        })
      })
    } catch (error) {
      console.error("Abandon session error:", error)
    }
  }
  
  // ========================================
  // HEARTBEAT SYSTEM
  // ========================================
  
  startHeartbeat() {
    // For shorts or when heartbeat interval is null/0, use completion check every second
    if (this.videoTypeValue === "shorts" || !this.heartbeatIntervalValue || this.heartbeatIntervalValue <= 0) {
      // For shorts, just check completion every second
      this.heartbeatTimer = setInterval(() => {
        this.checkCompletion()
      }, 1000)
      return
    }
    
    const interval = this.heartbeatIntervalValue || 10000
    
    this.heartbeatTimer = setInterval(() => {
      this.sendHeartbeat()
    }, interval)
  }
  
  async sendHeartbeat() {
    if (!this.sessionToken || this.isCompleted) return
    
    try {
      // Increment should be 1 second per heartbeat for accurate tracking
      // The heartbeat interval determines how often we report, but we track real time
      const increment = 1  // Always increment by 1 second per heartbeat
      
      const response = await fetch(this.heartbeatUrlValue, {
        method: "POST",
        headers: this.headers(),
        body: JSON.stringify({
          session_token: this.sessionToken,
          increment: increment,
          device_fingerprint: this.getDeviceFingerprint()
        })
      })
      
      const data = await response.json()
      
      if (data.success) {
        this.watchDuration = data.watch_duration
        this.heartbeatCount++
        
        this.updateProgressUI()
        
        if (data.completed) {
          this.completeSession()
        }
      } else if (data.error === "Session expired") {
        this.showError("Session expired. Please try again.")
        this.cleanup()
      }
    } catch (error) {
      console.error("Heartbeat error:", error)
    }
  }
  
  // ========================================
  // SEEK DETECTION
  // ========================================
  
  setupSeekDetection() {
    if (!this.player) return
    
    this.player.addEventListener("onStateChange", (event) => {
      this.onPlayerStateChange(event)
    })
    
    // Track time changes for seek detection
    setInterval(() => {
      if (this.player && this.player.getPlayerState() === 1) { // Playing
        const currentTime = this.player.getCurrentTime()
        
        // Detect backward seek
        if (currentTime < this.lastPlayerTime - 2) {
          this.reportSeek("backward")
        }
        
        this.lastPlayerTime = currentTime
      }
    }, 1000)
  }
  
  async reportSeek(seekType) {
    this.seekCount++
    
    try {
      const response = await fetch(this.seekUrlValue, {
        method: "POST",
        headers: this.headers(),
        body: JSON.stringify({
          session_token: this.sessionToken,
          seek_type: seekType,
          seek_count: this.seekCount
        })
      })
      
      const data = await response.json()
      
      if (!data.success && data.violation) {
        this.flagSeekingViolation()
      } else if (data.warning) {
        this.showWarning(data.warning)
      }
    } catch (error) {
      console.error("Seek report error:", error)
    }
  }
  
  flagSeekingViolation() {
    this.cleanup()
    this.showError("Too many seeks detected. Task failed.")
  }
  
  // ========================================
  // CHECKPOINT SYSTEM (Long Videos)
  // ========================================
  
  startCheckpoints() {
    if (!this.checkpointIntervalValue || this.videoTypeValue === "shorts") return
    
    this.checkpointTimer = setInterval(() => {
      this.saveCheckpoint()
    }, this.checkpointIntervalValue * 1000)
  }
  
  async saveCheckpoint() {
    if (!this.sessionToken || !this.player || this.isCompleted) return
    
    try {
      const currentTime = this.player.getCurrentTime()
      const progressData = {
        percentage: this.watchDuration / this.videoDurationValue * 100,
        heartbeat_count: this.heartbeatCount
      }
      
      await fetch(this.checkpointUrlValue, {
        method: "POST",
        headers: this.headers(),
        body: JSON.stringify({
          session_token: this.sessionToken,
          current_time: currentTime,
          progress_percentage: progressData.percentage,
          heartbeat_count: progressData.heartbeat_count
        })
      })
    } catch (error) {
      console.error("Checkpoint error:", error)
    }
  }
  
  handleResume(checkpoint) {
    this.showWarning(`Resuming from ${this.formatTime(checkpoint.resume_time)}`)
    this.resumeTime = checkpoint.resume_time
  }
  
  // ========================================
  // YOUTUBE PLAYER
  // ========================================
  
  loadYouTubeAPI() {
    if (window.YT && window.YT.Player) {
      this.initPlayer()
    } else {
      const tag = document.createElement("script")
      tag.src = "https://www.youtube.com/iframe_api"
      const firstScriptTag = document.getElementsByTagName("script")[0]
      firstScriptTag.parentNode.insertBefore(tag, firstScriptTag)
      
      window.onYouTubeIframeAPIReady = () => {
        this.initPlayer()
      }
    }
  }
  
  initPlayer() {
    this.hideLoader()
    
    const playerVars = {
      autoplay: 0,
      controls: 1,
      disablekb: 1, // Disable keyboard shortcuts
      fs: 0, // Disable fullscreen
      modestbranding: 1,
      rel: 0,
      showinfo: 0,
      playsinline: 1
    }
    
    // For shorts, disable more controls
    if (this.videoTypeValue === "shorts") {
      playerVars.controls = 0
      playerVars.iv_load_policy = 3
    }
    
    this.player = new YT.Player(this.playerTarget, {
      videoId: this.videoIdValue,
      playerVars: playerVars,
      events: {
        onReady: (event) => this.onPlayerReady(event),
        onStateChange: (event) => this.onPlayerStateChange(event),
        onError: (event) => this.onPlayerError(event)
      }
    })
  }
  
  onPlayerReady(event) {
    this.isPlayerReady = true
    
    // Resume from checkpoint if available
    if (this.resumeTime) {
      event.target.seekTo(this.resumeTime, true)
      event.target.pauseVideo()
      this.showWarning("Click play to continue watching from where you left off")
    }
    
    this.setupSeekDetection()
    
    // Check playback speed
    this.monitorPlaybackSpeed()
  }
  
  onPlayerStateChange(event) {
    switch (event.data) {
      case YT.PlayerState.PLAYING:
        this.startHeartbeat()
        this.startCheckpoints()
        break
      case YT.PlayerState.PAUSED:
      case YT.PlayerState.ENDED:
        // Don't stop timers, let heartbeat continue
        break
    }
    
    if (event.data === YT.PlayerState.ENDED) {
      this.watchDuration = this.videoDurationValue
      this.completeSession()
    }
  }
  
  onPlayerError(event) {
    console.error("YouTube player error:", event.data)
    this.showError("Video playback error. Please try again.")
  }
  
  monitorPlaybackSpeed() {
    setInterval(() => {
      if (this.player && this.player.getPlaybackRate) {
        const currentRate = this.player.getPlaybackRate()
        if (currentRate > 1) {
          this.player.setPlaybackRate(1)
          this.showWarning("Playback speed must be normal (1x)")
        }
      }
    }, 5000)
  }
  
  // ========================================
  // PROGRESS TRACKING
  // ========================================
  
  updateProgressUI() {
    const percentage = Math.min((this.watchDuration / this.requiredSecondsValue) * 100, 100)
    
    if (this.progressBarTarget) {
      this.progressBarTarget.style.width = `${percentage}%`
    }
    
    if (this.timerTarget) {
      const remaining = Math.max(this.requiredSecondsValue - this.watchDuration, 0)
      this.timerTarget.textContent = this.formatTime(remaining)
    }
  }
  
  checkCompletion() {
    if (this.isCompleted || !this.player) return
    
    const currentTime = this.player.getCurrentTime()
    // Use fallback values if requiredSeconds is not set
    const requiredSeconds = this.requiredSecondsValue || this.videoDurationValue || 60
    
    if (currentTime >= requiredSeconds) {
      this.watchDuration = Math.floor(currentTime)
      this.completeSession()
    }
  }
  
  // ========================================
  // UI HELPERS
  // ========================================
  
  showLoader() {
    if (this.loaderTarget) {
      this.loaderTarget.classList.remove("hidden")
    }
  }
  
  hideLoader() {
    if (this.loaderTarget) {
      this.loaderTarget.classList.add("hidden")
    }
  }
  
  // Show processing loader after video completes
  showProcessingLoader() {
    if (this.statusTarget) {
      this.statusTarget.innerHTML = `
        <div class="flex flex-col items-center justify-center py-6">
          <div class="w-12 h-12 border-4 border-amber-500/20 border-t-amber-500 rounded-full animate-spin mb-3"></div>
          <p class="text-white font-medium">Processing your reward...</p>
          <p class="text-white/50 text-sm mt-1">Please wait</p>
        </div>
      `
    }
  }
  
  // Hide processing loader
  hideProcessingLoader() {
    // Loader will be replaced by success/error message
  }
  
  showSuccess(points, taskTitle = "this task") {
    if (this.statusTarget) {
      this.statusTarget.innerHTML = `
        <div class="video-success-container">
          <div class="success-confetti">
            <div class="confetti-piece"></div>
            <div class="confetti-piece"></div>
            <div class="confetti-piece"></div>
            <div class="confetti-piece"></div>
            <div class="confetti-piece"></div>
          </div>
          <div class="success-content">
            <div class="success-icon-wrapper">
              <svg class="success-checkmark" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3">
                <polyline points="20 6 9 17 4 12"></polyline>
              </svg>
            </div>
            <h3 class="success-title">Task Completed!</h3>
            <p class="success-points">+${points}</p>
            <p class="success-points-label">Points Earned</p>
            <div class="success-auto-close">
              <div class="auto-close-spinner"></div>
              <span class="auto-close-text">Auto closing in <span class="countdown">3</span>s</span>
            </div>
          </div>
        </div>
      `
    }
    
    // Make sure status section is visible
    if (this.statusTarget) {
      this.statusTarget.classList.remove('hidden')
    }
    
    this.enableCloseButton()
    
    // Start auto-close countdown
    this.startAutoCloseCountdown()
  }
  
  startAutoCloseCountdown() {
    let countdown = 3
    const countdownElement = this.statusTarget.querySelector('.countdown')
    
    const countdownInterval = setInterval(() => {
      countdown--
      if (countdownElement) {
        countdownElement.textContent = countdown
      }
      
      if (countdown <= 0) {
        clearInterval(countdownInterval)
        this.autoCloseModal()
      }
    }, 1000)
  }
  
  autoCloseModal() {
    this.cleanup()
    this.modalTarget.classList.add("hidden")
    this.modalTarget.classList.remove("flex")
    document.body.classList.remove("overflow-hidden")
    
    // Reload page to show completion
    window.location.reload()
  }
  
  showError(message) {
    if (this.warningTarget) {
      this.warningTarget.textContent = message
      this.warningTarget.classList.remove("hidden")
    }
  }
  
  showWarning(message) {
    if (this.warningTarget) {
      this.warningTarget.textContent = message
      this.warningTarget.classList.remove("hidden")
      
      setTimeout(() => {
        this.warningTarget.classList.add("hidden")
      }, 3000)
    }
  }
  
  enableCloseButton() {
    if (this.closeBtnTarget) {
      this.closeBtnTarget.disabled = false
      this.closeBtnTarget.classList.remove("opacity-30", "cursor-not-allowed")
      this.closeBtnTarget.classList.add("hover:text-white")
    }
  }
  
  formatTime(seconds) {
    const mins = Math.floor(seconds / 60)
    const secs = Math.floor(seconds % 60)
    return `${mins}:${secs.toString().padStart(2, "0")}`
  }
  
  // ========================================
  // UTILITIES
  // ========================================
  
  headers() {
    return {
      "Content-Type": "application/json",
      "X-CSRF-Token": this.getCSRFToken(),
      "Accept": "application/json"
    }
  }
  
  getCSRFToken() {
    const meta = document.querySelector('meta[name="csrf-token"]')
    return meta ? meta.getAttribute("content") : ""
  }
  
  getDeviceFingerprint() {
    return `${navigator.userAgent}-${screen.width}x${screen.height}`
  }
  
  stopTimers() {
    if (this.heartbeatTimer) {
      clearInterval(this.heartbeatTimer)
      this.heartbeatTimer = null
    }
    if (this.checkpointTimer) {
      clearInterval(this.checkpointTimer)
      this.checkpointTimer = null
    }
  }
  
  cleanup() {
    this.stopTimers()
    
    if (this.player && typeof this.player.destroy === "function") {
      this.player.destroy()
      this.player = null
    }
    
    this.sessionToken = null
    this.watchDuration = 0
    this.heartbeatCount = 0
    this.isCompleted = false
  }
}