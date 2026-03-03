# frozen_string_literal: true

module Campaign
  # Creates tasks from wizard session data
  # Handles task creation, wallet deduction, and transaction recording
  class TaskCreatorService
    # Main entry point - creates task from session data
    # @param user [User] the advertiser creating the campaign
    # @param session [ActionDispatch::Request::Session] session with campaign data
    # @return [Hash] result with :success, :message, and optional :task
    def self.call(user, session)
      campaign = SessionManager.build(session)

      # Validate required fields
      validation = validate_campaign(campaign)
      return validation if validation[:success] == false

      # Calculate costs
      total_budget = CostCalculator.total_budget(campaign.task_types, campaign.total_users)
      cost_rate = CostCalculator.cost_rate_for(campaign.task_types)

      # Create task with wallet handling
      create_task(user, campaign, total_budget, cost_rate)
    end

    private

    # Validate campaign has all required fields
    def self.validate_campaign(campaign)
      if campaign.platform.blank?
        return { success: false, message: 'Platform is required.' }
      end

      if campaign.task_types.blank?
        return { success: false, message: 'At least one task type is required.' }
      end

      if campaign.title.blank?
        return { success: false, message: 'Campaign title is required.' }
      end

      if campaign.total_users.blank? || campaign.total_users.to_i < 1
        return { success: false, message: 'Total users must be at least 1.' }
      end

      { success: true }
    end

    # Create task and handle wallet transaction
    def self.create_task(user, campaign, total_budget, cost_rate)
      wallet = user.wallet

      if wallet.nil?
        return { success: false, message: 'Wallet not found. Please contact support.' }
      end

      created_task = nil

      ActiveRecord::Base.transaction do
        # ✅ Lock wallet row to prevent race condition
        wallet.lock!

        # Double-check balance after lock
        if wallet.balance < total_budget
          raise ActiveRecord::Rollback
          return { success: false, message: "Insufficient balance. You need #{total_budget} points but have #{wallet.balance} points." }
        end

        # Build the task
        task = build_task(user, campaign, cost_rate, total_budget)

        if task.save
          created_task = task

          # Deduct from wallet
          wallet.update!(balance: wallet.balance - total_budget)

          # Create wallet transaction record
          create_wallet_transaction(wallet, task, total_budget, campaign)
        else
          raise ActiveRecord::Rollback
          return { success: false, message: "Failed to create task: #{task.errors.full_messages.join(', ')}" }
        end
      end

      if created_task
        {
          success: true,
          message: "Campaign created successfully! Task with #{campaign.task_types.count} action(s) created. Total cost: #{total_budget} points.",
          task: created_task
        }
      else
        { success: false, message: 'Failed to create task.' }
      end
    rescue StandardError => e
      Rails.logger.error "Campaign creation error: #{e.message}"
      Rails.logger.error e.backtrace.first(10).join("\n")
      { success: false, message: "An error occurred: #{e.message}" }
    end

    # Build task from campaign data
    def self.build_task(user, campaign, cost_rate, total_budget)
      # Check if this is a YouTube video task that should be auto-verified
      is_youtube_video = campaign.platform.to_s.downcase.include?('youtube') && 
                          campaign.task_types.any? { |t| t.to_s.include?('video') || t.to_s == 'video_view' }
      
      # Check if this is an Instagram follow task
      is_instagram_follow = campaign.platform.to_s.downcase == 'instagram' && 
                             campaign.task_types.map(&:to_s).any? { |t| t.downcase == 'follow' }
      
      # Determine verification type
      verification_type = if is_youtube_video
        'auto_video'
      elsif is_instagram_follow
        'auto_instagram_follow'
      else
        'manual'
      end
      
      # Fetch video data for YouTube videos
      video_duration = nil
      video_id = nil
      if is_youtube_video && campaign.link.present?
        video_data = fetch_youtube_video_data(campaign.link)
        if video_data[:success]
          video_duration = video_data[:duration]  # Key is :duration, not :duration_seconds
          video_id = video_data[:video_id]
        end
      end
      
      # Extract Instagram username for follow tasks
      target_instagram_username = nil
      if is_instagram_follow && campaign.link.present?
        target_instagram_username = extract_instagram_username(campaign.link)
        Rails.logger.info "Extracted Instagram username: #{target_instagram_username} from URL: #{campaign.link}"
      end
      
      Task.new(
        title: campaign.title,
        description: campaign.instructions,
        instructions: campaign.instructions,
        task_type: map_task_type(campaign.task_types.first),
        platform: campaign.platform,
        url: campaign.link,
        reward_points: cost_rate,
        status: 'active',
        advertiser_id: user.id,

        # Campaign fields
        start_date: parse_date(campaign.start_date),
        end_date: parse_date(campaign.end_date),
        daily_limit: campaign.daily_limit&.to_i,
        total_budget: total_budget,
        budget_per_action: cost_rate,
        manual_approval: campaign.manual_approval == 'true',
        cover_image_url: campaign.cover_image_url,
        max_users: campaign.total_users.to_i,

        # Video verification fields
        verification_type: verification_type,
        video_duration: video_duration,
        video_id: video_id,
        
        # Instagram follow verification fields
        target_instagram_username: target_instagram_username,

        # Proof settings (not required for auto_video or auto_instagram_follow)
        proof_required: ['auto_video', 'auto_instagram_follow'].include?(verification_type) ? false : campaign.proof_required != 'false',
        proof_type: ['auto_video', 'auto_instagram_follow'].include?(verification_type) ? nil : campaign.proof_type,

        # Metadata - store all actions
        metadata: {
          task_actions: campaign.task_types,
          primary_action: campaign.task_types.first,
          campaign_name: campaign.title,
          created_via: 'wizard',
          points_per_action: campaign.task_types.map { |t| [t, CostCalculator.cost_rates[t] || 5] }.to_h
        }
      )
    end

    # Fetch YouTube video data for duration
    def self.fetch_youtube_video_data(url)
      video_id = PlatformPreviewService.extract_youtube_id(url)
      return { success: false } unless video_id
      
      PlatformPreviewService.fetch_youtube_video_data(video_id)
    rescue => e
      Rails.logger.error "Failed to fetch YouTube video data: #{e.message}"
      { success: false }
    end

    # Create wallet transaction record
    def self.create_wallet_transaction(wallet, task, total_budget, campaign)
      WalletTransaction.create!(
        wallet: wallet,
        amount: -total_budget,
        transaction_type: 'adjustment',
        reference_type: 'Task',
        reference_id: task.id,
        description: "Campaign: #{campaign.title} (#{campaign.task_types.join(', ')})",
        balance_after: wallet.balance,
        status: 'completed',
        metadata: { task_id: task.id, actions: campaign.task_types }
      )
    end

    # Map action types to Task enum values
    def self.map_task_type(action_type)
      case action_type
      when 'follow', 'subscribe', 'page_like'
        'social'
      when 'like', 'comment', 'share', 'retweet', 'save', 'story_view'
        'social'
      when 'video_view', 'visit'
        'website'
      when 'install', 'download'
        'app'
      when 'signup', 'review', 'rate', 'photo_upload'
        'other'
      else
        'other'
      end
    end

    # Timezone-safe date parsing
    # For start_date, use beginning of day so tasks starting "today" are immediately available
    # For end_date, use end of day so the task is available throughout the last day
    def self.parse_date(date_string)
      return nil if date_string.blank?

      Date.parse(date_string.to_s).in_time_zone
    rescue ArgumentError
      nil
    end

    # Extract Instagram username from URL
    # Supports formats:
    # - instagram.com/username
    # - www.instagram.com/username
    # - https://instagram.com/username/
    # - https://www.instagram.com/username/?hl=en
    # @param url [String] The Instagram profile URL
    # @return [String, nil] The extracted username or nil
    def self.extract_instagram_username(url)
      return nil if url.blank?

      # Match instagram.com/username pattern
      match = url.to_s.match(%r{(?:https?://)?(?:www\.)?instagram\.com/([a-zA-Z0-9_.]+)}i)
      
      if match
        username = match[1].downcase
        # Filter out known non-profile paths
        return nil if %w[p explore reels tv stories p.hel].include?(username)
        username
      else
        nil
      end
    rescue => e
      Rails.logger.error "Failed to extract Instagram username: #{e.message}"
      nil
    end
  end
end
