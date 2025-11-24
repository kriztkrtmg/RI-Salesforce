import getMeasurementId from '@salesforce/apex/RI_GoogleAnalyticsController.getMeasurementId';
import trackEvent from '@salesforce/apex/RI_GoogleAnalyticsController.trackEvent';
import trackPageView from '@salesforce/apex/RI_GoogleAnalyticsController.trackPageView';
import { api, LightningElement } from 'lwc';

export default class RIGaInitializer extends LightningElement {
    gaInitialized = false;
    initializationPromise;

    connectedCallback() {
        if (!this.initializationPromise) {
            this.initializationPromise = this.initializeGa();
        }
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

            // Track initial page view
            await trackPageView({
                pageLocation: window.location?.href || '',
                pagePath: (window.location?.pathname || '') + (window.location?.search || ''),
                pageTitle: document.title || ''
            });

            this.gaInitialized = true;
            this.setupNavigationTracking();

        } catch (err) {
            // eslint-disable-next-line no-console
            console.error('@@GA initialization error:', err);
        }
    }

    setupNavigationTracking() {
        // Listen for URL changes in Lightning (if needed)
        // This depends on how you want to track navigation
        window.addEventListener('popstate', () => {
            this.trackCurrentPage();
        });
    }

    trackCurrentPage() {
        trackPageView({
            pageLocation: window.location?.href || '',
            pagePath: (window.location?.pathname || '') + (window.location?.search || ''),
            pageTitle: document.title || ''
        }).catch(err => {
            // eslint-disable-next-line no-console
            console.error('@@GA page view error:', err.body?.message || err.message);
        });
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