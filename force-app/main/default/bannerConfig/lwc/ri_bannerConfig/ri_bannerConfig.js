import { LightningElement, wire } from 'lwc';
import getActiveBanners from '@salesforce/apex/RI_BannerConfigController.getActiveBanners';

export default class RiBannerConfig extends LightningElement {
    banners = [];
    currentBannerIndex = 0;
    rotationInterval;
    isVisible = false;
    currentBanner = null;
    
    // Static resource URL cache
    staticResourceCache = new Map();
    
    // Track active indicator index
    _activeIndicatorIndex = 0;
    
    // Animation properties
    showAnimation = false;
    showMessage = false;
    confettiParticles = [];
    santaElements = [];
    snowflakeElements = [];
    ornamentElements = [];
    yearElements = []; // New: For New Year animations
    animationType = null; // New: 'christmas' or 'newyear'
    particleCount = 120;
    santaCount = 5; // Number of flying Santa sleighs
    snowflakeCount = 30;
    ornamentCount = 25;
    yearCount = 8; // New: Number of year displays for New Year
    animationDuration = 12000; // Default 12 seconds, will be overridden by Interval_Seconds__c
    _animationsApplied = false; // Flag to prevent duplicate animation applications
    autoHideTimer = null; // Timer for auto-hiding banner after interval duration

    @wire(getActiveBanners)
    wiredBanners({ error, data }) {
        if (data) {
            this.banners = data;
            if (this.banners.length > 0) {
                // Filter out banners that user has dismissed
                this.banners = this.filterDismissedBanners(this.banners);
                if (this.banners.length > 0) {
                    this.initializeBanner();
                } else {
                    this.hideBanner();
                }
            } else {
                this.hideBanner();
            }
        } else if (error) {
            console.error('Error loading banner config banners:', error);
            this.hideBanner();
        }
    }

    connectedCallback() {
        // Component is ready
    }

    disconnectedCallback() {
        // Clean up rotation interval
        if (this.rotationInterval) {
            clearInterval(this.rotationInterval);
        }
        // Clean up auto-hide timer
        if (this.autoHideTimer) {
            clearTimeout(this.autoHideTimer);
            this.autoHideTimer = null;
        }
    }

    /**
     * Filter out banners that user has dismissed
     */
    filterDismissedBanners(banners) {
        if (!banners || banners.length === 0) {
            return banners;
        }
        
        const dismissedBannerIds = this.getDismissedBannerIds();
        return banners.filter(banner => {
            const bannerId = banner.Id || banner.DeveloperName;
            return !dismissedBannerIds.includes(bannerId);
        });
    }

    /**
     * Get list of dismissed banner IDs from localStorage
     */
    getDismissedBannerIds() {
        try {
            const dismissed = localStorage.getItem('banner_dismissed_ids');
            return dismissed ? JSON.parse(dismissed) : [];
        } catch (error) {
            console.warn('Error reading dismissed banners from localStorage:', error);
            return [];
        }
    }

    /**
     * Save dismissed banner ID to localStorage
     */
    saveDismissedBanner(bannerId) {
        try {
            const dismissed = this.getDismissedBannerIds();
            if (!dismissed.includes(bannerId)) {
                dismissed.push(bannerId);
                localStorage.setItem('banner_dismissed_ids', JSON.stringify(dismissed));
            }
        } catch (error) {
            console.warn('Error saving dismissed banner to localStorage:', error);
        }
    }

    /**
     * Initialize banner display and rotation
     */
    initializeBanner() {
        if (this.banners.length === 0) {
            this.hideBanner();
            return;
        }

        // Set current banner
        this.currentBannerIndex = 0;
        this._activeIndicatorIndex = 0;
        this.currentBanner = this.banners[this.currentBannerIndex];
        
        // Validate current banner is still within date range
        if (!this.isBannerValid(this.currentBanner)) {
            this.hideBanner();
            return;
        }

        // Update animation duration from Interval_Seconds__c (convert seconds to milliseconds)
        const intervalSeconds = this.currentBanner?.Interval_Seconds__c || 12;
        this.animationDuration = intervalSeconds * 1000;

        // Check if this banner should have animation (Christmas theme)
        this.checkAndInitializeAnimation();

        // Show banner
        this.isVisible = true;

        // Set up auto-hide timer
        this.setupAutoHide();

        // Set up rotation if multiple banners
        if (this.banners.length > 1) {
            this.startRotation();
        }

        // Set up date validation check
        this.scheduleDateValidation();
    }

    /**
     * Check if current banner should have animation and initialize it
     */
    checkAndInitializeAnimation() {
        if (!this.currentBanner) {
            this.showAnimation = false;
            return;
        }

        // Check if animation is enabled in custom metadata
        const showAnimation = this.currentBanner?.Show_Animation__c === true;
        
        if (!showAnimation) {
            this.showAnimation = false;
            this.showMessage = false;
            this.animationType = null;
            return;
        }

        // Detect animation type based on banner name, label, or image names
        const bannerName = (this.currentBanner.DeveloperName || '').toLowerCase();
        const bannerLabel = (this.currentBanner.Label || '').toLowerCase();
        const mainImage = (this.currentBanner.Main_Image__c || '').toLowerCase();
        const subImage = (this.currentBanner.Sub_Image__c || '').toLowerCase();
        
        const isChristmasBanner = bannerName.includes('christmas') || 
                                  bannerLabel.includes('christmas') ||
                                  bannerName.includes('holiday') ||
                                  bannerLabel.includes('holiday');
        
        const isNewYearBanner = bannerName.includes('newyear') || 
                               bannerName.includes('new_year') ||
                               bannerName.includes('new-year') ||
                               bannerLabel.includes('new year') ||
                               bannerLabel.includes('newyear') ||
                               mainImage.includes('newyear') ||
                               subImage.includes('newyear') ||
                               bannerName.includes('schedule') ||
                               bannerLabel.includes('schedule');

        // Check if sub image exists (required for animations)
        const hasSubImage = this.currentBanner?.Sub_Image__c && 
                           this.currentBanner.Sub_Image__c.trim().length > 0;

        if (isChristmasBanner && hasSubImage) {
            this.animationType = 'christmas';
            setTimeout(() => {
                this.initializeAnimation();
            }, 300);
        } else if (isNewYearBanner && hasSubImage) {
            this.animationType = 'newyear';
            setTimeout(() => {
                this.initializeNewYearAnimation();
            }, 300);
        } else if (hasSubImage) {
            // Default to New Year animation if Show_Animation is true but type is unclear
            this.animationType = 'newyear';
            setTimeout(() => {
                this.initializeNewYearAnimation();
            }, 300);
        } else {
            this.showAnimation = false;
            this.showMessage = false;
            this.animationType = null;
        }
    }

    /**
     * Initialize Christmas animation
     */
    initializeAnimation() {
        // Reset animation applied flag
        this._animationsApplied = false;
        
        // Verify sub image URL is available
        if (!this.subImageUrl) {
            console.warn('Sub image URL not available for Santa animation');
            this.showAnimation = false;
            return;
        }
        
        // Create confetti particles
        this.createConfettiParticles();
        
        // Create flying Santa sleighs
        this.createFlyingSantas();
        
        // Create falling snowflakes
        this.createFallingSnowflakes();
        
        // Create falling ornaments
        this.createFallingOrnaments();
        
        this.showAnimation = true;
        this.showMessage = true;
        
        // Hide message after 10 seconds
        setTimeout(() => {
            if (this.showMessage) {
                this.showMessage = false;
            }
        }, 10000);
        
        // Hide animation after duration
        setTimeout(() => {
            if (this.showAnimation) {
                this.showAnimation = false;
                this._animationsApplied = false;
            }
        }, this.animationDuration);
    }

    /**
     * Initialize New Year animation
     */
    initializeNewYearAnimation() {
        // Reset animation applied flag
        this._animationsApplied = false;
        
        // Verify sub image URL is available
        if (!this.subImageUrl) {
            console.warn('Sub image URL not available for New Year animation');
            this.showAnimation = false;
            return;
        }        
        // Create confetti particles with New Year colors
        this.createNewYearConfetti();
        
        // Create year displays (2026, etc.)
        this.createYearElements();
        
        this.showAnimation = true;
        this.showMessage = true;
        
        // Hide message after 10 seconds
        setTimeout(() => {
            if (this.showMessage) {
                this.showMessage = false;
            }
        }, 10000);
        
        // Hide animation after duration
        setTimeout(() => {
            if (this.showAnimation) {
                this.showAnimation = false;
                this._animationsApplied = false;
            }
        }, this.animationDuration);
    }

    /**
     * Create confetti particles
     */
    createConfettiParticles() {
        this.confettiParticles = [];
        const burstPositions = [30, 50, 70];
        
        burstPositions.forEach((baseLeft, burstIndex) => {
            for (let i = 0; i < this.particleCount / burstPositions.length; i++) {
                const randomX = (Math.random() - 0.5) * 600;
                const left = baseLeft + (Math.random() - 0.5) * 10;
                const delay = Math.random() * 0.8 + (burstIndex * 0.2);
                const duration = Math.random() * 3 + 6;
                const color = this.getChristmasColor();
                const rotation = Math.random() * 1080;
                const size = Math.random() * 8 + 8;
                
                this.confettiParticles.push({
                    id: `${burstIndex}-${i}`,
                    left: left,
                    color: color,
                    delay: delay,
                    duration: duration,
                    randomX: randomX,
                    rotation: rotation,
                    size: size,
                    styleString: `left: ${left}%; background-color: ${color}; width: ${size}px; height: ${size}px;`
                });
            }
        });
    }

    /**
     * Create New Year confetti particles
     */
    createNewYearConfetti() {
        this.confettiParticles = [];
        const burstPositions = [20, 40, 60, 80];
        
        burstPositions.forEach((baseLeft, burstIndex) => {
            for (let i = 0; i < this.particleCount / burstPositions.length; i++) {
                const randomX = (Math.random() - 0.5) * 600;
                const left = baseLeft + (Math.random() - 0.5) * 10;
                const delay = Math.random() * 0.8 + (burstIndex * 0.2);
                const duration = Math.random() * 3 + 6;
                const color = this.getNewYearColor();
                const rotation = Math.random() * 1080;
                const size = Math.random() * 8 + 8;
                
                this.confettiParticles.push({
                    id: `newyear-${burstIndex}-${i}`,
                    left: left,
                    color: color,
                    delay: delay,
                    duration: duration,
                    randomX: randomX,
                    rotation: rotation,
                    size: size,
                    styleString: `left: ${left}%; background-color: ${color}; width: ${size}px; height: ${size}px;`
                });
            }
        });
    }

    /**
     * Create flying Santa sleighs
     */
    createFlyingSantas() {
        this.santaElements = [];
        for (let i = 0; i < this.santaCount; i++) {
            const startY = Math.random() * 60 + 10; // Upper 70% of screen
            const direction = 1; // Always left to right
            const startX = -15;
            const speed = Math.random() * 2 + 5; // 5-7 seconds
            const delay = Math.random() * 3;
            const size = Math.random() * 100 + 200; // 200-300px
            
            this.santaElements.push({
                id: `santa-${i}`,
                startX: startX,
                startY: startY,
                direction: direction,
                speed: speed,
                delay: delay,
                size: size,
                styleString: `position: absolute; top: ${startY}%; left: ${startX}%; width: ${size}px; height: ${size}px; z-index: 999998; opacity: 1; pointer-events: none;`
            });
        }
    }

    /**
     * Create year display elements (2026, etc.)
     */
    createYearElements() {
        this.yearElements = [];
        const currentYear = new Date().getFullYear();
        const yearString = currentYear.toString();
        
        // Create multiple year displays at different positions
        for (let i = 0; i < this.yearCount; i++) {
            const left = Math.random() * 80 + 10; // 10% to 90%
            const top = Math.random() * 20 + 5; // 5% to 25%
            const delay = Math.random() * 2;
            const duration = 8 + Math.random() * 4; // 8-12 seconds
            const scale = 0.8 + Math.random() * 0.4; // 0.8 to 1.2
            const rotation = (Math.random() - 0.5) * 20; // -10 to 10 degrees
            
            this.yearElements.push({
                id: `year-${i}`,
                year: yearString,
                left: left,
                top: top,
                delay: delay,
                duration: duration,
                scale: scale,
                rotation: rotation,
                styleString: `position: absolute; left: ${left}%; top: ${top}%; transform: scale(${scale}) rotate(${rotation}deg); z-index: 999999; pointer-events: none; font-size: 60px; font-weight: bold; color: #BEE6FA; text-shadow: 0 0 20px rgba(190, 230, 250, 0.8), 0 0 40px rgba(255, 255, 255, 0.6);`
            });
        }
    }

    /**
     * Create falling snowflakes
     */
    createFallingSnowflakes() {
        this.snowflakeElements = [];
        for (let i = 0; i < this.snowflakeCount; i++) {
            const left = Math.random() * 100;
            const delay = Math.random() * 2;
            const duration = Math.random() * 3 + 4;
            const size = Math.random() * 15 + 10;
            const rotation = Math.random() * 720;
            const randomX = (Math.random() - 0.5) * 200;
            
            this.snowflakeElements.push({
                id: `snowflake-${i}`,
                left: left,
                delay: delay,
                duration: duration,
                size: size,
                rotation: rotation,
                randomX: randomX,
                styleString: `left: ${left}%; width: ${size}px; height: ${size}px; top: -30px;`
            });
        }
    }

    /**
     * Create falling ornaments
     */
    createFallingOrnaments() {
        this.ornamentElements = [];
        for (let i = 0; i < this.ornamentCount; i++) {
            const left = Math.random() * 100;
            const delay = Math.random() * 1.5;
            const duration = Math.random() * 2 + 3;
            const size = Math.random() * 8 + 6;
            const randomX = (Math.random() - 0.5) * 150;
            const color = this.getChristmasColor();
            
            this.ornamentElements.push({
                id: `ornament-${i}`,
                left: left,
                delay: delay,
                duration: duration,
                size: size,
                randomX: randomX,
                color: color,
                styleString: `left: ${left}%; width: ${size}px; height: ${size}px; top: -20px; background-color: ${color};`
            });
        }
    }

    /**
     * Get Christmas-themed colors
     */
    getChristmasColor() {
        const colors = [
            '#232A40', // Renegade dark blue
            '#BEE6FA', // Renegade light blue
            '#0056b3', // Renegade blue
            '#C41E3A', // Christmas red
            '#165B33', // Christmas green
            '#FFFFFF', // White
            '#FFD700', // Gold
            '#C0C0C0', // Silver
            '#FF6B6B', // Light red
            '#90EE90', // Light green
            '#FFA500'  // Orange
        ];
        return colors[Math.floor(Math.random() * colors.length)];
    }

    /**
     * Get New Year-themed colors
     */
    getNewYearColor() {
        const colors = [
            '#BEE6FA', // Renegade light blue
            '#FFFFFF', // White
            '#FFD700', // Gold
            '#FF6B6B', // Light red
            '#4ECDC4', // Turquoise
            '#FFE66D', // Yellow
            '#A8E6CF', // Light green
            '#FF8B94', // Pink
            '#C7CEEA', // Lavender
            '#FFA500', // Orange
            '#00CED1', // Dark turquoise
            '#FF1493'  // Deep pink
        ];
        return colors[Math.floor(Math.random() * colors.length)];
    }

    /**
     * Start banner rotation based on interval
     */
    startRotation() {
        // Clear any existing interval
        if (this.rotationInterval) {
            clearInterval(this.rotationInterval);
        }

        // Get interval from current banner (in milliseconds)
        const intervalValue = this.currentBanner?.Interval_Seconds__c || 15;
        const intervalMs = intervalValue * 1000;

        // Set up rotation
        this.rotationInterval = setInterval(() => {
            this.rotateToNextBanner();
        }, intervalMs);
    }

    /**
     * Rotate to next banner
     */
    rotateToNextBanner() {
        if (this.banners.length === 0) {
            this.hideBanner();
            return;
        }

        // Stop current animation
        this.showAnimation = false;
        this.showMessage = false;
        this._animationsApplied = false;

        // Move to next banner
        this.currentBannerIndex = (this.currentBannerIndex + 1) % this.banners.length;
        this._activeIndicatorIndex = this.currentBannerIndex;
        this.currentBanner = this.banners[this.currentBannerIndex];

        // Validate banner is still valid
        if (!this.isBannerValid(this.currentBanner)) {
            // Try next banner
            this.rotateToNextBanner();
            return;
        }

        // Update animation duration from Interval_Seconds__c for new banner
        const intervalSeconds = this.currentBanner?.Interval_Seconds__c || 12;
        this.animationDuration = intervalSeconds * 1000;

        // Check and initialize animation for new banner
        this.checkAndInitializeAnimation();

        // Set up auto-hide timer for new banner
        this.setupAutoHide();

        // Restart rotation with new banner's interval
        this.startRotation();
    }

    /**
     * Check if banner is still within valid date range
     */
    isBannerValid(banner) {
        if (!banner) {
            return false;
        }

        const now = new Date();
        const startDate = new Date(banner.Start_Date_Time__c);
        const endDate = new Date(banner.End_Date_Time__c);

        return now >= startDate && now <= endDate;
    }

    /**
     * Schedule periodic date validation
     */
    scheduleDateValidation() {
        // Check every minute if any banner is still valid
        setInterval(() => {
            const validBanners = this.banners.filter(banner => this.isBannerValid(banner));
            
            if (validBanners.length === 0) {
                this.hideBanner();
            } else {
                // Update banners list
                this.banners = validBanners;
                
                // Adjust current index if needed
                if (this.currentBannerIndex >= this.banners.length) {
                    this.currentBannerIndex = 0;
                }
                
                // Update current banner
                if (this.banners.length > 0) {
                    // Adjust index if needed
                    if (this.currentBannerIndex >= this.banners.length) {
                        this.currentBannerIndex = 0;
                    }
                    this.currentBanner = this.banners[this.currentBannerIndex];
                    if (!this.isBannerValid(this.currentBanner)) {
                        this.initializeBanner();
                    }
                }
            }
        }, 60000); // Check every minute
    }

    /**
     * Setup auto-hide timer based on Interval_Seconds__c
     */
    setupAutoHide() {
        // Clear any existing auto-hide timer
        if (this.autoHideTimer) {
            clearTimeout(this.autoHideTimer);
            this.autoHideTimer = null;
        }

        // Get interval from current banner (in milliseconds)
        const intervalSeconds = this.currentBanner?.Interval_Seconds__c || 12;
        const intervalMs = intervalSeconds * 1000;
        
        // Set timer to hide banner after interval
        this.autoHideTimer = setTimeout(() => {
            this.hideBanner();
        }, intervalMs);
    }

    /**
     * Hide banner
     */
    hideBanner() {
        this.isVisible = false;
        this.showAnimation = false;
        this.showMessage = false;
        this._animationsApplied = false;
        if (this.rotationInterval) {
            clearInterval(this.rotationInterval);
            this.rotationInterval = null;
        }
        if (this.autoHideTimer) {
            clearTimeout(this.autoHideTimer);
            this.autoHideTimer = null;
        }
    }

    /**
     * Handle close button click
     */
    handleClose() {
        this.hideBanner();
    }

    /**
     * Handle "Don't show me again" checkbox change
     */
    handleDontShowAgain(event) {
        const isChecked = event.target.checked;
        if (isChecked && this.currentBanner) {
            // Save dismissed banner ID
            const bannerId = this.currentBanner.Id || this.currentBanner.DeveloperName;
            this.saveDismissedBanner(bannerId);
            // Hide the banner immediately
            this.hideBanner();
        }
    }

    /**
     * Get main image URL
     * Static resources are accessed via /resource/[ResourceName] path
     */
    get mainImageUrl() {
        if (!this.currentBanner?.Main_Image__c) {
            return null;
        }
        return `/resource/${this.currentBanner.Main_Image__c.trim()}`;
    }

    /**
     * Get sub image URL
     */
    get subImageUrl() {
        if (!this.currentBanner?.Sub_Image__c) {
            return null;
        }
        return `/resource/${this.currentBanner.Sub_Image__c.trim()}`;
    }

    /**
     * Get banner title (handles metadata field name)
     */
    get bannerTitle() {
        return this.currentBanner?.Banner_Title__c;
    }

    /**
     * Get banner message (handles metadata field name)
     */
    get bannerMessage() {
        return this.currentBanner?.Banner_Message__c;
    }

    /**
     * Get banner developer name
     */
    get bannerDeveloperName() {
        return this.currentBanner?.DeveloperName;
    }

    /**
     * Check if there are multiple banners
     */
    get hasMultipleBanners() {
        return this.banners && this.banners.length > 1;
    }

    /**
     * Check if top banner should be shown (from custom metadata)
     */
    get showTopBanner() {
        // Default to true if field is not set (backward compatibility)
        return this.currentBanner?.Show_Top_Banner__c !== false;
    }

    /**
     * Handle image load error
     */
    handleImageError(event) {
        console.warn('Banner image failed to load:', event.target.src);
        // Hide the image but keep banner visible
        event.target.style.display = 'none';
    }

    /**
     * Handle Santa image load (for debugging)
     */
    handleSantaImageLoad(event) {
    }

    renderedCallback() {
        // Update indicator dots when banner changes
        if (this.hasMultipleBanners && this.isVisible) {
            this.updateIndicatorDots();
        }

        // Apply animations after DOM is rendered (only once per animation cycle)
        if (this.showAnimation) {
            if (!this._animationsApplied) {
                this._animationsApplied = true;
                requestAnimationFrame(() => {
                    setTimeout(() => {
                        if (this.animationType === 'christmas') {
                            this.applyAnimations();
                            this.applySantaAnimations();
                            this.applySnowflakeAnimations();
                            this.applyOrnamentAnimations();
                        } else if (this.animationType === 'newyear') {
                            this.applyAnimations();
                            this.applyYearAnimations();
                        }
                    }, 100);
                });
            }
        } else {
            this._animationsApplied = false;
        }
    }

    /**
     * Apply confetti particle animations
     */
    applyAnimations() {
        const particles = this.template.querySelectorAll('.confetti');
        if (particles.length === 0) return;
        
        particles.forEach((particle, index) => {
            const particleData = this.confettiParticles[index];
            if (particleData) {
                const animationName = `confetti-fall-${index}`;
                this.addParticleKeyframe(animationName, particleData.randomX, particleData.rotation);
                particle.style.animation = `${animationName} ${particleData.duration}s linear ${particleData.delay}s forwards`;
            }
        });
    }

    /**
     * Apply Santa sleigh animations
     */
    applySantaAnimations() {
        const santas = this.template.querySelectorAll('.flying-santa');
        if (santas.length === 0) {
            console.warn('No Santa elements found in DOM');
            return;
        }
        
        santas.forEach((santa, index) => {
            const santaData = this.santaElements[index];
            if (santaData) {
                const animationName = `santa-fly-${index}`;
                this.addSantaKeyframe(animationName, santaData);
                santa.style.animation = `${animationName} ${santaData.speed}s linear ${santaData.delay}s infinite`;
                santa.style.position = 'absolute';
            }
        });
    }

    /**
     * Apply snowflake animations
     */
    applySnowflakeAnimations() {
        const snowflakes = this.template.querySelectorAll('.falling-snowflake');
        snowflakes.forEach((snowflake, index) => {
            const snowflakeData = this.snowflakeElements[index];
            if (snowflakeData) {
                const animationName = `snowflake-fall-${index}`;
                this.addSnowflakeKeyframe(animationName, snowflakeData);
                snowflake.style.animation = `${animationName} ${snowflakeData.duration}s linear ${snowflakeData.delay}s infinite`;
            }
        });
    }

    /**
     * Apply ornament animations
     */
    applyOrnamentAnimations() {
        const ornaments = this.template.querySelectorAll('.falling-ornament');
        ornaments.forEach((ornament, index) => {
            const ornamentData = this.ornamentElements[index];
            if (ornamentData) {
                const animationName = `ornament-fall-${index}`;
                this.addOrnamentKeyframe(animationName, ornamentData);
                ornament.style.animation = `${animationName} ${ornamentData.duration}s linear ${ornamentData.delay}s infinite`;
            }
        });
    }

    /**
     * Apply year element animations
     */
    applyYearAnimations() {
        const years = this.template.querySelectorAll('.year-display');
        years.forEach((year, index) => {
            const yearData = this.yearElements[index];
            if (yearData) {
                const animationName = `year-float-${index}`;
                this.addYearKeyframe(animationName, yearData);
                year.style.animation = `${animationName} ${yearData.duration}s ease-in-out ${yearData.delay}s infinite`;
            }
        });
    }

    /**
     * Add particle keyframe animation
     */
    addParticleKeyframe(animationName, randomX, rotation) {
        const existingStyle = document.getElementById(`keyframe-${animationName}`);
        if (existingStyle) return;
        
        const styleSheet = document.createElement('style');
        styleSheet.id = `keyframe-${animationName}`;
        styleSheet.textContent = `
            @keyframes ${animationName} {
                0% {
                    transform: translateY(0) translateX(0) rotate(0deg);
                    opacity: 1;
                }
                100% {
                    transform: translateY(100vh) translateX(${randomX}px) rotate(${rotation}deg);
                    opacity: 0;
                }
            }
        `;
        document.head.appendChild(styleSheet);
    }

    /**
     * Add Santa keyframe animation
     */
    addSantaKeyframe(animationName, santaData) {
        const existingStyle = document.getElementById(`keyframe-${animationName}`);
        if (existingStyle) return;
        
        const endX = 115;
        const styleSheet = document.createElement('style');
        styleSheet.id = `keyframe-${animationName}`;
        styleSheet.textContent = `
            @keyframes ${animationName} {
                0% {
                    transform: translate(${santaData.startX}vw, 0);
                    opacity: 0;
                    filter: drop-shadow(0 0 20px rgba(255, 215, 0, 0.8));
                }
                5% {
                    opacity: 1;
                }
                50% {
                    transform: translate(50vw, -5vh);
                    filter: drop-shadow(0 0 30px rgba(255, 215, 0, 1))
                            drop-shadow(0 0 40px rgba(255, 255, 255, 0.8));
                }
                95% {
                    opacity: 1;
                }
                100% {
                    transform: translate(${endX}vw, 0);
                    opacity: 0;
                    filter: drop-shadow(0 0 20px rgba(255, 215, 0, 0.8));
                }
            }
        `;
        document.head.appendChild(styleSheet);
    }

    /**
     * Add snowflake keyframe animation
     */
    addSnowflakeKeyframe(animationName, snowflakeData) {
        const existingStyle = document.getElementById(`keyframe-${animationName}`);
        if (existingStyle) return;
        
        const styleSheet = document.createElement('style');
        styleSheet.id = `keyframe-${animationName}`;
        styleSheet.textContent = `
            @keyframes ${animationName} {
                0% {
                    transform: translateY(0) translateX(0) rotate(0deg);
                    opacity: 0;
                }
                10% {
                    opacity: 1;
                }
                90% {
                    opacity: 1;
                }
                100% {
                    transform: translateY(100vh) translateX(${snowflakeData.randomX}px) rotate(${snowflakeData.rotation}deg);
                    opacity: 0;
                }
            }
        `;
        document.head.appendChild(styleSheet);
    }

    /**
     * Add ornament keyframe animation
     */
    addOrnamentKeyframe(animationName, ornamentData) {
        const existingStyle = document.getElementById(`keyframe-${animationName}`);
        if (existingStyle) return;
        
        const styleSheet = document.createElement('style');
        styleSheet.id = `keyframe-${animationName}`;
        styleSheet.textContent = `
            @keyframes ${animationName} {
                0% {
                    transform: translateY(0) translateX(0) scale(0.5);
                    opacity: 0;
                }
                5% {
                    opacity: 1;
                    transform: translateY(0) translateX(0) scale(1);
                }
                50% {
                    transform: translateY(50vh) translateX(${ornamentData.randomX * 0.5}px) scale(1.2);
                    opacity: 1;
                }
                95% {
                    opacity: 1;
                }
                100% {
                    transform: translateY(100vh) translateX(${ornamentData.randomX}px) scale(0.8);
                    opacity: 0;
                }
            }
        `;
        document.head.appendChild(styleSheet);
    }

    /**
     * Add year keyframe animation
     */
    addYearKeyframe(animationName, yearData) {
        const existingStyle = document.getElementById(`keyframe-${animationName}`);
        if (existingStyle) return;
        
        const styleSheet = document.createElement('style');
        styleSheet.id = `keyframe-${animationName}`;
        styleSheet.textContent = `
            @keyframes ${animationName} {
                0%, 100% {
                    transform: scale(${yearData.scale}) rotate(${yearData.rotation}deg) translateY(0);
                    opacity: 0.8;
                }
                50% {
                    transform: scale(${yearData.scale * 1.1}) rotate(${yearData.rotation + 5}deg) translateY(-20px);
                    opacity: 1;
                }
            }
        `;
        document.head.appendChild(styleSheet);
    }

    updateIndicatorDots() {
        const dots = this.template.querySelectorAll('.indicator-dot');
        if (dots && dots.length > 0) {
            dots.forEach((dot, index) => {
                if (index === this.currentBannerIndex) {
                    dot.classList.add('active');
                    dot.setAttribute('data-active', 'true');
                } else {
                    dot.classList.remove('active');
                    dot.setAttribute('data-active', 'false');
                }
            });
        }
    }
}