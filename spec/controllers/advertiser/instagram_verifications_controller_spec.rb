# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Advertiser::InstagramVerificationsController, type: :controller do
  let(:advertiser) { create(:user, :advertiser) }
  let(:earner) { create(:user, :earner) }
  let(:task) { create(:task, advertiser: advertiser) }
  let(:task_completion) { create(:task_completion, task: task, user: earner, status: 'pending') }
  let!(:verification) { create(:instagram_verification, task_completion: task_completion, review_status: 'pending') }

  describe 'POST #reject' do
    context 'when authenticated as advertiser' do
      before { sign_in advertiser, scope: :user }

      context 'when verification is pending review' do
        it 'successfully rejects the verification' do
          post :reject, params: { id: verification.id, reason: 'Invalid screenshot' }

          verification.reload
          expect(verification.review_status).to eq('rejected')
          expect(verification.error_message).to eq('Invalid screenshot')
          expect(verification.reviewer).to eq(advertiser)
          expect(verification.reviewed_at).to be_present

          expect(response).to redirect_to(advertiser_instagram_verifications_path)
          expect(flash[:notice]).to eq('Verification rejected.')
        end

        it 'rejects the associated task completion' do
          post :reject, params: { id: verification.id, reason: 'Invalid proof' }

          task_completion.reload
          expect(task_completion.status).to eq('rejected')
          expect(task_completion.rejection_reason).to eq('Invalid proof')
          expect(task_completion.reviewer).to eq(advertiser)
        end

        it 'uses default reason when not provided' do
          post :reject, params: { id: verification.id }

          verification.reload
          expect(verification.error_message).to eq('Manual rejection by advertiser')
        end

        context 'with JSON format' do
          it 'returns success JSON response' do
            post :reject, params: { id: verification.id, reason: 'Test reason' }, format: :json

            expect(response).to have_http_status(:ok)
            json_response = JSON.parse(response.body)
            expect(json_response['success']).to be true
            expect(json_response['message']).to eq('Verification rejected')
          end
        end
      end

      context 'when verification is not pending review' do
        before { verification.update!(review_status: 'approved') }

        it 'fails to reject and redirects with alert' do
          post :reject, params: { id: verification.id }

          expect(response).to redirect_to(advertiser_instagram_verifications_path)
          expect(flash[:alert]).to eq('Verification is not pending review')
        end

        context 'with JSON format' do
          it 'returns error JSON response' do
            post :reject, params: { id: verification.id }, format: :json

            expect(response).to have_http_status(:unprocessable_entity)
            json_response = JSON.parse(response.body)
            expect(json_response['success']).to be false
            expect(json_response['error']).to eq('Verification is not pending review')
          end
        end
      end

      context 'when task completion is not pending' do
        before { task_completion.update_column(:status, 'approved') }

        it 'still updates the verification status' do
          post :reject, params: { id: verification.id }

          verification.reload
          expect(verification.review_status).to eq('rejected')
        end
      end

      context 'when advertiser does not own the task' do
        let(:other_advertiser) { create(:user, :advertiser) }
        let(:other_task) { create(:task, advertiser: other_advertiser) }
        let(:other_task_completion) { create(:task_completion, task: other_task, user: earner, status: 'pending') }
        let!(:other_verification) { create(:instagram_verification, task_completion: other_task_completion, review_status: 'pending') }

        it 'raises record not found' do
          expect {
            post :reject, params: { id: other_verification.id }
          }.to raise_error(ActiveRecord::RecordNotFound)
        end
      end
    end

    context 'when not authenticated' do
      it 'redirects to sign in' do
        post :reject, params: { id: verification.id }

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when authenticated as non-advertiser' do
      before { sign_in earner, scope: :user }

      it 'redirects to root path with alert' do
        post :reject, params: { id: verification.id }

        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('Access denied.')
      end
    end
  end

  describe 'POST #approve' do
    context 'when authenticated as advertiser' do
      before { sign_in advertiser, scope: :user }

      context 'when verification is pending review' do
        it 'successfully approves the verification' do
          post :approve, params: { id: verification.id }

          verification.reload
          expect(verification.review_status).to eq('approved')
          expect(verification.reviewer).to eq(advertiser)
          expect(verification.reviewed_at).to be_present

          expect(response).to redirect_to(advertiser_instagram_verifications_path)
          expect(flash[:notice]).to eq('Verification approved. Points awarded to user.')
        end

        it 'approves the associated task completion' do
          post :approve, params: { id: verification.id }

          task_completion.reload
          expect(task_completion.status).to eq('approved')
          expect(task_completion.points_awarded).to eq(task.reward_points)
          expect(task_completion.reviewer).to eq(advertiser)
        end
      end

      context 'when verification is not pending review' do
        before { verification.update!(review_status: 'rejected') }

        it 'fails to approve and redirects with alert' do
          post :approve, params: { id: verification.id }

          expect(response).to redirect_to(advertiser_instagram_verifications_path)
          expect(flash[:alert]).to eq('Verification is not pending review')
        end
      end
    end
  end

  describe 'GET #index' do
    context 'when authenticated as advertiser' do
      before { sign_in advertiser, scope: :user }
      
      it 'returns success for JSON format' do
        get :index, format: :json
        
        expect(response).to have_http_status(:ok)
      end
      
      it 'returns pending verifications in JSON response' do
        get :index, format: :json
        
        json_response = JSON.parse(response.body)
        expect(json_response).to have_key('pending_verifications')
      end
    end
    
    context 'when not authenticated' do
      it 'redirects to sign in' do
        get :index
        
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
  
  describe 'GET #show' do
    context 'when authenticated as advertiser' do
      before { sign_in advertiser, scope: :user }
      
      it 'returns verification JSON response' do
        get :show, params: { id: verification.id }, format: :json
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response['verification']).to be_present
      end
      
      it 'returns not found for other advertiser verification' do
        other_task = create(:task, advertiser: create(:user, :advertiser))
        other_completion = create(:task_completion, task: other_task, user: earner, status: 'pending')
        other_verification = create(:instagram_verification, task_completion: other_completion, review_status: 'pending')
        
        expect {
          get :show, params: { id: other_verification.id }, format: :json
        }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end
  
  describe 'ensure_advertiser!' do
    context 'when user is admin' do
      let(:admin) { create(:user, :admin) }
      
      before { sign_in admin, scope: :user }
      
      it 'allows access to index' do
        get :index, format: :json
        
        expect(response).to have_http_status(:ok)
      end
    end
    
    context 'when user is earner' do
      before { sign_in earner, scope: :user }
      
      it 'redirects with access denied' do
        get :index
        
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('Access denied.')
      end
    end
  end
end
