class Advertiser::SupportController < ApplicationController
  before_action :authenticate_user!
  before_action :ensure_advertiser!
  layout 'advertiser_dashboard'

  def index
    @tickets = support_tickets
    @faqs = frequently_asked_questions
  end

  def new
    @ticket = {}
  end

  def create
    # Create support ticket (model to be created)
    ticket_params = {
      subject: params[:subject],
      message: params[:message],
      priority: params[:priority] || 'normal',
      status: 'open'
    }
    
    # For now, create a notification for admin
    # Later this will use SupportTicket model
    Notification.create!(
      user: current_user,
      title: "Support Ticket: #{params[:subject]}",
      message: params[:message],
      notification_type: 'support',
      priority: params[:priority] == 'high' ? 'high' : 'normal'
    )
    
    redirect_to advertiser_support_index_path, notice: 'Support ticket created successfully!'
  end

  private

  def ensure_advertiser!
    unless current_user.advertiser? || current_user.admin?
      redirect_to root_path, alert: 'Access denied.'
    end
  end

  def support_tickets
    # For now, return notifications of support type
    current_user.notifications
      .where(notification_type: 'support')
      .order(created_at: :desc)
      .limit(10)
      .map do |n|
      {
        id: n.id,
        subject: n.title,
        status: n.read? ? 'resolved' : 'open',
        created_at: n.created_at.strftime('%Y-%m-%d'),
        priority: n.priority || 'normal'
      }
    end
  rescue
    []
  end

  def frequently_asked_questions
    [
      { question: 'How do I create a campaign?', answer: 'Go to Campaigns > Create Campaign and follow the wizard steps to set up your campaign.' },
      { question: 'What payment methods are accepted?', answer: 'We accept JazzCash, EasyPaisa, and Bank Transfer for deposits.' },
      { question: 'How long does approval take?', answer: 'Campaigns are typically approved within 24-48 hours after submission.' },
      { question: 'How do I pause or stop a campaign?', answer: 'Go to your campaign and click the "Pause" button. You can reactivate it anytime.' },
      { question: 'What happens if a task is rejected?', answer: 'Points are not deducted for rejected tasks. Only approved completions are charged.' },
      { question: 'How do I track my campaign performance?', answer: 'Visit the Analytics section to see detailed reports on views, clicks, and conversions.' }
    ]
  end
end