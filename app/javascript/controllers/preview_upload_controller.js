import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="preview-upload"
export default class extends Controller {
  static targets = [
    "uploadArea", 
    "fileInput", 
    "placeholder", 
    "preview", 
    "previewImage", 
    "coverImageUrl"
  ]

  connect() {
    console.log("Preview upload controller connected")
    
    // Add click handler to upload area
    if (this.hasUploadAreaTarget) {
      this.uploadAreaTarget.addEventListener('click', (e) => {
        if (e.target.tagName !== 'BUTTON') {
          this.fileInputTarget.click()
        }
      })
      
      // Drag and drop handlers
      this.uploadAreaTarget.addEventListener('dragover', (e) => {
        e.preventDefault()
        this.uploadAreaTarget.classList.add('dragover')
      })
      
      this.uploadAreaTarget.addEventListener('dragleave', (e) => {
        e.preventDefault()
        this.uploadAreaTarget.classList.remove('dragover')
      })
      
      this.uploadAreaTarget.addEventListener('drop', (e) => {
        e.preventDefault()
        this.uploadAreaTarget.classList.remove('dragover')
        
        const files = e.dataTransfer.files
        if (files.length > 0 && files[0].type.startsWith('image/')) {
          this.processFile(files[0])
        }
      })
    }
  }

  handleFileSelect(event) {
    const file = event.target.files[0]
    if (file) {
      this.processFile(file)
    }
  }

  processFile(file) {
    // Validate file size (max 5MB)
    if (file.size > 5 * 1024 * 1024) {
      alert('File size must be less than 5MB')
      return
    }
    
    // Validate file type
    if (!file.type.startsWith('image/')) {
      alert('Please select an image file')
      return
    }
    
    // Read file and show preview
    const reader = new FileReader()
    
    reader.onload = (e) => {
      const dataUrl = e.target.result
      
      // Update preview image
      if (this.hasPreviewImageTarget) {
        this.previewImageTarget.src = dataUrl
      }
      
      // Update hidden field with base64 data
      if (this.hasCoverImageUrlTarget) {
        this.coverImageUrlTarget.value = dataUrl
      }
      
      // Show preview, hide placeholder
      this.showPreview()
      
      // Update summary card in sidebar
      this.updateSummaryCard(dataUrl)
    }
    
    reader.readAsDataURL(file)
  }

  removeImage(event) {
    event.stopPropagation()
    
    // Clear file input
    if (this.hasFileInputTarget) {
      this.fileInputTarget.value = ''
    }
    
    // Clear hidden field
    if (this.hasCoverImageUrlTarget) {
      this.coverImageUrlTarget.value = ''
    }
    
    // Show placeholder, hide preview
    this.showPlaceholder()
    
    // Update summary card
    this.updateSummaryCard(null)
  }

  showPreview() {
    if (this.hasPlaceholderTarget) {
      this.placeholderTarget.style.display = 'none'
    }
    if (this.hasPreviewTarget) {
      this.previewTarget.style.display = 'block'
    }
  }

  showPlaceholder() {
    if (this.hasPlaceholderTarget) {
      this.placeholderTarget.style.display = 'block'
    }
    if (this.hasPreviewTarget) {
      this.previewTarget.style.display = 'none'
    }
  }

  updateSummaryCard(imageUrl) {
    // Find the summary card in the sidebar
    const summaryCard = document.querySelector('.summary-preview-card')
    if (!summaryCard) return
    
    const banner = summaryCard.querySelector('.summary-banner')
    if (!banner) return
    
    // Find or create the image element
    let bannerImg = banner.querySelector('img.summary-cover-img')
    
    if (imageUrl) {
      if (!bannerImg) {
        // Remove placeholder if exists
        const placeholder = banner.querySelector('div[style*="gradient"]')
        if (placeholder) {
          placeholder.remove()
        }
        
        // Create image element
        bannerImg = document.createElement('img')
        bannerImg.className = 'summary-cover-img'
        bannerImg.style.cssText = 'width: 100%; height: 100%; object-fit: cover; transition: transform 0.6s cubic-bezier(0.16, 1, 0.3, 1);'
        banner.insertBefore(bannerImg, banner.firstChild)
      }
      
      bannerImg.src = imageUrl
      bannerImg.alt = 'Campaign Cover'
    } else {
      // Remove image if exists
      if (bannerImg) {
        bannerImg.remove()
      }
      
      // The placeholder gradient will show automatically from the partial
      // Refresh the page to show the gradient placeholder
      // Or we could recreate the gradient element here
    }
  }

  updateTitle(event) {
    const title = event.target.value
    
    // Use ID-based selection for better reliability
    const titleElement = document.getElementById('summary_title')
    if (titleElement) {
      titleElement.textContent = title || 'Campaign Title'
    }
    
    // Also try to find in modal preview
    const modalTitle = document.getElementById('exitModalTitle')
    if (modalTitle) {
      modalTitle.textContent = title || 'Untitled Campaign'
    }
  }

  updateLink(event) {
    const link = event.target.value
    
    // Update link preview in summary card
    const linkElement = document.getElementById('summary_link')
    const linkContainer = document.getElementById('summary_link_container')
    
    if (linkElement && linkContainer) {
      if (link) {
        linkElement.textContent = link.length > 50 ? link.substring(0, 50) + '...' : link
        linkElement.href = link
        linkContainer.style.display = 'block'
      } else {
        linkContainer.style.display = 'none'
      }
    }
    
    // Check if it's a YouTube URL and try to extract video ID
    if (link && link.includes('youtube')) {
      this.extractYouTubeThumbnail(link)
    }
  }

  extractYouTubeThumbnail(url) {
    const patterns = [
      /(?:youtube\.com\/watch\?v=|youtu\.be\/|youtube\.com\/embed\/)([^&\?\/]+)/,
      /youtube\.com\/v\/([^&\?\/]+)/
    ]
    
    let videoId = null
    patterns.forEach(pattern => {
      const match = url.match(pattern)
      if (match) {
        videoId = match[1]
      }
    })
    
    if (videoId) {
      const thumbnailUrl = `https://img.youtube.com/vi/${videoId}/maxresdefault.jpg`
      
      // Update the preview card in sidebar
      this.updateSummaryCard(thumbnailUrl)
      
      // Also update the hidden field so it gets submitted with the form
      if (this.hasCoverImageUrlTarget) {
        this.coverImageUrlTarget.value = thumbnailUrl
      }
    }
  }
}

// String truncate helper
String.prototype.truncate = function(length) {
  if (this.length <= length) return this
  return this.substring(0, length) + '...'
}