class Platform < ApplicationRecord
  # Associations
  has_many :task_actions, dependent: :destroy
  
  # Scopes
  scope :active, -> { where(active: true).order(:sort_order) }
  scope :ordered, -> { order(:sort_order) }
  
  # Validations
  validates :name, presence: true, uniqueness: true
  validates :display_name, presence: true, uniqueness: true
  
  # Callbacks
  before_save :downcase_name
  
  # Instance methods
  def available_actions
    task_actions.active
  end

  # Class methods
  def self.for_select
    active.pluck(:display_name, :name)
  end
  
  def self.seed_data
    return if Platform.exists?
    
    platforms_data = [
      {
        name: 'instagram',
        display_name: 'Instagram',
        gradient: 'linear-gradient(45deg, #f09433, #e6683c, #dc2743, #cc2366, #bc1888)',
        color: '#e1306c',
        sort_order: 1,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><rect x="2" y="2" width="20" height="20" rx="5"/><path d="M16 11.37A4 4 0 1112.63 8a4 4 0 013.37 3.37z"/><line x1="17.5" y1="6.5" x2="17.51" y2="6.5"/></svg>'
      },
      {
        name: 'tiktok',
        display_name: 'TikTok',
        gradient: 'linear-gradient(135deg, #69C9D0, #EE1D52)',
        color: '#69c9d0',
        sort_order: 2,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M19.59 6.69a4.83 4.83 0 01-3.77-4.25V2h-3.45v13.67a2.89 2.89 0 01-5.2 1.74 2.89 2.89 0 012.31-4.64 2.93 2.93 0 01.88.13V9.4a6.84 6.84 0 00-1-.05A6.33 6.33 0 005 20.1a6.34 6.34 0 0010.86-4.43v-7a8.16 8.16 0 004.77 1.52v-3.4a4.85 4.85 0 01-1-.1z"/></svg>'
      },
      {
        name: 'youtube',
        display_name: 'YouTube',
        gradient: '#FF0000',
        color: '#ff0000',
        sort_order: 3,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M23.498 6.186a3.016 3.016 0 00-2.122-2.136C19.505 3.545 12 3.545 12 3.545s-7.505 0-9.377.505A3.017 3.017 0 00.502 6.186C0 8.07 0 12 0 12s0 3.93.502 5.814a3.016 3.016 0 002.122 2.136c1.871.505 9.376.505 9.376.505s7.505 0 9.377-.505a3.015 3.015 0 002.122-2.136C24 15.93 24 12 24 12s0-3.93-.502-5.814zM9.545 15.568V8.432L15.818 12l-6.273 3.568z"/></svg>'
      },
      {
        name: 'facebook',
        display_name: 'Facebook',
        gradient: '#1877F2',
        color: '#1877f2',
        sort_order: 4,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/></svg>'
      },
      {
        name: 'twitter',
        display_name: 'X (Twitter)',
        gradient: '#000',
        color: '#1da1f2',
        sort_order: 5,
        icon_svg: '<svg width="20" height="20" viewBox="0 0 24 24" fill="white"><path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/></svg>'
      },
      {
        name: 'linkedin',
        display_name: 'LinkedIn',
        gradient: '#0A66C2',
        color: '#0A66C2',
        sort_order: 6,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433c-1.144 0-2.063-.926-2.063-2.065 0-1.138.92-2.063 2.063-2.063 1.14 0 2.064.925 2.064 2.063 0 1.139-.925 2.065-2.064 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z"/></svg>'
      },
      {
        name: 'website',
        display_name: 'Website',
        gradient: 'linear-gradient(135deg, #3b82f6, #8b5cf6)',
        color: '#3b82f6',
        sort_order: 7,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 014 10 15.3 15.3 0 01-4 10 15.3 15.3 0 01-4-10 15.3 15.3 0 014-10z"/></svg>'
      },
      {
        name: 'android',
        display_name: 'Android',
        gradient: '#3DDC84',
        color: '#3ddc84',
        sort_order: 8,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M17.523 15.341a.857.857 0 01-.857.857h-.341a.857.857 0 01-.857-.857v-5.143a.857.857 0 01.857-.857h.341a.857.857 0 01.857.857v5.143zm-9.791 0a.857.857 0 01-.857.857h-.341a.857.857 0 01-.857-.857v-5.143a.857.857 0 01.857-.857h.341a.857.857 0 01.857.857v5.143zm9.058-9.09l1.513-2.626a.341.341 0 00-.592-.34l-1.534 2.66a9.257 9.257 0 00-7.677 0L6.966 3.285a.341.341 0 00-.592.34l1.513 2.626A8.571 8.571 0 003 13.713h18a8.571 8.571 0 00-5.21-7.462z"/></svg>'
      },
      {
        name: 'ios',
        display_name: 'iOS',
        gradient: 'linear-gradient(135deg, #555, #000)',
        color: '#147efb',
        sort_order: 9,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="white"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M13 3.5c.73-.83 1.94-1.46 2.94-1.5.13 1.17-.34 2.35-1.04 3.19-.69.85-1.83 1.51-2.95 1.42-.15-1.15.41-2.35 1.05-3.11z"/></svg>'
      },
      {
        name: 'google_maps',
        display_name: 'Google Maps',
        gradient: '#34A853',
        color: '#34A853',
        sort_order: 10,
        icon_svg: '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0118 0z"/><circle cx="12" cy="10" r="3"/></svg>'
      }
    ]
    
    platforms_data.each do |data|
      create!(data)
    end
  end
  
  private
  
  def downcase_name
    self.name = name.downcase if name.present?
  end
end