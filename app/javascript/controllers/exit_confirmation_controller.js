import { Controller } from "@hotwired/stimulus"

// Platform data for icons
const PLATFORM_DATA = {
  youtube: {
    name: 'YouTube',
    gradient: '#FF0000',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M23.498 6.186a3.016 3.016 0 0 0-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 0 0 .502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 0 0 2.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 0 0 2.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z"/></svg>'
  },
  instagram: {
    name: 'Instagram',
    gradient: 'linear-gradient(45deg, #f09433, #e6683c, #dc2743, #cc2366, #bc1888)',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M12 2.163c3.204 0 3.584.012 4.85.07 3.252.148 4.771 1.691 4.919 4.919.058 1.265.069 1.645.069 4.849 0 3.205-.012 3.584-.069 4.849-.149 3.225-1.664 4.771-4.919 4.919-1.266.058-1.644.07-4.85.07-3.204 0-3.584-.012-4.849-.07-3.26-.149-4.771-1.699-4.919-4.92-.058-1.265-.07-1.644-.07-4.849 0-3.204.013-3.583.07-4.849.149-3.227 1.664-4.771 4.919-4.919 1.266-.057 1.645-.069 4.849-.069zm0-2.163c-3.259 0-3.667.014-4.947.072-4.358.2-6.78 2.618-6.98 6.98-.059 1.281-.073 1.689-.073 4.948 0 3.259.014 3.668.072 4.948.2 4.358 2.618 6.78 6.98 6.98 1.281.058 1.689.072 4.948.072 3.259 0 3.668-.014 4.948-.072 4.354-.2 6.782-2.618 6.979-6.98.059-1.28.073-1.689.073-4.948 0-3.259-.014-3.667-.072-4.947-.196-4.354-2.617-6.78-6.979-6.98-1.281-.059-1.69-.073-4.949-.073zm0 5.838c-3.403 0-6.162 2.759-6.162 6.162s2.759 6.163 6.162 6.163 6.162-2.759 6.162-6.163c0-3.403-2.759-6.162-6.162-6.162zm0 10.162c-2.209 0-4-1.79-4-4 0-2.209 1.791-4 4-4s4 1.791 4 4c0 2.21-1.791 4-4 4zm6.406-11.845c-.796 0-1.441.645-1.441 1.44s.645 1.44 1.441 1.44c.795 0 1.439-.645 1.439-1.44s-.644-1.44-1.439-1.44z"/></svg>'
  },
  tiktok: {
    name: 'TikTok',
    gradient: 'linear-gradient(135deg, #69C9D0, #EE1D52)',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M19.59 6.69a4.83 4.83 0 0 1-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 0 1-5.2 1.74 2.89 2.89 0 0 1 2.31-4.64 2.93 2.93 0 0 1 .88.13V9.4a6.84 6.84 0 0 0-1-.05A6.33 6.33 0 0 0 5 20.1a6.34 6.34 0 0 0 10.86-4.43v-7a8.16 8.16 0 0 0 4.77 1.52v-3.4a4.85 4.85 0 0 1-1-.1z"/></svg>'
  },
  facebook: {
    name: 'Facebook',
    gradient: '#1877F2',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/></svg>'
  },
  twitter: {
    name: 'X (Twitter)',
    gradient: '#000',
    icon: '<svg width="16" height="16" viewBox="0 0 24 24" fill="white"><path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/></svg>'
  },
  linkedin: {
    name: 'LinkedIn',
    gradient: '#0A66C2',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433c-1.144 0-2.063-.926-2.063-2.065 0-1.138.92-2.063 2.063-2.063 1.14 0 2.064.925 2.064 2.063 0 1.139-.925 2.065-2.064 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z"/></svg>'
  },
  website: {
    name: 'Website',
    gradient: 'linear-gradient(135deg, #6366F1, #4F46E5)',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>'
  },
  android: {
    name: 'Android',
    gradient: '#3DDC84',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M17.523 15.341a.857.857 0 0 1-.857.857h-.341a.857.857 0 0 1-.857-.857v-5.143a.857.857 0 0 1 .857-.857h.341a.857.857 0 0 1 .857.857v5.143zm-9.791 0a.857.857 0 0 1-.857.857h-.341a.857.857 0 0 1-.857-.857v-5.143a.857.857 0 0 1 .857-.857h.341a.857.857 0 0 1 .857.857v5.143zm9.058-9.09l1.513-2.626a.341.341 0 0 0-.592-.34l-1.534 2.66a9.257 9.257 0 0 0-7.677 0L6.966 3.285a.341.341 0 0 0-.592.34l1.513 2.626A8.571 8.571 0 0 0 3 13.713h18a8.571 8.571 0 0 0-5.21-7.462z"/></svg>'
  },
  ios: {
    name: 'iOS',
    gradient: 'linear-gradient(135deg, #555, #000)',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="white"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z"/></svg>'
  },
  google_maps: {
    name: 'Google Maps',
    gradient: '#34A853',
    icon: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>'
  }
}

export default class extends Controller {
  static values = {
    currentStep: String,
    checkSessionUrl: String,
    saveDraftUrl: String,
    discardUrl: String
  }
  
  connect() {
    console.log('Exit confirmation controller connected')
    this.hasUnsavedChanges = false
    this.pendingNavigation = null
    this.boundFormChangeListener = this.handleFormChange.bind(this)
    
    // Bind form change listeners immediately
    this.bindFormChangeListeners()
    
    // Listen for link clicks
    this.bindNavigationListeners()
    
    // Listen for browser back/forward and close
    window.addEventListener('beforeunload', this.handleBeforeUnload.bind(this))
    
    // Listen for custom form:changed event (from platform cards, etc.)
    this.boundFormChangedHandler = this.handleFormChange.bind(this)
    document.addEventListener('form:changed', this.boundFormChangedHandler)
  }
  
  disconnect() {
    window.removeEventListener('beforeunload', this.handleBeforeUnload.bind(this))
    this.unbindNavigationListeners()
    this.unbindFormChangeListeners()
  }
  
  // ============ FORM CHANGE DETECTION ============
  
  bindFormChangeListeners() {
    // Listen on all form inputs
    const inputs = document.querySelectorAll('input, textarea, select')
    inputs.forEach(input => {
      input.addEventListener('input', this.boundFormChangeListener)
      input.addEventListener('change', this.boundFormChangeListener)
    })
    
    // Listen on platform cards (custom radio buttons)
    const platformCards = document.querySelectorAll('.platform-card')
    platformCards.forEach(card => {
      card.addEventListener('click', () => {
        // Small delay to let the radio button change
        setTimeout(() => {
          this.handleFormChange()
          this.updatePreviewLive()
        }, 50)
      })
    })
    
    // Listen on task type cards (checkboxes)
    const taskTypeCards = document.querySelectorAll('.task-type-card')
    taskTypeCards.forEach(card => {
      card.addEventListener('click', () => {
        setTimeout(() => {
          this.handleFormChange()
          this.updatePreviewLive()
        }, 50)
      })
    })
  }
  
  unbindFormChangeListeners() {
    const inputs = document.querySelectorAll('input, textarea, select')
    inputs.forEach(input => {
      input.removeEventListener('input', this.boundFormChangeListener)
      input.removeEventListener('change', this.boundFormChangeListener)
    })
  }
  
  handleFormChange() {
    // Mark as having unsaved changes immediately
    this.hasUnsavedChanges = true
    console.log('Form changed - hasUnsavedChanges:', this.hasUnsavedChanges)
  }
  
  // ============ LIVE PREVIEW UPDATE ============
  
  updatePreviewLive() {
    // Get current form values
    const platform = document.querySelector('[name="platform"]:checked')?.value
    const title = document.getElementById('campaign_title')?.value
    const link = document.getElementById('campaign_link')?.value
    
    // Update preview card elements
    this.updatePreviewCard({ platform, title, link })
  }
  
  updatePreviewCard(data) {
    const { platform, title, link } = data
    
    // Update platform icon and name in preview
    const platformIcon = document.getElementById('summary_platform_icon')
    const platformName = document.getElementById('summary_platform')
    const titleEl = document.getElementById('summary_title')
    const linkEl = document.getElementById('summary_link')
    
    if (platform && PLATFORM_DATA[platform]) {
      const pData = PLATFORM_DATA[platform]
      if (platformIcon) {
        platformIcon.style.background = pData.gradient
        platformIcon.innerHTML = pData.icon
      }
      if (platformName) {
        platformName.textContent = pData.name
      }
    }
    
    if (title && titleEl) {
      titleEl.textContent = title
    }
    
    if (link && linkEl) {
      linkEl.textContent = link
      linkEl.href = link
    }
  }
  
  // ============ NAVIGATION HANDLING ============
  
  checkSessionData() {
    const platform = document.querySelector('[name="platform"]:checked')?.value
    const title = document.getElementById('campaign_title')?.value
    const taskTypes = document.querySelectorAll('[name="task_types[]"]:checked')
    
    if (platform || title || taskTypes.length > 0) {
      this.hasUnsavedChanges = true
    }
  }
  
  bindNavigationListeners() {
    // Intercept all link clicks except wizard navigation
    document.querySelectorAll('a[href]:not([data-turbo-method]):not([data-no-exit-confirm])').forEach(link => {
      if (!this.isWizardLink(link)) {
        link.addEventListener('click', this.handleLinkClick.bind(this))
      }
    })
  }
  
  unbindNavigationListeners() {
    document.querySelectorAll('a[href]').forEach(link => {
      link.removeEventListener('click', this.handleLinkClick.bind(this))
    })
  }
  
  isWizardLink(link) {
    return link.href.includes('/campaign_wizard') || 
           link.href.includes('/campaign_drafts') ||
           link.closest('.nav-dropdown-menu')?.previousElementSibling?.textContent?.includes('Campaigns')
  }
  
  handleLinkClick(e) {
    // Always check for changes first
    this.checkSessionData()
    
    if (!this.hasUnsavedChanges) return
    
    e.preventDefault()
    this.pendingNavigation = e.currentTarget.href
    this.showModal()
  }
  
  handleBeforeUnload(e) {
    this.checkSessionData()
    
    if (!this.hasUnsavedChanges) return
    
    e.preventDefault()
    e.returnValue = 'You have unsaved campaign data. Are you sure you want to leave?'
    return e.returnValue
  }
  
  // ============ MODAL HANDLING ============
  
  showModal() {
    const modal = document.getElementById('exitConfirmationModal')
    if (!modal) return
    
    // Update preview info
    this.updateModalPreview()
    
    // Show modal
    modal.classList.add('show')
    document.body.style.overflow = 'hidden'
  }
  
  hideModal() {
    const modal = document.getElementById('exitConfirmationModal')
    if (modal) {
      modal.classList.remove('show')
      document.body.style.overflow = ''
    }
    this.pendingNavigation = null
  }
  
  updateModalPreview() {
    const platformInput = document.querySelector('[name="platform"]:checked')
    const titleInput = document.getElementById('campaign_title')
    
    const platform = platformInput?.value
    const title = titleInput?.value
    
    const previewDiv = document.getElementById('exitModalPreview')
    const iconDiv = document.getElementById('exitModalPlatformIcon')
    const titleEl = document.getElementById('exitModalTitle')
    const platformEl = document.getElementById('exitModalPlatform')
    
    if (platform || title) {
      previewDiv.style.display = 'block'
      
      if (platform && PLATFORM_DATA[platform]) {
        const data = PLATFORM_DATA[platform]
        iconDiv.style.background = data.gradient
        iconDiv.innerHTML = data.icon
        platformEl.textContent = data.name
      } else {
        iconDiv.style.background = '#6b7280'
        iconDiv.innerHTML = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><circle cx="12" cy="12" r="10"/></svg>'
        platformEl.textContent = platform?.replace(/_/g, ' ').replace(/\b\w/g, l => l.toUpperCase()) || 'Unknown'
      }
      
      titleEl.textContent = title || 'Untitled Campaign'
    } else {
      previewDiv.style.display = 'none'
    }
  }
  
  // ============ BUTTON ACTIONS ============
  
  saveDraft() {
    console.log('saveDraft called')
    const currentStep = this.currentStepValue || 'platform'
    
    // First hide modal immediately for better UX
    this.hideModal()
    
    fetch('/advertiser/campaign_drafts', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': document.querySelector('[name="csrf-token"]')?.content || ''
      },
      body: JSON.stringify({
        current_step: currentStep
      })
    })
    .then(response => response.json())
    .then(data => {
      console.log('saveDraft response:', data)
      if (data.success) {
        this.hasUnsavedChanges = false
        
        // Show success notification
        this.showNotification('Draft saved successfully!', 'success')
        
        // Navigate
        if (this.pendingNavigation) {
          window.location.href = this.pendingNavigation
        }
      } else {
        this.showNotification('Failed to save draft. Please try again.', 'error')
      }
    })
    .catch(error => {
      console.error('Error saving draft:', error)
      this.showNotification('An error occurred. Please try again.', 'error')
    })
  }
  
  discardAndLeave() {
    console.log('discardAndLeave called')
    
    // First hide modal immediately
    this.hideModal()
    this.hasUnsavedChanges = false
    
    // Navigate immediately for better UX
    if (this.pendingNavigation) {
      window.location.href = this.pendingNavigation
      return
    }
    
    // Only call API if no navigation pending
    fetch('/advertiser/campaign_drafts/discard_current', {
      method: 'POST',
      headers: {
        'X-CSRF-Token': document.querySelector('[name="csrf-token"]')?.content || ''
      }
    })
    .then(response => response.json())
    .then(data => {
      console.log('discard response:', data)
    })
    .catch(error => {
      console.error('Error discarding:', error)
    })
  }
  
  cancelExit() {
    console.log('cancelExit called')
    this.hideModal()
  }
  
  showNotification(message, type) {
    // Create notification element
    const notification = document.createElement('div')
    notification.className = `notification notification-${type}`
    notification.style.cssText = `
      position: fixed;
      bottom: 20px;
      right: 20px;
      padding: 12px 20px;
      background: ${type === 'success' ? '#10B981' : '#EF4444'};
      color: white;
      border-radius: 8px;
      font-size: 0.875rem;
      z-index: 10000;
      animation: slideIn 0.3s ease;
    `
    notification.textContent = message
    document.body.appendChild(notification)
    
    setTimeout(() => {
      notification.remove()
    }, 3000)
  }
}