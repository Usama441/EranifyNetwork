// Auth JavaScript - Verification and Form Handling

// OTP Input Handling
function handleOtpInput(input) {
    const value = input.value;
    
    // Only allow numbers
    if (!/^\d*$/.test(value)) {
        input.value = '';
        return;
    }
    
    // Move to next input if value is entered
    if (value.length === 1) {
        const index = parseInt(input.dataset.index);
        if (index < 5) {
            const nextInput = document.querySelector(`.otp-input[data-index="${index + 1}"]`);
            if (nextInput) nextInput.focus();
        }
    }
    
    // Clear error message
    const errorDiv = document.getElementById('otp-error');
    if (errorDiv) errorDiv.style.display = 'none';
}

function handleOtpKeydown(input, event) {
    const index = parseInt(input.dataset.index);
    
    // Handle backspace - move to previous input
    if (event.key === 'Backspace' && input.value === '' && index > 0) {
        const prevInput = document.querySelector(`.otp-input[data-index="${index - 1}"]`);
        if (prevInput) {
            prevInput.focus();
        }
    }
}

// Get OTP code from inputs
function getOtpCode() {
    const inputs = document.querySelectorAll('.otp-input');
    let code = '';
    inputs.forEach(input => {
        code += input.value;
    });
    return code;
}

// Submit verification code
async function submitVerification() {
    const code = getOtpCode();
    const errorDiv = document.getElementById('otp-error');
    
    if (code.length !== 6) {
        if (errorDiv) {
            errorDiv.textContent = 'Please enter all 6 digits';
            errorDiv.style.display = 'block';
        }
        return;
    }
    
    try {
        const response = await fetch('/verify-code', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
                'X-CSRF-Token': getCsrfToken()
            },
            body: `verification_code=${code}`
        });
        
        const data = await response.json();
        
        if (data.success) {
            // Success - redirect to dashboard
            if (data.redirect) {
                window.location.href = data.redirect;
            } else {
                // Try to redirect based on role
                window.location.href = '/';
            }
        } else {
            // Show error
            if (errorDiv) {
                errorDiv.textContent = data.error || 'Invalid verification code';
                errorDiv.style.display = 'block';
            }
        }
    } catch (error) {
        console.error('Verification error:', error);
        if (errorDiv) {
            errorDiv.textContent = 'Something went wrong. Please try again.';
            errorDiv.style.display = 'block';
        }
    }
}

// Resend verification code
let resendTimer = null;

async function resendCode() {
    const errorDiv = document.getElementById('otp-error');
    
    try {
        const response = await fetch('/resend-code', {
            method: 'POST',
            headers: {
                'X-CSRF-Token': getCsrfToken()
            }
        });
        
        const data = await response.json();
        
        if (data.success) {
            // Start timer
            startResendTimer();
            if (errorDiv) {
                errorDiv.style.display = 'none';
            }
            // Show success message briefly
            const successDiv = document.getElementById('otp-success');
            if (successDiv) {
                successDiv.textContent = data.message || 'Verification code resent!';
                successDiv.style.display = 'block';
                setTimeout(() => { successDiv.style.display = 'none'; }, 3000);
            }
        } else {
            if (errorDiv) {
                errorDiv.textContent = data.error || 'Could not resend code';
                errorDiv.style.display = 'block';
            }
        }
    } catch (error) {
        console.error('Resend error:', error);
        if (errorDiv) {
            errorDiv.textContent = 'Something went wrong. Please try again.';
            errorDiv.style.display = 'block';
        }
    }
}

// Request verification by email (for users who lost their session)
async function requestVerificationByEmail(email) {
    const errorDiv = document.getElementById('otp-error');
    
    try {
        const response = await fetch('/request-verification', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/x-www-form-urlencoded',
                'X-CSRF-Token': getCsrfToken()
            },
            body: `email=${encodeURIComponent(email)}`
        });
        
        const data = await response.json();
        
        if (data.success) {
            // Update email display
            const emailDisplay = document.getElementById('verification-email');
            if (emailDisplay && data.email) {
                emailDisplay.textContent = data.email;
            }
            startResendTimer();
            if (errorDiv) {
                errorDiv.style.display = 'none';
            }
            return true;
        } else {
            if (errorDiv) {
                errorDiv.textContent = data.error || 'Could not send verification code';
                errorDiv.style.display = 'block';
            }
            return false;
        }
    } catch (error) {
        console.error('Request verification error:', error);
        if (errorDiv) {
            errorDiv.textContent = 'Something went wrong. Please try again.';
            errorDiv.style.display = 'block';
        }
        return false;
    }
}

function startResendTimer() {
    const timerSpan = document.getElementById('resend-timer');
    const resendLink = document.getElementById('resend-link');
    
    if (!timerSpan || !resendLink) return;
    
    let seconds = 60;
    resendLink.style.display = 'none';
    timerSpan.style.display = 'inline';
    
    if (resendTimer) clearInterval(resendTimer);
    
    resendTimer = setInterval(() => {
        seconds--;
        if (seconds <= 0) {
            clearInterval(resendTimer);
            timerSpan.style.display = 'none';
            resendLink.style.display = 'inline';
        } else {
            timerSpan.textContent = `Resend code in ${seconds}s `;
        }
    }, 1000);
}

// Get CSRF token
function getCsrfToken() {
    const token = document.querySelector('meta[name="csrf-token"]');
    return token ? token.getAttribute('content') : '';
}

// Registration form handling
async function handleRegistration(form) {
    const formData = new FormData(form);
    const errorDiv = document.getElementById('form-errors') || document.getElementById('registration-error');
    
    try {
        const response = await fetch(form.action, {
            method: 'POST',
            body: formData,
            headers: {
                'X-CSRF-Token': getCsrfToken()
            }
        });
        
        const data = await response.json();
        
        if (data.success) {
            // Show verification form
            const emailDisplay = document.getElementById('verification-email');
            if (emailDisplay && data.email) {
                emailDisplay.textContent = data.email;
            }
            
            // Show verification modal if it exists
            const modal = document.getElementById('verification-modal');
            if (modal) {
                modal.style.display = 'flex';
            }
            
            // Or switch to verification page
            if (typeof showPage === 'function') {
                showPage('verify');
            }
            
            startResendTimer();
        } else if (data.errors) {
            // Display errors
            if (errorDiv) {
                let errorHtml = '<ul style="list-style: none; padding: 0; margin: 0;">';
                if (Array.isArray(data.errors)) {
                    data.errors.forEach(function(error) {
                        errorHtml += '<li style="color: #ef4444; background: rgba(239, 68, 68, 0.1); border: 1px solid rgba(239, 68, 68, 0.3); padding: 10px; border-radius: 8px; margin-bottom: 10px;">' + error + '</li>';
                    });
                } else {
                    errorHtml += '<li style="color: #ef4444; background: rgba(239, 68, 68, 0.1); border: 1px solid rgba(239, 68, 68, 0.3); padding: 10px; border-radius: 8px; margin-bottom: 10px;">' + data.errors + '</li>';
                }
                errorHtml += '</ul>';
                errorDiv.innerHTML = errorHtml;
                errorDiv.style.display = 'block';
            }
            
            // Highlight fields with errors
            if (data.error_fields && form) {
                data.error_fields.forEach(function(field) {
                    const input = form.querySelector('[name*="' + field + '"]');
                    if (input) {
                        input.style.borderColor = '#ef4444';
                        input.style.boxShadow = '0 0 0 2px rgba(239, 68, 68, 0.2)';
                    }
                });
            }
        } else {
            if (errorDiv) {
                errorDiv.innerHTML = '<div style="color: #ef4444; background: rgba(239, 68, 68, 0.1); border: 1px solid rgba(239, 68, 68, 0.3); padding: 10px; border-radius: 8px;">' + (data.error || 'Registration failed') + '</div>';
                errorDiv.style.display = 'block';
            }
        }
    } catch (error) {
        console.error('Registration error:', error);
        if (errorDiv) {
            errorDiv.innerHTML = '<div style="color: #ef4444; background: rgba(239, 68, 68, 0.1); border: 1px solid rgba(239, 68, 68, 0.3); padding: 10px; border-radius: 8px;">Something went wrong. Please try again.</div>';
            errorDiv.style.display = 'block';
        }
    }
}

// Initialize when DOM is ready
document.addEventListener('DOMContentLoaded', function() {
    // Add form submission handlers
    const registerForm = document.getElementById('register-form');
    if (registerForm) {
        registerForm.addEventListener('submit', function(e) {
            e.preventDefault();
            handleRegistration(this);
        });
    }
    
    // Add Enter key handler for OTP
    const otpInputs = document.querySelectorAll('.otp-input');
    otpInputs.forEach(input => {
        input.addEventListener('keypress', function(e) {
            if (e.key === 'Enter') {
                e.preventDefault();
                submitVerification();
            }
        });
        
        // Also add paste handler for OTP
        input.addEventListener('paste', function(e) {
            e.preventDefault();
            const pastedData = e.clipboardData.getData('text').replace(/\D/g, '').slice(0, 6);
            const otpInputs = document.querySelectorAll('.otp-input');
            pastedData.split('').forEach((char, i) => {
                if (otpInputs[i]) {
                    otpInputs[i].value = char;
                }
            });
            // Focus the last filled input or the next empty one
            const lastIndex = Math.min(pastedData.length - 1, 5);
            if (otpInputs[lastIndex]) {
                otpInputs[lastIndex].focus();
            }
        });
    });
});

// Export functions for use in inline handlers
window.handleOtpInput = handleOtpInput;
window.handleOtpKeydown = handleOtpKeydown;
window.submitVerification = submitVerification;
window.resendCode = resendCode;
window.requestVerificationByEmail = requestVerificationByEmail;
window.startResendTimer = startResendTimer;
window.handleRegistration = handleRegistration;
