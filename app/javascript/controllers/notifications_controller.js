import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="notifications"
export default class extends Controller {
  static values = { 
    role: String  // 'advertiser' or 'earner'
  }
  static targets = ["list", "badge"]

  connect() {
    console.log("Notifications controller connected")
    this.subscribeToNotifications()
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribeToNotifications() {
    // Subscribe to ActionCable notifications channel
    const userId = this.getUserId()
    if (!userId) return

    // Use the consumer from the global ActionCable
    if (typeof App !== 'undefined' && App.cable) {
      this.subscription = App.cable.subscriptions.create(
        { channel: "NotificationsChannel" },
        {
          received: (data) => this.handleNotification(data),
          connected: () => console.log("Connected to NotificationsChannel"),
          disconnected: () => console.log("Disconnected from NotificationsChannel")
        }
      )
    }
  }

  getUserId() {
    // Get user ID from meta tag or data attribute
    const metaTag = document.querySelector('meta[name="user-id"]')
    return metaTag ? metaTag.content : null
  }

  handleNotification(data) {
    console.log("Received notification:", data)

    if (data.action === 'unread_count_update') {
      this.updateBadge(data.unread_count)
    } else {
      // New notification received
      this.prependNotification(data)
      this.updateBadge(data.unread_count)
      this.showToast(data)
    }
  }

  prependNotification(data) {
    const listEl = document.getElementById('notifications-list')
    if (!listEl) return

    // Create notification item HTML
    const notificationHtml = this.createNotificationHtml(data)
    
    // Check if we have the empty state
    const emptyState = listEl.querySelector('.text-center')
    if (emptyState) {
      emptyState.remove()
    }

    // Prepend to list
    const wrapper = document.createElement('div')
    wrapper.innerHTML = notificationHtml
    const notificationEl = wrapper.firstElementChild

    // Add animation
    notificationEl.style.opacity = '0'
    notificationEl.style.transform = 'translateY(-10px)'
    listEl.prepend(notificationEl)

    // Animate in
    requestAnimationFrame(() => {
      notificationEl.style.transition = 'all 0.3s ease'
      notificationEl.style.opacity = '1'
      notificationEl.style.transform = 'translateY(0)'
    })
  }

  createNotificationHtml(data) {
    return `
      <div class="notification-item p-4 border-b border-border hover:bg-surface-alt transition-colors cursor-pointer bg-primary/5"
           data-notification-id="${data.id}"
           onclick="handleNotificationClick(this, '${data.link || '#'}')">
        <div class="flex gap-3">
          <div class="w-10 h-10 rounded-full ${data.bg_class} flex items-center justify-center flex-shrink-0 ${data.text_class}">
            ${data.icon_svg}
          </div>
          <div class="flex-1 min-w-0">
            <div class="flex items-start justify-between gap-2">
              <p class="text-sm text-main font-medium">${data.title}</p>
              <span class="w-2 h-2 rounded-full bg-primary flex-shrink-0 mt-1.5"></span>
            </div>
            <p class="text-xs text-muted mt-1 line-clamp-2">${data.message}</p>
            <p class="text-xs text-muted mt-1">${data.time_ago || 'Just now'}</p>
          </div>
        </div>
      </div>
    `
  }

  updateBadge(count) {
    const badge = document.querySelector('.notification-badge')
    if (badge) {
      if (count > 0) {
        badge.style.display = 'flex'
        badge.textContent = count > 9 ? '9+' : count
      } else {
        badge.style.display = 'none'
      }
    }

    // Also update any other badge elements
    document.querySelectorAll('[data-notifications-target="badge"]').forEach(el => {
      if (count > 0) {
        el.style.display = 'flex'
        el.textContent = count > 9 ? '9+' : count
      } else {
        el.style.display = 'none'
      }
    })
  }

  showToast(data) {
    // Create toast notification
    const toast = document.createElement('div')
    toast.className = 'notification-toast'
    toast.innerHTML = `
      <div class="toast-content">
        <div class="toast-icon" style="color: ${data.color}">
          ${data.icon_svg}
        </div>
        <div class="toast-text">
          <strong>${data.title}</strong>
          <span>${data.message}</span>
        </div>
        <button class="toast-close" onclick="this.parentElement.parentElement.remove()">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
            <line x1="18" y1="6" x2="6" y2="18"/>
            <line x1="6" y1="6" x2="18" y2="18"/>
          </svg>
        </button>
      </div>
    `

    // Add styles for toast
    toast.style.cssText = `
      position: fixed;
      top: 20px;
      right: 20px;
      z-index: 9999;
      animation: slideInRight 0.3s ease;
    `

    // Add animation keyframes if not present
    if (!document.getElementById('notification-toast-styles')) {
      const style = document.createElement('style')
      style.id = 'notification-toast-styles'
      style.textContent = `
        @keyframes slideInRight {
          from {
            transform: translateX(100%);
            opacity: 0;
          }
          to {
            transform: translateX(0);
            opacity: 1;
          }
        }
        .notification-toast .toast-content {
          display: flex;
          align-items: center;
          gap: 12px;
          padding: 16px;
          background: var(--color-surface, #1a1a2e);
          border: 1px solid var(--color-border, #2d2d44);
          border-radius: 12px;
          box-shadow: 0 10px 40px rgba(0, 0, 0, 0.3);
          max-width: 360px;
        }
        .notification-toast .toast-icon {
          width: 40px;
          height: 40px;
          border-radius: 50%;
          background: var(--color-primary-10, rgba(59, 130, 246, 0.1));
          display: flex;
          align-items: center;
          justify-content: center;
          flex-shrink: 0;
        }
        .notification-toast .toast-text {
          display: flex;
          flex-direction: column;
          gap: 2px;
          flex: 1;
          min-width: 0;
        }
        .notification-toast .toast-text strong {
          font-size: 14px;
          color: var(--color-text-main, #fff);
        }
        .notification-toast .toast-text span {
          font-size: 12px;
          color: var(--color-text-muted, #888);
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .notification-toast .toast-close {
          background: none;
          border: none;
          color: var(--color-text-muted, #888);
          cursor: pointer;
          padding: 4px;
          border-radius: 4px;
          transition: all 0.15s;
        }
        .notification-toast .toast-close:hover {
          background: rgba(255, 255, 255, 0.1);
          color: var(--color-text-main, #fff);
        }
      `
      document.head.appendChild(style)
    }

    document.body.appendChild(toast)

    // Auto remove after 5 seconds
    setTimeout(() => {
      toast.style.animation = 'slideInRight 0.3s ease reverse'
      setTimeout(() => toast.remove(), 300)
    }, 5000)
  }
}