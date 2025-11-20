import { LightningElement } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';

import GALOADER from '@salesforce/resourceUrl/GALoader';
import getMeasurementId from '@salesforce/apex/RI_GoogleAnalyticsController.getMeasurementId';

export default class Ri_GaInitializer extends LightningElement {
    gaLoaded = false;
    initializationPromise;

    connectedCallback() {
        if (!this.initializationPromise) {
            this.initializationPromise = this.initializeGa();
        }
    }

    async initializeGa() {
        if (this.gaLoaded) {
            return;
        }

        try {
            const measurementId = await getMeasurementId();

            if (!measurementId) {
                // eslint-disable-next-line no-console
                console.warn('@@No GA Measurement ID configured in Google_Analytics__c custom setting');
                return;
            }

            console.log('@@GA Measurement ID:', measurementId);
            await loadScript(this, GALOADER);

            if (window.gaTracker && typeof window.gaTracker.init === 'function') {
                window.gaTracker.init(measurementId);
                this.gaLoaded = true;
            } else {
                // eslint-disable-next-line no-console
                console.error('@@GALoader static resource did not expose window.gaTracker.init');
            }
        } catch (err) {
            // eslint-disable-next-line no-console
            console.error('@@GA initialization error:', err);
        }
    }
}


