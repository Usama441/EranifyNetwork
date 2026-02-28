# frozen_string_literal: true

module ControllerMacros
  def login_advertiser
    @request.env['devise.mapping'] = Devise.mappings[:user]
    @advertiser = create(:user, :advertiser)
    sign_in @advertiser
    @advertiser
  end

  def login_admin
    @request.env['devise.mapping'] = Devise.mappings[:user]
    @admin = create(:user, :admin)
    sign_in @admin
    @admin
  end

  def login_earner
    @request.env['devise.mapping'] = Devise.mappings[:user]
    @earner = create(:user, role: :earner)
    sign_in @earner
    @earner
  end
end