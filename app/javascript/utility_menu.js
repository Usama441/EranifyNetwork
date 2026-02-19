// Utility Menu - Dashboard Settings & Features

document.addEventListener('DOMContentLoaded', function() {
    const STORAGE_KEY = 'dashboard_settings';
    
    // Elements
    const toggleBtn = document.getElementById('utility-toggle');
    const panel = document.getElementById('utility-panel');
    const themeSwitch = document.getElementById('theme-switch');
    const dragSwitch = document.getElementById('drag-switch');
    
    // State
    let settings = loadSettings();
    let dragMode = false;
    let currentViewMode = settings.viewMode || 'grid';
    
    // Initialize
    applySettings();
    setupToggle();
    setupMenuItems();
    setupKeyboardShortcuts();
    setupCardRemove();
    setupDragAndDrop();
    
    // ========== TOGGLE BUTTON ==========
    
    function setupToggle() {
        if (!toggleBtn || !panel) return;
        
        toggleBtn.addEventListener('click', (e) => {
            e.stopPropagation();
            createRipple(e, toggleBtn);
            togglePanel();
        });
        
        // Close panel on outside click
        document.addEventListener('click', (e) => {
            if (panel.classList.contains('open') && !panel.contains(e.target) && !toggleBtn.contains(e.target)) {
                closePanel();
            }
        });
    }
    
    function togglePanel() {
        panel.classList.toggle('open');
        toggleBtn.classList.toggle('active');
    }
    
    function closePanel() {
        panel.classList.remove('open');
        toggleBtn.classList.remove('active');
    }
    
    function createRipple(event, element) {
        const ripple = document.createElement('span');
        ripple.className = 'ripple';
        const rect = element.getBoundingClientRect();
        const size = Math.max(rect.width, rect.height);
        ripple.style.width = ripple.style.height = size + 'px';
        ripple.style.left = event.clientX - rect.left - size / 2 + 'px';
        ripple.style.top = event.clientY - rect.top - size / 2 + 'px';
        element.appendChild(ripple);
        setTimeout(() => ripple.remove(), 600);
    }
    
    // ========== MENU ITEMS ==========
    
    function setupMenuItems() {
        const menuItems = document.querySelectorAll('.utility-menu-item');
        
        menuItems.forEach(item => {
            item.addEventListener('click', () => {
                const action = item.dataset.action;
                handleAction(action);
            });
        });
    }
    
    function handleAction(action) {
        switch(action) {
            case 'print':
                window.print();
                break;
            case 'theme':
                toggleTheme();
                break;
            case 'fullscreen':
                toggleFullscreen();
                break;
            case 'drag-mode':
                toggleDragMode();
                break;
            case 'restore-cards':
                restoreAllCards();
                break;
            case 'view-mode':
                cycleViewMode();
                break;
            case 'quick-stats':
                openQuickStats();
                break;
            case 'shortcuts':
                openShortcuts();
                break;
            case 'help':
                openHelp();
                break;
        }
    }
    
    // ========== THEME ==========
    
    function toggleTheme() {
        const isDark = document.documentElement.getAttribute('data-theme') !== 'light';
        document.documentElement.classList.add('theme-transition');
        
        if (isDark) {
            document.documentElement.setAttribute('data-theme', 'light');
            themeSwitch?.classList.remove('active');
            settings.theme = 'light';
        } else {
            document.documentElement.removeAttribute('data-theme');
            themeSwitch?.classList.add('active');
            settings.theme = 'dark';
        }
        
        saveSettings();
        
        setTimeout(() => {
            document.documentElement.classList.remove('theme-transition');
        }, 300);
    }
    
    function applyTheme() {
        if (settings.theme === 'light') {
            document.documentElement.setAttribute('data-theme', 'light');
            themeSwitch?.classList.remove('active');
        } else {
            themeSwitch?.classList.add('active');
        }
    }
    
    // ========== FULLSCREEN ==========
    
    function toggleFullscreen() {
        if (!document.fullscreenElement) {
            document.documentElement.requestFullscreen().catch(err => {
                console.log('Fullscreen error:', err);
            });
        } else {
            document.exitFullscreen();
        }
        closePanel();
    }
    
    // ========== DRAG & DROP ==========
    
    function setupDragAndDrop() {
        const cards = document.querySelectorAll('.card[data-card-id]');
        
        cards.forEach(card => {
            card.draggable = true;
            
            card.addEventListener('dragstart', (e) => {
                if (!dragMode) {
                    e.preventDefault();
                    return;
                }
                card.classList.add('dragging');
                e.dataTransfer.effectAllowed = 'move';
                e.dataTransfer.setData('text/plain', card.dataset.cardId);
            });
            
            card.addEventListener('dragend', () => {
                card.classList.remove('dragging');
                document.querySelectorAll('.card.drag-over').forEach(c => c.classList.remove('drag-over'));
                saveCardOrder();
            });
            
            card.addEventListener('dragover', (e) => {
                if (!dragMode) return;
                e.preventDefault();
                const dragging = document.querySelector('.card.dragging');
                if (dragging && dragging !== card) {
                    card.classList.add('drag-over');
                }
            });
            
            card.addEventListener('dragleave', () => {
                card.classList.remove('drag-over');
            });
            
            card.addEventListener('drop', (e) => {
                if (!dragMode) return;
                e.preventDefault();
                card.classList.remove('drag-over');
                
                const dragging = document.querySelector('.card.dragging');
                if (dragging && dragging !== card) {
                    const grid = card.parentElement;
                    const cards = [...grid.children];
                    const draggingIdx = cards.indexOf(dragging);
                    const targetIdx = cards.indexOf(card);
                    
                    if (draggingIdx < targetIdx) {
                        card.after(dragging);
                    } else {
                        card.before(dragging);
                    }
                }
            });
        });
    }
    
    function toggleDragMode() {
        dragMode = !dragMode;
        dragSwitch?.classList.toggle('active', dragMode);
        
        const cards = document.querySelectorAll('.card[data-card-id]');
        cards.forEach(card => {
            card.draggable = dragMode;
            if (dragMode) {
                card.style.cursor = 'grab';
            } else {
                card.style.cursor = '';
            }
        });
        
        // Show notification
        showNotification(dragMode ? 'Drag & Drop Mode ON - Drag cards to rearrange' : 'Drag & Drop Mode OFF');
    }
    
    // ========== CARD REMOVE ==========
    
    function setupCardRemove() {
        const cards = document.querySelectorAll('.card[data-card-id]');
        
        cards.forEach(card => {
            // Add remove button if not exists
            if (!card.querySelector('.card-remove-btn')) {
                const removeBtn = document.createElement('button');
                removeBtn.className = 'card-remove-btn';
                removeBtn.innerHTML = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 6L6 18M6 6l12 12"/></svg>';
                removeBtn.title = 'Remove card';
                removeBtn.addEventListener('click', (e) => {
                    e.stopPropagation();
                    removeCard(card);
                });
                card.appendChild(removeBtn);
            }
        });
        
        // Apply hidden cards
        if (settings.hiddenCards) {
            settings.hiddenCards.forEach(cardId => {
                const card = document.querySelector(`.card[data-card-id="${cardId}"]`);
                if (card) {
                    card.classList.add('hidden-card');
                }
            });
        }
    }
    
    function removeCard(card) {
        card.classList.add('removing');
        
        setTimeout(() => {
            card.classList.remove('removing');
            card.classList.add('hidden-card');
            
            if (!settings.hiddenCards) settings.hiddenCards = [];
            settings.hiddenCards.push(card.dataset.cardId);
            saveSettings();
            
            showNotification('Card hidden. Use "Restore All Cards" to bring it back.');
        }, 300);
    }
    
    function restoreAllCards() {
        const hiddenCards = document.querySelectorAll('.card.hidden-card');
        hiddenCards.forEach(card => {
            card.classList.remove('hidden-card');
        });
        settings.hiddenCards = [];
        saveSettings();
        showNotification('All cards restored!');
    }
    
    function saveCardOrder() {
        const grid = document.querySelector('.bento-grid');
        if (!grid) return;
        
        const cards = [...grid.children];
        settings.cardOrder = cards.map(c => c.dataset.cardId).filter(Boolean);
        saveSettings();
    }
    
    // ========== VIEW MODE ==========
    
    function cycleViewMode() {
        const modes = ['grid', 'compact', 'list'];
        const currentIdx = modes.indexOf(currentViewMode);
        currentViewMode = modes[(currentIdx + 1) % modes.length];
        
        const mainContent = document.querySelector('.main-content');
        if (mainContent) {
            mainContent.classList.remove('view-compact', 'view-list');
            if (currentViewMode !== 'grid') {
                mainContent.classList.add(`view-${currentViewMode}`);
            }
        }
        
        const viewLabel = document.getElementById('current-view');
        if (viewLabel) {
            viewLabel.textContent = currentViewMode.charAt(0).toUpperCase() + currentViewMode.slice(1) + ' View';
        }
        
        settings.viewMode = currentViewMode;
        saveSettings();
        showNotification(`Switched to ${currentViewMode} view`);
    }
    
    function applyViewMode() {
        const mainContent = document.querySelector('.main-content');
        if (mainContent && currentViewMode !== 'grid') {
            mainContent.classList.add(`view-${currentViewMode}`);
        }
        
        const viewLabel = document.getElementById('current-view');
        if (viewLabel) {
            viewLabel.textContent = currentViewMode.charAt(0).toUpperCase() + currentViewMode.slice(1) + ' View';
        }
    }
    
    // ========== POPUPS ==========
    
    window.openQuickStats = function() {
        document.getElementById('quick-stats-popup')?.classList.add('open');
        document.getElementById('quick-stats-overlay')?.classList.add('open');
        closePanel();
    }
    
    window.closeQuickStats = function() {
        document.getElementById('quick-stats-popup')?.classList.remove('open');
        document.getElementById('quick-stats-overlay')?.classList.remove('open');
    }
    
    function openQuickStats() {
        window.openQuickStats();
    }
    
    window.openShortcuts = function() {
        document.getElementById('shortcuts-modal')?.classList.add('open');
        document.getElementById('shortcuts-overlay')?.classList.add('open');
        closePanel();
    }
    
    window.closeShortcuts = function() {
        document.getElementById('shortcuts-modal')?.classList.remove('open');
        document.getElementById('shortcuts-overlay')?.classList.remove('open');
    }
    
    function openShortcuts() {
        window.openShortcuts();
    }
    
    function openHelp() {
        alert('Dashboard Help:\n\n• Use Drag & Drop Mode to rearrange cards\n• Click X on cards to hide them\n• Use View Mode to change layout\n• Press Ctrl+K to open settings\n• Press Ctrl+D to toggle theme');
        closePanel();
    }
    
    // ========== KEYBOARD SHORTCUTS ==========
    
    function setupKeyboardShortcuts() {
        document.addEventListener('keydown', (e) => {
            // Ctrl + K - Open settings
            if (e.ctrlKey && e.key === 'k') {
                e.preventDefault();
                togglePanel();
            }
            
            // Ctrl + D - Toggle theme
            if (e.ctrlKey && e.key === 'd') {
                e.preventDefault();
                toggleTheme();
            }
            
            // Escape - Close panels
            if (e.key === 'Escape') {
                closePanel();
                closeQuickStats();
                closeShortcuts();
            }
        });
    }
    
    // ========== STORAGE ==========
    
    function loadSettings() {
        try {
            const saved = localStorage.getItem(STORAGE_KEY);
            return saved ? JSON.parse(saved) : {};
        } catch {
            return {};
        }
    }
    
    function saveSettings() {
        localStorage.setItem(STORAGE_KEY, JSON.stringify(settings));
    }
    
    function applySettings() {
        applyTheme();
        applyViewMode();
    }
    
    // ========== NOTIFICATION ==========
    
    function showNotification(message) {
        // Remove existing notification
        const existing = document.querySelector('.utility-notification');
        if (existing) existing.remove();
        
        const notification = document.createElement('div');
        notification.className = 'utility-notification';
        notification.style.cssText = `
            position: fixed;
            bottom: 20px;
            right: 20px;
            background: var(--bg-card);
            border: 1px solid var(--border-color);
            padding: 12px 20px;
            border-radius: 8px;
            z-index: 3000;
            animation: slideIn 0.3s ease;
            box-shadow: 0 10px 30px rgba(0,0,0,0.3);
            font-size: var(--text-sm);
        `;
        notification.textContent = message;
        document.body.appendChild(notification);
        
        setTimeout(() => {
            notification.style.animation = 'slideOut 0.3s ease forwards';
            setTimeout(() => notification.remove(), 300);
        }, 2500);
    }
    
    // Add notification animations
    const style = document.createElement('style');
    style.textContent = `
        @keyframes slideIn {
            from { transform: translateX(100%); opacity: 0; }
            to { transform: translateX(0); opacity: 1; }
        }
        @keyframes slideOut {
            from { transform: translateX(0); opacity: 1; }
            to { transform: translateX(100%); opacity: 0; }
        }
    `;
    document.head.appendChild(style);
    
    // Close overlays on click
    document.getElementById('quick-stats-overlay')?.addEventListener('click', closeQuickStats);
    document.getElementById('shortcuts-overlay')?.addEventListener('click', closeShortcuts);
});