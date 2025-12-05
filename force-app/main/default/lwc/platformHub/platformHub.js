/**
 * @description Platform Hub Wrapper Component - Static navigation bar with embedded features showcase
 * @author Auto-generated
 * @date 2025
 */
import { LightningElement, track } from 'lwc';

export default class PlatformHub extends LightningElement {
    @track selectedFeature = null;

    /**
     * Getter to check if nav bar should be shown
     * @returns {Boolean} True if feature is selected
     */
    get showNavBar() {
        return this.selectedFeature !== null;
    }

    /**
     * Getter for content area class
     * @returns {String} CSS class string
     */
    get contentClass() {
        return this.showNavBar ? 'hub-content hub-content--with-nav' : 'hub-content';
    }

    /**
     * Handle navigation back to showcase
     * @param {Event} event - Click event from breadcrumb link or custom event from child
     */
    handleBackToShowcase(event) {
        if (event) {
            event.preventDefault();
            event.stopPropagation();
        }
        this.selectedFeature = null;
        // Notify child component to reset its view
        // Use setTimeout to ensure DOM is ready
        setTimeout(() => {
            const showcaseComponent = this.template.querySelector('c-features-showcase');
            if (showcaseComponent && typeof showcaseComponent.handleBackToShowcase === 'function') {
                showcaseComponent.handleBackToShowcase(true); // Pass true to skip event dispatch
            }
        }, 0);
    }

    /**
     * Handle feature selection from child component
     * @param {Event} event - Custom event from featuresShowcase
     */
    handleFeatureSelected(event) {
        if (event && event.detail && event.detail.feature) {
            this.selectedFeature = event.detail.feature;
        }
    }
}

