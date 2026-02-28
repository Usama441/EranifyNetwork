require 'rails_helper'

RSpec.describe Advertiser::TasksController, type: :controller do
  let(:advertiser) { create(:advertiser) }
  let(:earner) { create(:user) }
  let!(:task) { create(:task, advertiser: advertiser) }

  describe 'GET #index' do
    context 'as authenticated advertiser' do
      before { sign_in advertiser, scope: :user }

      it 'returns a success response' do
        get :index
        expect(response).to be_successful
      end

      it 'assigns @tasks' do
        get :index
        expect(assigns(:tasks)).to be_present
      end

      it 'assigns @stats' do
        get :index
        expect(assigns(:stats)).to be_present
      end
    end

    context 'as unauthenticated user' do
      it 'redirects to login page' do
        get :index
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'as earner (non-advertiser)' do
      before { sign_in earner, scope: :user }

      it 'redirects to root path with alert' do
        get :index
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'GET #show' do
    context 'as authenticated advertiser' do
      before { sign_in advertiser, scope: :user }

      it 'returns a success response' do
        get :show, params: { id: 1 }
        expect(response).to be_successful
      end

      it 'assigns @task' do
        get :show, params: { id: 1 }
        expect(assigns(:task)).to be_present
      end
    end

    context 'as unauthenticated user' do
      it 'redirects to login page' do
        get :show, params: { id: 1 }
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end