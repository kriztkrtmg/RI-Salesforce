import getMeasurementId from '@salesforce/apex/RI_GoogleAnalyticsController.getMeasurementId';
import trackEvent from '@salesforce/apex/RI_GoogleAnalyticsController.trackEvent';
import trackPageView from '@salesforce/apex/RI_GoogleAnalyticsController.trackPageView';
import { api, LightningElement } from 'lwc';

// Salesforce object to display name mappings
const OBJECT_MAPPINGS = {
    'Account': 'Account',
    'Contact': 'Contact',
    'Dashboard': 'Dashboard',
    'Event': 'Event',
    'HelpMe__c': 'Help Me',
    'Lead': 'Lead',
    'Report': 'Report',
    'Task': 'Task',
    'VRNA__Agency__c': 'Agency',
    'VRNA__Call_Log__c': 'Call Log',
    'VRNA__Partner__c': 'Partner',
    'VRNA__Policy__c': 'Policy',
    'VRNA__Request__c': 'Request'
};

export default class RIGaTracker extends LightningElement {
    gaInitialized = false;
    initializationPromise;
    lastTrackedUrl = '';
    engagementTimer;
    engagementStartTime;
    maxEngagementPings = 20; // Stop after 20 pings (20 minutes)
    engagementPingCount = 0;

    /**
     * @description Logical page name to track (e.g., 'Home Dashboard', 'Policy', 'Account')
     * Set this in App Builder or when using the component
     */
    @api pageName;

    connectedCallback() {
        if (!this.initializationPromise) {
            this.initializationPromise = this.initializeGa();
        }
    }

    disconnectedCallback() {
        // Clean up event listeners
        if (this.navigationObserver) {
            this.navigationObserver.disconnect();
        }
        // Clean up engagement timer
        this.stopEngagementTimer();
    }

    async initializeGa() {
        if (this.gaInitialized) {
            return;
        }

        try {
            const measurementId = await getMeasurementId();

            if (!measurementId) {
                // eslint-disable-next-line no-console
                console.warn('@@GA Measurement ID not configured in custom settings');
                return;
            }
            this.gaInitialized = true;

            // Track initial page view
            this.trackCurrentPage();

            // Set up navigation tracking
            this.setupNavigationTracking();

        } catch (err) {
            // eslint-disable-next-line no-console
            console.error('@@GA initialization error:', err);
        }
    }

    setupNavigationTracking() {
        // Track URL changes with popstate (browser back/forward)
        window.addEventListener('popstate', () => {
            this.trackCurrentPage();
        });

        // Use MutationObserver to detect Lightning navigation
        this.navigationObserver = new MutationObserver(() => {
            const currentUrl = window.location?.href || '';
            if (currentUrl !== this.lastTrackedUrl) {
                // Small delay to ensure page title is updated
                setTimeout(() => {
                    this.trackCurrentPage();
                }, 300);
            }
        });

        // Observe changes to document title and body
        if (document.body) {
            this.navigationObserver.observe(document.body, {
                childList: true,
                subtree: true
            });
        }

        // Also observe title changes
        if (document.head) {
            this.navigationObserver.observe(document.head, {
                childList: true,
                subtree: true
            });
        }
    }

    trackCurrentPage() {
        const currentUrl = window.location?.href || '';

        // Don't track if we just tracked this URL
        if (currentUrl === this.lastTrackedUrl) {
            return;
        }

        this.lastTrackedUrl = currentUrl;

        const pagePath = (window.location?.pathname || '') + (window.location?.search || '');
        const pageTitle = this.derivePageName(pagePath);
        const contentGroup = this.deriveContentGroup(pagePath, pageTitle);

        trackPageView({
            pageTitle: pageTitle,
            pageLocation: currentUrl,
            pagePath: pagePath,
            contentGroup: contentGroup
        }).then(() => {
            // eslint-disable-next-line no-console
            console.log('@@GA page view sent successfully for:', pageTitle, '| Group:', contentGroup);
        }).catch(err => {
            // eslint-disable-next-line no-console
            console.error('@@GA page view error:', err.body?.message || err.message);
        });

        // Start engagement timer for this page
        this.startEngagementTimer(pageTitle, currentUrl, pagePath, contentGroup);
    }

    startEngagementTimer(pageTitle, pageLocation, pagePath, contentGroup) {
        // Stop any existing timer
        this.stopEngagementTimer();

        // Reset engagement tracking
        this.engagementStartTime = Date.now();
        this.engagementPingCount = 0;

        // Send engagement ping every 30 seconds
        this.engagementTimer = setInterval(() => {
            // Only track if page is visible
            if (document.visibilityState !== 'visible') {
                return;
            }

            // Stop after max pings to avoid overwhelming server
            if (this.engagementPingCount >= this.maxEngagementPings) {
                this.stopEngagementTimer();
                return;
            }

            this.engagementPingCount++;
            const engagementTime = Date.now() - this.engagementStartTime;

            // Send engagement event to GA
            trackEvent({
                eventName: 'user_engagement',
                eventParams: {
                    page_title: pageTitle,
                    page_location: pageLocation,
                    page_path: pagePath,
                    content_group: contentGroup,
                    engagement_time_msec: engagementTime
                }
            }).catch(err => {
                // eslint-disable-next-line no-console
                console.error('@@GA engagement ping error:', err.body?.message || err.message);
            });
        }, 30000); // Every 30 seconds
    }

    stopEngagementTimer() {
        if (this.engagementTimer) {
            clearInterval(this.engagementTimer);
            this.engagementTimer = null;
        }
    }

    deriveContentGroup(pagePath, pageTitle) {
        // Standard pages
        if (pagePath.includes('/lightning/page/home')) {
            return 'Home';
        }
        if (pagePath.includes('/lightning/setup/')) {
            return 'Setup';
        }

        // Custom Lightning Pages
        if (pagePath.includes('_Pipeline') || pagePath.includes('Pipeline')) {
            return 'Pipelines';
        }

        // Flows: Interactive multi-step processes with LWCs
        if (pagePath.includes('New_Business_Flow') || pagePath.includes('Quick_Submission')) {
            return 'Flows';
        }

        // Tools: Lookup/reference utilities and configuration
        if (pagePath.includes('Carrier_Appointment_List') || pagePath.includes('Carrier_Library') ||
            pagePath.includes('Carrier_Login_Management') || pagePath.includes('Inbound_Lead_Form') ||
            pagePath.includes('Partner_Bank')) {
            return 'Tools';
        }

        // Automation configuration
        if (pagePath.includes('Automation')) {
            return 'Automation';
        }

        // Goals
        if (pagePath.includes('Goal_Setting')) {
            return 'Goals';
        }

        // Standard Objects (List Views and Record Pages)
        if (pagePath.includes('/lightning/o/') || pagePath.includes('/lightning/r/')) {
            if (pageTitle.includes('Dashboard') || pageTitle.includes('Report')) {
                return 'Dashboards & Reports';
            }
            if (pageTitle.includes('Account') || pageTitle.includes('Agency') ||
                pageTitle.includes('Contact') || pageTitle.includes('Lead') ||
                pageTitle.includes('Partner')) {
                return 'People & Organizations';
            }
            if (pageTitle.includes('Polic') || pageTitle.includes('Request')) {
                return 'Policies & Requests';
            }
            if (pageTitle.includes('Call Log') || pageTitle.includes('Event') ||
                pageTitle.includes('Help Me') || pageTitle.includes('SMS') ||
                pageTitle.includes('Task')) {
                return 'Activities';
            }
            // Fallback for other objects
            return pagePath.includes('/lightning/o/') ? 'List Views' : 'Records';
        }

        return 'Other';
    }

    derivePageName(pagePath) {
        // If pageName is set in App Builder, use it
        if (this.pageName) {
            return this.pageName;
        }

        // === STANDARD PAGES ===
        if (pagePath.includes('/lightning/page/home')) {
            return 'Home';
        }
        if (pagePath.includes('/lightning/setup/')) {
            return 'Setup';
        }

        // === CUSTOM LIGHTNING PAGES ===
        const customPages = {
            'Cancellation_Pipeline': 'Cancellation Pipeline',
            'Carrier_Appointment_List': 'Carrier Appointments',
            'Carrier_Library_V2': 'Carrier Library',
            'Carrier_Login_Management': 'Carrier Login Management',
            'Communication_Automation_Tab': 'Communication Automation',
            'Consolidated_Policy_Pipeline': 'Consolidated Policy Pipeline',
            'Goal_Setting': 'Goal Setting',
            'Inbound_Lead_Form__c': 'Inbound Lead Form',
            'Lifecycle_Automation_Tab': 'Lifecycle Automation',
            'New_Business_Flow': 'New Business Flow',
            'Partner_Bank': 'Partner Bank',
            'Policy_Pipeline': 'Policy Pipeline',
            'Quick_Submission': 'Quick Submission',
            'Renewal_Pipeline': 'Renewal Pipeline',
            'Underwriter_Pipeline': 'Underwriter Pipeline'
        };

        for (const [key, name] of Object.entries(customPages)) {
            if (pagePath.includes(key)) {
                return name;
            }
        }

        // === LIST VIEWS ===
        if (pagePath.includes('/lightning/o/')) {
            for (const [objectName, displayName] of Object.entries(OBJECT_MAPPINGS)) {
                if (pagePath.includes(`/lightning/o/${objectName}/`)) {
                    return `${displayName} List`;
                }
            }

            // Generic list view fallback
            const match = pagePath.match(/\/lightning\/o\/([^/]+)\//);
            return match ? `${match[1]} List` : 'List View';
        }
        // === RECORD PAGES ===
        else if (pagePath.includes('/lightning/r/')) {
            for (const [objectName, displayName] of Object.entries(OBJECT_MAPPINGS)) {
                if (pagePath.includes(`/lightning/r/${objectName}/`)) {
                    return `${displayName} Record`;
                }
            }

            // Generic record page fallback
            const match = pagePath.match(/\/lightning\/r\/([^/]+)\//);
            return match ? `${match[1]} Record` : 'Record Page';
        }

        // === FALLBACK ===
        return document.title || 'Unknown Page';
    }

    /**
     * @description Public method to track custom events from other components
     * @param {String} eventName - The name of the event to track
     * @param {Object} eventParams - Map of event parameters
     */
    @api
    trackCustomEvent(eventName, eventParams) {
        if (!this.gaInitialized) {
            // eslint-disable-next-line no-console
            console.warn('@@GA not initialized yet');
            return;
        }

        trackEvent({ eventName, eventParams })
            .catch(err => {
                // eslint-disable-next-line no-console
                console.error('@@GA event tracking error:', err.body?.message || err.message);
            });
    }
}

