I want you to design a complete verification system for my app, Earnyfy, that handles both Android app installs and short video tasks. The system should include:

1. Android App Install Verification:
   - Use **Google Play Install Referrer API** to track if a user has installed the advertiser's Android app.
   - Store click and install events in the database.
   - Auto-approve the task and transfer points to the user when installation is verified.
   - Notify the advertiser automatically when a user completes the install.

2. Short Video Verification:
   - Render **short videos (e.g., YouTube Shorts or custom videos)** on my platform using a popup window.
   - Restrict closing the popup until the video ends.
   - Detect video end using **YouTube iframe API** or **HTML5 video end event**.
   - When the video ends:
     - Auto release points to the user.
     - Notify the advertiser with user_id, video_id, and completion time.
   - Include responsive vertical video layout for mobile devices.

3. Backend:
   - Rails API endpoints for:
     - `/api/android_install_completed` – for Android install verification callbacks.
     - `/api/video_completed` – for short video completion.
   - Models for `UserTask`, `Campaign`, and `User` to track tasks, points, and campaigns.
   - Automatic point transfer logic and advertiser notification (via webhook or background job).

4. Frontend:
   - JS code to open video in a controlled popup.
   - Disable popup close until video ends.
   - Call backend API when video ends.
   - Prevent skipping, right-click, or early exit on the video.

5. Database:
   - Track campaigns, user tasks, click events, install events, and video completions.
   - Include timestamps for auditing and fraud prevention.

6. Deliverable:
   - Provide **Rails models, controllers, routes, and migrations**.
   - Provide **JS code for popup video rendering and end detection**.
   - Include **API integration with Google Install Referrer**.
   - Ensure **secure and scalable design**, ready to handle hundreds of users simultaneously.

Generate a **production-ready code module** for both Android install verification and short video task verification integrated into Rails, including database schema, JS frontend, and backend APIs.





I want you to design a complete **website task verification system** for my Earnyfy platform, with the following requirements:

1. **Single Campaign, Per-User Tracking**:
   - There is only **one campaign** (e.g., website signup), but each user should have a **unique tracking link**.
   - Example link format: 
     https://earnyfy.com/redirect?campaign=signup&user_id=456&token=abc123
   - `token` should be a **secure random string** to prevent tampering.
   - The link should be **stored in the database** for each user.

2. **Click Tracking & Redirect**:
   - When a user clicks their unique link:
     - The server logs the click (`clicked_at`) in the database.
     - The user is **redirected to the advertiser website**.
   - Include **Rails controller code** for redirect and click tracking.

3. **Auto Verification & Points Release**:
   - After the click (or optional promo code submission on advertiser website), mark the task as **completed**.
   - Auto transfer **reward points** to the user.
   - Store `status`, `verified_at`, and points transferred in the database.
   - Include Rails models (`UserTask`, `User`, `Campaign`) and migrations.

4. **Fraud Prevention**:
   - Only the **first valid click** counts per user.
   - Tokens should **expire** after a configurable time (e.g., 24 hours).
   - Optional: check IP / device duplicates to prevent abuse.

5. **Deliverables**:
   - Rails **models, controllers, routes, and migrations**.
   - JS / frontend code if needed (e.g., promo code input for optional verification).
   - Scalable design to handle hundreds of users.
   - Secure and production-ready implementation.

Generate a **production-ready Rails + JS module** for this website verification system, including **per-user unique link generation, click tracking, auto task verification, points release, and fraud prevention**.

