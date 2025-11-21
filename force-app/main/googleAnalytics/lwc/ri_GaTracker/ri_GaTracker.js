import getMeasurementId from '@salesforce/apex/RI_GoogleAnalyticsController.getMeasurementId';
import trackEvent from '@salesforce/apex/RI_GoogleAnalyticsController.trackEvent';
import trackPageView from '@salesforce/apex/RI_GoogleAnalyticsController.trackPageView';
import { api, LightningElement } from 'lwc';

export default class RIGaTracker extends LightningElement {
    gaInitialized = false;
    initializationPromise;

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

            // Track page view with all required parameters
            await trackPageView({
                pageTitle: this.pageName || document.title || '',
                pageLocation: window.location?.href || '',
                pagePath: (window.location?.pathname || '') + (window.location?.search || '')
            });

            this.gaInitialized = true;

        } catch (err) {
            // eslint-disable-next-line no-console
            console.error('@@GA initialization error:', err);
        }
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

