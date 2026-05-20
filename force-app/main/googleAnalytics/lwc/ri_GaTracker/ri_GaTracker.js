import getMeasurementId from '@salesforce/apex/RI_GoogleAnalyticsController.getMeasurementId';
import trackEvent from '@salesforce/apex/RI_GoogleAnalyticsController.trackEvent';
import trackPageView from '@salesforce/apex/RI_GoogleAnalyticsController.trackPageView';
import { api, LightningElement } from 'lwc';

// Salesforce object to display name mappings
const OBJECT_MAPPINGS = {
    'Account': 'Account',
    'Agency__c': 'Agency',
    'Contact': 'Contact',
    'Dashboard': 'Dashboard',
    'Document_Mapper__c': 'Document Mapper',
    'Event': 'Event',
    'HelpMe__c': 'Help Me',
    'Inbound_Lead_Form__c': 'Inbound Lead Form',
    'Lead': 'Lead',
    'Partner__c': 'Partner',
    'Report': 'Report',
    'Task': 'Task',
    'VRNA__Agency__c': 'Agency',
    'VRNA__Call_Log__c': 'Call Log',
    'VRNA__Claims__c': 'Claims',
    'VRNA__Policy__c': 'Policy',
    'VRNA__Change_Request_Endorsement__c': 'Endorsement Request',
    'VRNA__Request__c': 'Request',
    'Website_Lead_Assignment__c': 'Website Lead Assignment'
};

// Content group mappings for standard objects (by page title keywords)
const CONTENT_GROUP_MAPPINGS = {
    'Dashboards & Reports': ['Dashboard', 'Report'],
    'People & Organizations': ['Account', 'Agency', 'Contact', 'Lead', 'Partner'],
    'Policies & Requests': ['Polic', 'Request', 'Claim'],
    'Activities': ['Call Log', 'Event', 'Help Me', 'SMS', 'Task'],
    'Admin': ['Setup', 'Document Mapper']
};

// Content group mappings for custom pages (by URL path keywords)
const CUSTOM_PAGE_GROUPS = {
    'Home': ['/lightning/page/home'],
    'Setup': ['/lightning/setup/'],
    'Pipelines': ['_Pipeline', 'Pipeline'],
    'Flows': ['New_Business_Flow', 'Quick_Submission'],
    'Tools': ['Carrier_Appointment_List', 'Carrier_Library_V2',
        'Carrier_Login_Management', 'Inbound_Lead_Form', 'Partner_Bank',
        'Website Lead Assignment'],
    'Automation': ['Automation'],
    'Goals': ['Goal_Setting']
};

// Custom Lightning page URL to display name mappings
const CUSTOM_PAGE_NAMES = {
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

    async trackCurrentPage() {
        const currentUrl = window.location?.href || '';

        // Don't track if we just tracked this URL
        if (currentUrl === this.lastTrackedUrl) {
            return;
        }

        this.lastTrackedUrl = currentUrl;

        const pagePath = (window.location?.pathname || '') + (window.location?.search || '');
        const pageTitle = this.derivePageName(pagePath);
        const contentGroup = this.deriveContentGroup(pagePath, pageTitle);

        // Build PageViewData object
        const pageViewData = {
            pageTitle: pageTitle,
            pageLocation: currentUrl,
            pagePath: pagePath,
            contentGroup: contentGroup,
            additionalParams: { record_id: this.extractRecordId(pagePath) }
        };

        // Track page view (Apex will fetch metadata internally)
        trackPageView({ data: pageViewData }).then(() => {
            // eslint-disable-next-line no-console
            console.log('@@GA page view sent:', pageTitle, '| Group:', contentGroup);
        }).catch(err => {
            // eslint-disable-next-line no-console
            console.error('@@GA page view error:', err.body?.message || err.message);
        });

        // Start engagement timer for this page
        this.startEngagementTimer(pageTitle, currentUrl, pagePath, contentGroup);
    }

    extractRecordId(pagePath) {
        // Extract 15 or 18 character Salesforce ID from record page URLs
        const match = pagePath.match(/\/lightning\/r\/[^/]+\/([a-zA-Z0-9]{15,18})\//);
        return match ? match[1] : null;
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
        // Check custom page groups (by URL path)
        for (const [groupName, pathKeywords] of Object.entries(CUSTOM_PAGE_GROUPS)) {
            if (pathKeywords.some(keyword => pagePath.includes(keyword))) {
                return groupName;
            }
        }

        // Check standard object groups (by page title)
        if (pagePath.includes('/lightning/o/') || pagePath.includes('/lightning/r/')) {
            for (const [groupName, titleKeywords] of Object.entries(CONTENT_GROUP_MAPPINGS)) {
                if (titleKeywords.some(keyword => pageTitle.includes(keyword))) {
                    return groupName;
                }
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
        else if (pagePath.includes('/lightning/setup/')) {
            return 'Setup';
        }
        // === CUSTOM LIGHTNING TABS (/lightning/n/) ===
        else if (pagePath.includes('/lightning/n/')) {
            for (const [urlKey, displayName] of Object.entries(CUSTOM_PAGE_NAMES)) {
                if (pagePath.includes(urlKey)) {
                    return displayName;
                }
            }
            // Generic fallback for unrecognized custom tabs
            const match = pagePath.match(/\/lightning\/n\/([^/?]+)/);
            return match ? match[1].replace(/_/g, ' ') : 'Custom Tab';
        }
        // === LIST VIEWS ===
        else if (pagePath.includes('/lightning/o/')) {
            // Extract object API name from URL (first segment after /o/)
            const objectMatch = pagePath.match(/\/lightning\/o\/([^/]+)\//);
            const objectApiName = objectMatch ? objectMatch[1] : null;

            // Check if we have a display name mapping
            if (objectApiName && OBJECT_MAPPINGS[objectApiName]) {
                return `${OBJECT_MAPPINGS[objectApiName]} List`;
            }

            // Generic fallback - never expose internal names
            return 'Other List';
        }
        // === RECORD PAGES ===
        else if (pagePath.includes('/lightning/r/')) {
            // Extract object API name from URL (first segment after /r/)
            const objectMatch = pagePath.match(/\/lightning\/r\/([^/]+)\//);
            const objectApiName = objectMatch ? objectMatch[1] : null;

            // Check if we have a display name mapping
            if (objectApiName && OBJECT_MAPPINGS[objectApiName]) {
                return `${OBJECT_MAPPINGS[objectApiName]} Record`;
            }

            // Generic fallback - never expose record IDs
            return 'Other Record';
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

