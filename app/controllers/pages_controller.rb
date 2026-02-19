class PagesController < ApplicationController
  layout 'application'
  
  def landing
    @landing_page = true
    # Disable caching for landing page to ensure fresh content
    response.headers['Cache-Control'] = 'no-cache, no-store, must-revalidate'
    response.headers['Pragma'] = 'no-cache'
    response.headers['Expires'] = '0'
  end
end
