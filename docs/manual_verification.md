I want you to design a complete **multi-platform verification system** for my Earnyfy platform, with the following requirements:

---

### **1. Google Maps Reviews**
- Verification Method: **Screenshot Proof**
- Flow:
  1. User clicks task → Google Maps review page opens.
  2. User leaves a review.
  3. User takes **screenshot** of the review.
  4. User uploads screenshot on Earnyfy platform.
  5. Backend verifies screenshot and review ID, then releases points and notifies the advertiser.
- Include Rails **models, migrations, and controller** to handle:
  - UserTask, Campaign, UploadedProof
- Include **Active Storage** or **CarrierWave gem** to handle screenshot uploads.
- Include **background jobs** (e.g., using Sidekiq or ActiveJob) for:
  - Validating screenshot asynchronously
  - Notifying advertiser after verification

---

### **2. TikTok, iOS, Twitter/X, Facebook, LinkedIn, Instagram**
- Verification Method: **QR Code + Screenshot**
- Flow:
  1. Generate a **unique QR code** from the advertiser URL or campaign URL for each user.
  2. User scans QR code from mobile → performs action (like, follow, watch, etc.) from real account.
  3. User takes **screenshot** as proof and uploads to Earnyfy.
  4. Backend verifies screenshot, marks task as completed, releases points, and notifies advertiser.
- Include Rails **helper / service** for:
  - Generating QR codes (suggest gem: `rqrcode` or `chunky_png`)
  - Associating QR code with user + campaign
- Include **background job** for:
  - Processing screenshot validation
  - Points release
  - Advertiser notification
- Include **Active Storage / CarrierWave** for screenshot uploads.

---

### **3. General Requirements**
- Rails models: `UserTask`, `Campaign`, `UploadedProof`, `User`.
- Controllers & API endpoints to:
  - Upload screenshots
  - Verify tasks
  - Release points
  - Notify advertisers
- Use **helpers or service objects** to:
  - Generate per-user QR codes
  - Generate unique tokens for tracking
- Background jobs (Sidekiq / ActiveJob) to:
  - Process uploaded screenshots asynchronously
  - Handle notifications to advertisers
- Security:
  - Validate uploaded files (image type, size)
  - Prevent fraud (one screenshot per user per campaign)
- Optional: Dashboard view for admin/advertiser to see uploaded proofs and verification status.

---

**Deliverables**:
- Rails **models, migrations, controllers, routes, services, helpers, background jobs**
- QR code generation logic per user
- Screenshot upload handling
- Task verification logic
- Points auto-release and advertiser notification logic

Generate a **production-ready module** for this multi-platform verification system that integrates with Rails backend and optionally uses JS for frontend QR code display and file uploads.