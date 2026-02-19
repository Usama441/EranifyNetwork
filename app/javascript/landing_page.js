        // Global Tabs Function - accessible from inline onclick handlers
        window.switchTab = function(tab, event) {
            if (event) {
                event.preventDefault();
                document.querySelectorAll('.tab-btn').forEach(btn => btn.classList.remove('active'));
                event.target.classList.add('active');
            }
            document.querySelectorAll('.tab-content').forEach(c => c.classList.remove('active'));
            const contentElement = document.getElementById(tab + '-content');
            if (contentElement) {
                contentElement.classList.add('active');
            }
        };

        document.addEventListener('DOMContentLoaded', function() {
        const userData = [
            { rank: 1, name: "Ahmed Khan", loc: "Lahore", initials: "AK", color: "linear-gradient(135deg, #fbbf24, #d97706)", amount: "Rs. 45,250", icon: 'crown' },
            { rank: 2, name: "Sara Fatima", loc: "Karachi", initials: "SF", color: "linear-gradient(135deg, #e2e8f0, #94a3b8)", amount: "Rs. 38,100", icon: 'trophy' },
            { rank: 3, name: "M. Rizwan", loc: "Islamabad", initials: "MR", color: "linear-gradient(135deg, #d97706, #92400e)", amount: "Rs. 29,800", icon: 'medal' },
            { rank: 4, name: "Usman Ali", loc: "Multan", initials: "UA", color: "linear-gradient(135deg, #3b82f6, #1d4ed8)", amount: "Rs. 21,400" },
            { rank: 5, name: "Zainab H.", loc: "Peshawar", initials: "ZH", color: "linear-gradient(135deg, #ec4899, #be185d)", amount: "Rs. 18,650" }
        ];

        const icons = {
            crown: `<svg width="20" height="20" viewBox="0 0 24 24" fill="#fbbf24" stroke="#d97706" stroke-width="1.5"><path d="M2.5 19h19M5 19V8.5L9.5 5L12 9l2.5-4L19 8.5V19M5 8.5l2 4m9.5-4l-2 4"/></svg>`,
            trophy: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#cbd5e1" stroke-width="2"><path d="M6 9H4.5a2.5 2.5 0 010-5H6m12 5h1.5a2.5 2.5 0 000-5H18M6 4h12v6a6 6 0 01-12 0V4z"/><path d="M12 16v4m-4 0h8"/></svg>`,
            medal: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#d97706" stroke-width="2"><path d="M12 15a7 7 0 100-14 7 7 0 000 14z"/><path d="M8.21 13.89L7 23l5-3 5 3-1.21-9.12"/></svg>`
        };

        // Render List
        function renderList(data, listId) {
            const list = document.getElementById(listId);
            if (!list) return;
            list.innerHTML = '';
            data.forEach(user => {
                const li = document.createElement('li');
                li.className = `lb-user rank-${user.rank}`;
                let rankContent = user.rank;
                if (user.icon && icons[user.icon]) rankContent = icons[user.icon];

                li.innerHTML = `
                    <div class="lb-rank-icon">${rankContent}</div>
                    <div class="lb-avatar" style="background: ${user.color}; color: #fff;">${user.initials}</div>
                    <div class="lb-details">
                        <h4>${user.name}</h4>
                        <span>${user.loc}</span>
                    </div>
                    <div class="lb-earnings">
                        <span class="lb-amount">${user.amount}</span>
                        <span class="lb-label">This Week</span>
                    </div>
                `;
                list.appendChild(li);
            });
        }

        renderList(userData, 'leaderboard-list');

        // Mobile Menu
        let menuOpen = false;
        const mobileMenu = document.getElementById('mobileMenu');
        function toggleMenu() {
            menuOpen = !menuOpen;
            mobileMenu.classList.toggle('open', menuOpen);
        }

        // Intersection Observer
        const observerOptions = { threshold: 0.15, rootMargin: "0px 0px -30px 0px" };
        const observer = new IntersectionObserver((entries) => {
            entries.forEach(entry => {
                if (entry.isIntersecting) {
                    entry.target.classList.add('visible');
                    if (entry.target.querySelector('.lb-user')) {
                        entry.target.querySelectorAll('.lb-user').forEach(user => user.classList.add('revealed'));
                    }
                    if (entry.target.querySelector('.counter')) {
                        animateCounters(entry.target);
                    }
                }
            });
        }, observerOptions);

        document.querySelectorAll('.reveal-item, .leaderboard-card, .stat-box').forEach(el => observer.observe(el));

        // Counter Animation
        function animateCounters(container) {
            const counters = container.querySelectorAll('.counter');
            counters.forEach(counter => {
                if(counter.classList.contains('counted')) return;
                counter.classList.add('counted');
                const target = parseInt(counter.getAttribute('data-target'));
                let current = 0;
                const increment = target / 60;
                const updateCounter = () => {
                    if (current < target) {
                        current += increment;
                        counter.innerText = Math.ceil(current).toLocaleString();
                        requestAnimationFrame(updateCounter);
                    } else {
                        counter.innerText = target.toLocaleString();
                    }
                };
                requestAnimationFrame(updateCounter);
            });
        }
});
