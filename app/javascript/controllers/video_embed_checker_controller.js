import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "status", "warning", "videoInfo"]
  
  static values = {
    checkUrl: String
  }
  
  connect() {
    this.checkTimeout = null
    this.lastCheckedUrl = null
  }
  
  disconnect() {
    if (this.checkTimeout) {
      clearTimeout(this.checkTimeout)
    }
  }
  
  checkEmbed(event) {
    const url = event.target.value.trim()
    
    // Clear previous timeout
    if (this.checkTimeout) {
      clearTimeout(this.checkTimeout)
    }
    
    // Reset status if empty
    if (!url) {
      this.hideAll()
      return
    }
    
    // Only check YouTube URLs
    if (!this.isYouTubeUrl(url)) {
      this.hideAll()
      return
    }
    
    // Debounce the check
    this.checkTimeout = setTimeout(() => {
      this.performCheck(url)
    }, 500)
  }
  
  isYouTubeUrl(url) {
    const patterns = [
      /youtube\.com\/watch\?v=/,
      /youtu\.be\//,
      /youtube\.com\/shorts\//,
      /youtube\.com\/embed\//
    ]
    return patterns.some(pattern => pattern.test(url))
  }
  
  async performCheck(url) {
    // Don't check same URL twice
    if (url === this.lastCheckedUrl) return
    this.lastCheckedUrl = url
    
    // Show loading state
    this.showLoading()
    
    try {
      const response = await fetch(this.checkUrlValue, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': this.getCSRFToken(),
          'Accept': 'application/json'
        },
        body: JSON.stringify({ url: url })
      })
      
      // Check if response is OK
      if (!response.ok) {
        console.error('Response not OK:', response.status, response.statusText)
        // Default to success - don't block user
        this.showSuccess({})
        return
      }
      
      const data = await response.json()
      
      if (data.success) {
        if (data.embeddable) {
          this.showSuccess(data)
        } else {
          this.showWarning(data)
        }
      } else {
        // API returned error - default to success to not block user
        console.warn('Embed check failed:', data.error)
        this.showSuccess({})
      }
    } catch (error) {
      console.error('Embed check error:', error)
      // Default to success on any error - don't block user from proceeding
      this.showSuccess({})
    }
  }
  
  showLoading() {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div style="display: flex; align-items: center; gap: 8px; padding: 12px; background: rgba(59, 130, 246, 0.1); border: 1px solid rgba(59, 130, 246, 0.2); border-radius: 8px;">
          <div style="width: 16px; height: 16px; border: 2px solid rgba(59, 130, 246, 0.3); border-top-color: #3b82f6; border-radius: 50%; animation: spin 1s linear infinite;"></div>
          <span style="color: #3b82f6; font-size: 0.8rem;">Checking video embed permission...</span>
        </div>
      `
      this.statusTarget.classList.remove('hidden')
    }
  }
  
  showSuccess(data) {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div style="padding: 12px; background: rgba(52, 211, 153, 0.1); border: 1px solid rgba(52, 211, 153, 0.2); border-radius: 8px;">
          <div style="display: flex; align-items: center; gap: 8px;">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#34d399" stroke-width="2">
              <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/>
              <polyline points="22 4 12 14.01 9 11.01"/>
            </svg>
            <div>
              <p style="color: #34d399; font-weight: 600; margin: 0; font-size: 0.85rem;">✓ Video is embeddable</p>
              ${data.duration ? `<p style="color: var(--color-text-muted); font-size: 0.75rem; margin: 4px 0 0 0;">Duration: ${data.duration}</p>` : ''}
            </div>
          </div>
        </div>
      `
      this.statusTarget.classList.remove('hidden')
    }
    
    if (this.hasWarningTarget) {
      this.warningTarget.classList.add('hidden')
    }
  }
  
  showWarning(data) {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div style="padding: 16px; background: rgba(239, 68, 68, 0.1); border: 1px solid rgba(239, 68, 68, 0.3); border-radius: 12px;">
          <div style="display: flex; align-items: flex-start; gap: 12px;">
            <div style="width: 40px; height: 40px; border-radius: 10px; background: rgba(239, 68, 68, 0.2); display: flex; align-items: center; justify-content: center; flex-shrink: 0;">
              <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2">
                <circle cx="12" cy="12" r="10"/>
                <line x1="12" y1="8" x2="12" y2="12"/>
                <line x1="12" y1="16" x2="12.01" y2="16"/>
              </svg>
            </div>
            <div>
              <p style="color: #ef4444; font-weight: 600; margin: 0 0 8px 0; font-size: 0.9rem;">⚠ This video doesn't allow embedding</p>
              <p style="color: var(--color-text-muted); font-size: 0.8rem; margin: 0 0 12px 0;">
                The video owner has disabled embedding. Please enable embedding or use a different video.
              </p>
              <div style="padding: 12px; background: rgba(0,0,0,0.2); border-radius: 8px;">
                <p style="color: var(--color-text-main); font-size: 0.75rem; font-weight: 600; margin: 0 0 8px 0;">How to enable embedding:</p>
                <ol style="color: var(--color-text-muted); font-size: 0.75rem; margin: 0; padding-left: 16px;">
                  <li>Go to YouTube Studio</li>
                  <li>Select your video</li>
                  <li>Click "Show more" in details</li>
                  <li>Check "Allow embedding" under License</li>
                </ol>
              </div>
            </div>
          </div>
        </div>
      `
      this.statusTarget.classList.remove('hidden')
    }
  }
  
  showError(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.innerHTML = `
        <div style="padding: 12px; background: rgba(251, 191, 36, 0.1); border: 1px solid rgba(251, 191, 36, 0.3); border-radius: 8px;">
          <p style="color: #fbbf24; font-size: 0.8rem; margin: 0;">
            ⚠ ${message}
          </p>
        </div>
      `
      this.statusTarget.classList.remove('hidden')
    }
  }
  
  hideAll() {
    if (this.hasStatusTarget) {
      this.statusTarget.classList.add('hidden')
    }
    if (this.hasWarningTarget) {
      this.warningTarget.classList.add('hidden')
    }
  }
  
  getCSRFToken() {
    const meta = document.querySelector('meta[name="csrf-token"]')
    return meta ? meta.getAttribute('content') : ''
  }
}

// Add spin animation
const style = document.createElement('style')
style.textContent = `
  @keyframes spin {
    from { transform: rotate(0deg); }
    to { transform: rotate(360deg); }
  }
`
document.head.appendChild(style)