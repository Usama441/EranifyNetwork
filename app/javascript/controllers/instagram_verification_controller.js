import { Controller } from "@hotwired/stimulus"

// Handles Instagram follow verification with screenshot upload
export default class extends Controller {
  static targets = ["form", "fileInput", "preview", "previewContainer", "submitBtn", "loading", "error", "dropzone"]
  static values = {
    taskId: Number,
    maxFileSize: { type: Number, default: 5 * 1024 * 1024 }, // 5MB
    allowedTypes: { type: Array, default: ['image/jpeg', 'image/png', 'image/webp'] }
  }

  connect() {
    this.isUploading = false
  }

  // Handle file selection via click
  selectFile(event) {
    event.preventDefault()
    this.fileInputTarget.click()
  }

  // Handle file input change
  fileSelected(event) {
    const file = event.target.files[0]
    if (file) {
      this.validateAndPreview(file)
    }
  }

  // Handle drag and drop
  dragOver(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.add('border-purple-500', 'bg-purple-50')
  }

  dragLeave(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.remove('border-purple-500', 'bg-purple-50')
  }

  drop(event) {
    event.preventDefault()
    event.stopPropagation()
    this.dropzoneTarget.classList.remove('border-purple-500', 'bg-purple-50')

    const file = event.dataTransfer.files[0]
    if (file) {
      // Create a new FileList-like object and assign to file input
      const dataTransfer = new DataTransfer()
      dataTransfer.items.add(file)
      this.fileInputTarget.files = dataTransfer.files
      
      this.validateAndPreview(file)
    }
  }

  // Validate file and show preview
  validateAndPreview(file) {
    this.clearError()

    // Validate file type
    if (!this.allowedTypesValue.includes(file.type)) {
      this.showError('Please upload a valid image file (JPG, PNG, or WebP)')
      return
    }

    // Validate file size
    if (file.size > this.maxFileSizeValue) {
      this.showError('File size must be less than 5MB')
      return
    }

    // Show preview
    this.showPreview(file)
    
    // Enable submit button
    this.submitBtnTarget.disabled = false
    this.submitBtnTarget.classList.remove('opacity-50', 'cursor-not-allowed')
  }

  // Show image preview
  showPreview(file) {
    const reader = new FileReader()
    
    reader.onload = (e) => {
      this.previewTarget.src = e.target.result
      this.previewContainerTarget.classList.remove('hidden')
      this.dropzoneTarget.classList.add('hidden')
    }
    
    reader.readAsDataURL(file)
  }

  // Clear selected file
  clearFile(event) {
    if (event) event.preventDefault()
    
    this.fileInputTarget.value = ''
    this.previewTarget.src = ''
    this.previewContainerTarget.classList.add('hidden')
    this.dropzoneTarget.classList.remove('hidden')
    this.submitBtnTarget.disabled = true
    this.submitBtnTarget.classList.add('opacity-50', 'cursor-not-allowed')
    this.clearError()
  }

  // Handle form submission
  submit(event) {
    if (this.isUploading) {
      event.preventDefault()
      return
    }

    const file = this.fileInputTarget.files[0]
    if (!file) {
      event.preventDefault()
      this.showError('Please select a screenshot to upload')
      return
    }

    this.isUploading = true
    this.showLoading()
  }

  // Show loading state
  showLoading() {
    this.submitBtnTarget.disabled = true
    this.submitBtnTarget.innerHTML = `
      <svg class="animate-spin -ml-1 mr-2 h-4 w-4 text-white inline" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
      </svg>
      Verifying...
    `
    this.loadingTarget.classList.remove('hidden')
  }

  // Hide loading state
  hideLoading() {
    this.isUploading = false
    this.loadingTarget.classList.add('hidden')
    this.submitBtnTarget.disabled = false
    this.submitBtnTarget.innerHTML = `
      <svg class="w-5 h-5 mr-2" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M5 13l4 4L19 7"></path>
      </svg>
      Submit Verification
    `
  }

  // Show error message
  showError(message) {
    this.errorTarget.textContent = message
    this.errorTarget.classList.remove('hidden')
    
    // Auto-hide after 5 seconds
    setTimeout(() => {
      this.clearError()
    }, 5000)
  }

  // Clear error message
  clearError() {
    this.errorTarget.textContent = ''
    this.errorTarget.classList.add('hidden')
  }

  // Handle paste from clipboard
  paste(event) {
    const items = event.clipboardData?.items
    if (!items) return

    for (let i = 0; i < items.length; i++) {
      if (items[i].type.indexOf('image') !== -1) {
        const file = items[i].getAsFile()
        if (file) {
          // Create a new FileList-like object
          const dataTransfer = new DataTransfer()
          dataTransfer.items.add(file)
          this.fileInputTarget.files = dataTransfer.files
          
          this.validateAndPreview(file)
        }
        break
      }
    }
  }
}