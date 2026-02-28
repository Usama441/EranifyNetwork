# Campaign Summary Preview System - Implementation Plan

## 📋 Overview

Campaign wizard ke summary card ko visual preview ke saath upgrade karna hai. Jab user koi platform select karega, us platform ka icon aur background image show hoga. Ye MVP approach hai - pehle hard-coded data se kaam karenge, baad mein database migration karenge.

---

## 🎯 Goal

Summary card ko `task_ui.html` jaisa beautiful visual card banana hai with:
- Platform-specific icon with gradient background
- Cover image / video thumbnail
- Dynamic preview based on selected platform

---

## 📁 Platform Data (Hard-coded MVP)

### Platform Icons & Colors

| Platform | Icon | Color/Gradient | Preview Type |
|----------|------|----------------|--------------|
| **YouTube** | youtube | #FF0000 (Red) | Video Thumbnail + Embed |
| **Instagram** | instagram | #E1306C → #F77737 (Pink-Orange) | Manual Image Upload |
| **TikTok** | music-2 | #69C9D0 → #EE1D52 (Cyan-Pink) | Manual Image Upload |
| **Facebook** | facebook | #1877F2 (Blue) | Manual Image Upload |
| **Twitter** | twitter | #1DA1F2 (Light Blue) | Manual Image Upload |
| **LinkedIn** | linkedin | #0A66C2 (Dark Blue) | Manual Image Upload |
| **Android** | smartphone | #3DDC84 (Green) | App Screenshot Upload |
| **iOS** | apple | #147EFB (Blue) | App Screenshot Upload |
| **Website** | globe | #6366F1 (Indigo) | Website Screenshot Upload |
| **Google Maps** | map-pin | #34A853 (Green) | Location Screenshot Upload |

---

## 🔧 Implementation Steps

### Phase 1: Create Platform Data Service (Hard-coded)

**File:** `app/services/platform_preview_service.rb`

```ruby
class PlatformPreviewService
  PLATFORM_DATA = {
    youtube: {
      name: 'YouTube',
      icon: 'youtube',
      color: '#FF0000',
      gradient: 'linear-gradient(135deg, #FF0000, #CC0000)',
      category: 'video',
      preview_type: 'embed'
    },
    instagram: {
      name: 'Instagram',
      icon: 'instagram',
      color: '#E1306C',
      gradient: 'linear-gradient(135deg, #E1306C, #F77737)',
      category: 'social',
      preview_type: 'image'
    },
    # ... more platforms
  }
  
  def self.get_platform_data(platform)
    PLATFORM_DATA[platform&.to_sym] || default_platform
  end
end
```

### Phase 2: Update Campaign Wizard Controller

Add platform data to wizard steps:

```ruby
def setup_campaign_data
  @platform = session[:campaign_platform]
  @platform_data = PlatformPreviewService.get_platform_data(@platform)
  # ... existing code
end
```

### Phase 3: Update Details Step

Add cover image upload field (for now, store in session as base64 or URL):

```erb
<!-- In details.html.erb -->
<div class="form-group">
  <label>Cover Image / Thumbnail</label>
  <input type="file" name="cover_image" accept="image/*">
</div>
```

### Phase 4: Redesign Summary Card

Complete redesign of `_wizard_layout.html.erb` summary section:

```erb
<div class="summary-preview-card">
  <!-- Banner/Image Section -->
  <div class="summary-banner">
    <%= render partial: 'shared/summary_preview', locals: { platform: @platform, platform_data: @platform_data } %>
  </div>
  
  <!-- Platform Icon -->
  <div class="platform-icon-container">
    <!-- Icon with gradient -->
  </div>
  
  <!-- Task Details -->
  <div class="summary-details">
    <!-- Title, types, budget etc -->
  </div>
</div>
```

### Phase 5: Create Summary Preview Partial

**File:** `app/views/shared/_summary_preview_card.html.erb`

Based on `task_ui.html` design:
- Banner image area (160px height)
- Platform icon overlapping banner
- Task title and description
- Stats (users, budget)

---

## 🎨 UI Components

### Summary Card Structure

```
┌─────────────────────────────────────────┐
│  ┌─────────────────────────────────┐    │
│  │                                 │    │
│  │     Banner / Video Preview      │    │  160px
│  │     (or placeholder gradient)   │    │
│  │                                 │    │
│  └─────────────────────────────────┘    │
│                                          │
│   ┌──────┐                               │
│   │ 🔴   │  Watch & Subscribe            │
│   │  YT  │  YouTube • Video              │
│   └──────┘                               │
│                                          │
│   ───────────────────────────────────    │
│                                          │
│   Task Types                             │
│   Subscribe, Like, Comment               │
│                                          │
│   ┌─────────────┐  ┌─────────────┐       │
│   │ 👥 1,000    │  │ 💰 5,000    │       │
│   │ Users       │  │ Points      │       │
│   └─────────────┘  └─────────────┘       │
│                                          │
│   ┌─────────────────────────────────┐    │
│   │        Create Campaign          │    │
│   └─────────────────────────────────┘    │
└─────────────────────────────────────────┘
```

---

## 📋 Files to Create/Modify

### New Files:
1. `app/services/platform_preview_service.rb` - Platform data service
2. `app/views/shared/_summary_preview_card.html.erb` - Preview card partial
3. `app/javascript/controllers/preview_upload_controller.js` - Image upload JS

### Modified Files:
1. `app/controllers/advertiser/campaign_wizard_controller.rb` - Add platform data
2. `app/views/advertiser/campaign_wizard/details.html.erb` - Add image upload
3. `app/views/advertiser/campaign_wizard/_wizard_layout.html.erb` - New summary design

---

## 🔄 Preview Types Implementation

### YouTube (Embed)
```erb
<% if platform == 'youtube' && video_id.present? %>
  <iframe src="https://www.youtube.com/embed/<%= video_id %>" />
<% end %>
```

### Apps (Image Upload)
```erb
<% if cover_image.present? %>
  <%= image_tag cover_image, class: 'summary-banner-img' %>
<% else %>
  <div class="placeholder-gradient" style="background: <%= platform_data[:gradient] %>">
    <!-- Upload prompt -->
  </div>
<% end %>
```

---

## ⏱️ Implementation Order

1. ✅ Create this plan document
2. [ ] Create PlatformPreviewService (hard-coded data)
3. [ ] Update wizard controller with platform data
4. [ ] Create summary preview card partial
5. [ ] Update wizard layout to use new preview card
6. [ ] Add image upload to details step
7. [ ] Add JavaScript for live preview
8. [ ] Test all platforms
9. [ ] Polish animations and hover effects

---

## 🚀 Future Enhancements (Post-MVP)

- [ ] Add cover_image to database (ActiveStorage)
- [ ] Add preview_data JSONB column
- [ ] Auto-fetch YouTube thumbnails from API
- [ ] Auto-generate website screenshots
- [ ] Instagram/TikTok API integration for previews