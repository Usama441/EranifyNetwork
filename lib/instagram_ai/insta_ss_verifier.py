# insta_ss_verifier.py - Instagram Screenshot Verification
# Enhanced with multi-strategy username extraction and fuzzy matching

from PIL import Image, ImageOps, ImageFilter
import pytesseract
import imagehash
import json
import re
from datetime import datetime, timedelta
from difflib import SequenceMatcher

def fuzzy_match(s1, s2, threshold=0.85):
    """
    Check if two strings are similar using fuzzy matching.
    Returns True if similarity ratio >= threshold.
    """
    if not s1 or not s2:
        return False
    s1_clean = s1.lower().strip()
    s2_clean = s2.lower().strip()
    # Direct match first
    if s1_clean == s2_clean:
        return True
    # Fuzzy match
    return SequenceMatcher(None, s1_clean, s2_clean).ratio() >= threshold

def extract_username_from_url(text):
    """
    Extract Instagram username from URL patterns in OCR text.
    Looks for patterns like:
    - instagram.com/username
    - instagramcom/username (OCR error - missing dot)
    - instagr.am/username
    """
    patterns = [
        r'instagram\.com[/\\]([a-zA-Z0-9_.]+)',  # Normal URL
        r'instagramcom[/\\]([a-zA-Z0-9_.]+)',     # Missing dot (OCR error)
        r'instagr\.?am[/\\]([a-zA-Z0-9_.]+)',     # instagr.am variant
        r'insta\.?gram[/\\]([a-zA-Z0-9_.]+)',     # Another variant
    ]
    
    text_lower = text.lower()
    for pattern in patterns:
        matches = re.findall(pattern, text_lower)
        if matches:
            # Return the first match (most likely to be the profile username)
            return matches[0]
    return None

def extract_username_from_handle(text):
    """
    Extract Instagram username from @handle patterns in OCR text.
    Looks for patterns like @username
    """
    # Match @username pattern
    pattern = r'@([a-zA-Z0-9_.]{2,30})'
    matches = re.findall(pattern, text)
    
    if matches:
        # Filter out common false positives
        false_positives = ['instagram', 'insta', 'edit', 'follow', 'following', 
                          'message', 'share', 'more', 'back', 'home', 'search']
        
        for match in matches:
            if match.lower() not in false_positives:
                return match
    return None

def extract_all_text(img, debug=False):
    """
    Extract all text from image using multiple OCR passes.
    Returns combined text for better extraction.
    """
    all_text = []
    
    # Pass 1: Full image with default settings
    try:
        text1 = pytesseract.image_to_string(img, config='--psm 6')
        all_text.append(text1)
    except:
        pass
    
    # Pass 2: Top portion (URL bar area) - 0-15% from top
    try:
        width, height = img.size
        url_area = img.crop((0, 0, width, int(height * 0.15)))
        text2 = pytesseract.image_to_string(url_area, config='--psm 7')
        all_text.append(text2)
    except:
        pass
    
    # Pass 3: Header area (profile name/handle) - 10-25% from top
    try:
        width, height = img.size
        header_area = img.crop((0, int(height * 0.10), width, int(height * 0.25)))
        text3 = pytesseract.image_to_string(header_area, config='--psm 6')
        all_text.append(text3)
    except:
        pass
    
    if debug:
        print(f"[DEBUG] Combined OCR text from all passes")
    
    return '\n'.join(all_text)

def preprocess_for_ocr(img_crop, debug=False, debug_name=""):
    """
    Convert to grayscale, increase contrast, sharpen, and binarize for better OCR.
    """
    img = img_crop.convert('L')  # grayscale
    img = ImageOps.autocontrast(img, cutoff=2)
    img = img.filter(ImageFilter.SHARPEN)
    # Upscale first
    img = img.resize((img.width*2, img.height*2), Image.LANCZOS)
    if debug:
        img.save(f"debug_{debug_name}_preprocessed.png")
        print(f"Saved debug image: debug_{debug_name}_preprocessed.png")
    return img

def verify_screenshot(file_path, task_start_time, upload_window_minutes=2, username_expected=None, debug=False):
    result = {
        "full_screen": False,
        "timestamp_match": False,
        "following_detected": False,
        "username_match": False,
        "confidence": 0,
        "image_hash": None,
        "extracted_time": None,
        "extracted_username": None,
        "extracted_url_username": None,
        "extracted_handle": None,
        "match_method": None
    }

    try:
        img = Image.open(file_path)
        width, height = img.size

        # --- 1️⃣ Full screen check ---
        if width >= 720 and height >= 1280:
            result["full_screen"] = True

        # --- 2️⃣ Timestamp OCR (top status bar) ---
        # Phone timestamps are in status bar at top - crop the whole top bar
        top_bar = img.crop((0, 0, width, 100))
        top_bar_text = pytesseract.image_to_string(top_bar, config='--psm 6').strip()
        result["extracted_time"] = top_bar_text

        # Extract time from top bar text (format: HH:MM or H:MM)
        time_match = re.search(r'(\d{1,2}):(\d{2})', top_bar_text)
        parsed_time = None
        if time_match:
            hour = int(time_match.group(1))
            minute = int(time_match.group(2))
            # Use task_start_time's date and combine with extracted time
            parsed_time = task_start_time.replace(hour=hour, minute=minute, second=0, microsecond=0)

        if parsed_time:
            # Check if screenshot time is within last 5 minutes from now
            # (screenshot can be taken before running verification)
            time_diff = abs((task_start_time - parsed_time).total_seconds() / 60)
            if time_diff <= 5:  # 5 minute window
                result["timestamp_match"] = True

        # --- 3️⃣ Following button OCR ---
        # Look for "Following" button in multiple profile action areas
        # Different layouts have buttons at different vertical positions
        # Check multiple crop zones: 25-35%, 30-40%, 35-45%, 40-50%
        button_zones = [
            (0.25, 0.35),
            (0.30, 0.40),
            (0.35, 0.45),
            (0.40, 0.50),
            (0.25, 0.45),  # wider zone
            (0.30, 0.50),  # even wider
        ]
        
        # Fuzzy matching patterns for "following" (handles OCR errors)
        following_patterns = [
            'following',
            'followng',
            'follawing', 
            'followin',
            'followmg',
            'follawing',
            'folowing',
            'follwing',
        ]
        
        # Profile stats pattern: "X following" where X is a number
        # This indicates how many accounts the profile follows, NOT that you follow them
        # Examples: "4 following", "10.2M following", "1,234 following", "15k following"
        profile_stats_pattern = r'(\d+[\d,\.]*\s*[kmbKMB]?\s*following)'
        
        # Action button area markers - these typically appear near the "Following" button
        action_button_markers = ['message', 'messag', 'msg', 'share', 'edit profile', 'edit', 'contact']
        
        # "Followed by [usernames]" pattern - this appears in the suggestions area showing mutual followers
        # This is DIFFERENT from the action button area and should NOT block Following button detection
        # Examples: "followed by should_be_talha and talhahanjum", "followed by user1, user2"
        suggestions_followed_by_pattern = r'followed?\s*by\s+[a-zA-Z0-9_\.]+'
        
        for y_start, y_end in button_zones:
            button_area = img.crop((0, int(height*y_start), width, int(height*y_end)))
            button_text = pytesseract.image_to_string(button_area, config='--psm 6').lower()
            
            if debug:
                print(f"  [DEBUG] Button zone {y_start}-{y_end}: {repr(button_text[:100])}")
            
            # Check for "following" button (fuzzy match)
            has_following = any(pattern in button_text for pattern in following_patterns)
            
            # Check for profile stats pattern (e.g., "4 following" - FALSE POSITIVE)
            # This is NOT the "Following" button, it's the profile's follower count
            has_stats_following = re.search(profile_stats_pattern, button_text) is not None
            
            # Check for action button context (improves detection accuracy)
            has_action_buttons = any(marker in button_text for marker in action_button_markers)
            
            # Check for "followed by [usernames]" in suggestions area
            # This indicates mutual followers and should NOT block Following button detection
            has_suggestions_followed_by = re.search(suggestions_followed_by_pattern, button_text) is not None
            
            if debug and has_following:
                print(f"  [DEBUG] has_following={has_following}, has_stats_following={has_stats_following}, has_action_buttons={has_action_buttons}, has_suggestions_followed_by={has_suggestions_followed_by}")
            
            # Detect "Following" button if:
            # 1. Found "following" text (fuzzy match)
            # 2. NOT profile stats "X following" (false positive - profile's follow count)
            # 3. Has action button context (near Message, Share, etc.) OR not in suggestions area
            if has_following and not has_stats_following:
                # If this zone has "followed by [usernames]", it's the suggestions area
                # The actual Following button should be in a zone with action buttons (Message, etc.)
                if has_action_buttons:
                    # This is the action button area - Following button found!
                    result["following_detected"] = True
                    if debug:
                        print(f"  [DEBUG] Following button detected in action zone {y_start}-{y_end}")
                    break
                elif not has_suggestions_followed_by:
                    # No suggestions text, so this might be the Following button
                    result["following_detected"] = True
                    if debug:
                        print(f"  [DEBUG] Following button detected in zone {y_start}-{y_end}")
                    break

        # --- 4️⃣ Username Extraction (Multi-Strategy) ---
        # Strategy 1: Extract from all text for URL and @handle patterns
        all_text = extract_all_text(img, debug)
        
        # Strategy 2: Try URL-based extraction (most reliable for profile pages)
        url_username = extract_username_from_url(all_text)
        result["extracted_url_username"] = url_username
        
        # Strategy 3: Try @handle extraction
        handle_username = extract_username_from_handle(all_text)
        result["extracted_handle"] = handle_username
        
        # Strategy 4: Extract from profile name area (original method, as fallback)
        username_area = img.crop((0, int(height*0.20), width, int(height*0.35)))
        username_text = pytesseract.image_to_string(username_area, config='--psm 6').strip()
        result["extracted_username"] = username_text
        
        # --- Username Matching Logic ---
        if username_expected:
            username_expected_clean = username_expected.lstrip('@').lower()
            
            # Try URL username match (with fuzzy matching for OCR errors)
            if url_username:
                if fuzzy_match(url_username, username_expected_clean, threshold=0.80):
                    result["username_match"] = True
                    result["match_method"] = "url"
                    if debug:
                        print(f"[DEBUG] Username matched via URL: {url_username} ~ {username_expected_clean}")
            
            # Try @handle match
            if not result["username_match"] and handle_username:
                if fuzzy_match(handle_username, username_expected_clean, threshold=0.85):
                    result["username_match"] = True
                    result["match_method"] = "handle"
                    if debug:
                        print(f"[DEBUG] Username matched via @handle: {handle_username} ~ {username_expected_clean}")
            
            # Try profile area text match (original method, as last resort)
            if not result["username_match"]:
                # Check if expected username appears in extracted text
                if username_expected_clean in username_text.lower():
                    result["username_match"] = True
                    result["match_method"] = "profile_area"
                    if debug:
                        print(f"[DEBUG] Username matched via profile area text")
                
                # Also check if @username appears in profile text
                at_pattern = f"@{username_expected_clean}"
                if at_pattern in username_text.lower():
                    result["username_match"] = True
                    result["match_method"] = "profile_at_handle"
                    if debug:
                        print(f"[DEBUG] Username matched via @ in profile area")
        else:
            # No username to verify against
            result["username_match"] = True

        # --- 5️⃣ Image hash ---
        img_hash = str(imagehash.phash(img))
        result["image_hash"] = img_hash

        # --- 6️⃣ Confidence score ---
        score = 0
        if result["full_screen"]: score += 20
        if result["timestamp_match"]: score += 25
        if result["following_detected"]: score += 25
        if result["username_match"]: score += 15
        if img_hash: score += 15
        result["confidence"] = score / 100  # 0 to 1
        
        if debug:
            print(f"[DEBUG] Final result: {json.dumps(result, indent=2)}")

    except Exception as e:
        result["error"] = str(e)

    return json.dumps(result, indent=2)


import os

def process_folder(folder_path, username_expected=None, debug=False, output_file=None):
    """
    Process all image files in a folder and return results.
    """
    supported_extensions = ('.png', '.jpg', '.jpeg', '.webp')
    results = []
    
    task_start_time = datetime.now()
    
    # Get all image files in folder
    files = sorted(os.listdir(folder_path))
    image_files = [f for f in files if f.lower().endswith(supported_extensions)]
    
    if not image_files:
        return json.dumps({"error": f"No image files found in {folder_path}"}, indent=2)
    
    print(f"Processing {len(image_files)} image(s) from {folder_path}...\n")
    
    for filename in image_files:
        file_path = os.path.join(folder_path, filename)
        print(f"Processing: {filename}")
        
        result_json = verify_screenshot(file_path, task_start_time, username_expected=username_expected, debug=debug)
        result = json.loads(result_json)
        result["filename"] = filename
        result["filepath"] = file_path
        results.append(result)
        
        # Print individual result
        print(f"  ✓ Full Screen: {result['full_screen']}")
        print(f"  ✓ Timestamp Match: {result['timestamp_match']}")
        print(f"  ✓ Following Detected: {result['following_detected']}")
        print(f"  ✓ Username Match: {result['username_match']}")
        print(f"  ✓ Match Method: {result.get('match_method', 'N/A')}")
        print(f"  ✓ URL Username: {result.get('extracted_url_username', 'N/A')}")
        print(f"  ✓ Handle: {result.get('extracted_handle', 'N/A')}")
        print(f"  ✓ Confidence: {result['confidence']:.2f}")
        print()
    
    # Summary
    summary = {
        "total_processed": len(results),
        "processing_time": task_start_time.isoformat(),
        "results": results
    }
    
    json_output = json.dumps(summary, indent=2)
    
    # Save to file if specified
    if output_file:
        with open(output_file, 'w') as f:
            f.write(json_output)
        print(f"Results saved to: {output_file}\n")
    
    return json_output


# --- Command-line usage ---
if __name__ == "__main__":
    import sys

    # Parse arguments
    args = sys.argv[1:]
    debug = "--debug" in args
    if debug:
        args.remove("--debug")
    
    batch_mode = "--batch" in args
    if batch_mode:
        args.remove("--batch")
    
    # Parse --output flag
    output_file = None
    for i, arg in enumerate(args):
        if arg == "--output" and i + 1 < len(args):
            output_file = args[i + 1]
            args.remove("--output")
            args.remove(output_file)
            break
    
    if not args:
        print("Usage:")
        print("  Single file: python insta_ss_verifier.py <screenshot> [username] [--output file.json]")
        print("  Batch mode:  python insta_ss_verifier.py --batch <folder> [username] [--output file.json]")
        print()
        print("Examples:")
        print("  python insta_ss_verifier.py ss.png")
        print("  python insta_ss_verifier.py ss.png brand123")
        print("  python insta_ss_verifier.py ss.png brand123 --debug")
        print("  python insta_ss_verifier.py --batch screenshots/")
        print("  python insta_ss_verifier.py --batch screenshots/ brand123 --output results.json")
        sys.exit(1)
    
    path = args[0]
    username = args[1] if len(args) > 1 else None
    
    if batch_mode:
        # Process folder
        result_json = process_folder(path, username_expected=username, debug=debug, output_file=output_file)
        print(result_json)
    else:
        # Process single file
        task_start_time = datetime.now()
        result_json = verify_screenshot(path, task_start_time, username_expected=username, debug=debug)
        print(result_json)