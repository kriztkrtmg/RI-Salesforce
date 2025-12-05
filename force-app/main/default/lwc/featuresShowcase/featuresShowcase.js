/**
 * @description Features Showcase Component - Consolidates all major features into a unified card-based interface
 * @author Auto-generated
 * @date 2025
 */
import { LightningElement, track, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class FeaturesShowcase extends NavigationMixin(LightningElement) {
    @track currentView = 'showcase'; // 'showcase' or feature id
    @track selectedFeature = null;

    /**
     * Feature data array containing all major features
     * Each feature has: id, title, description, iconName, gradient colors, componentName, and navigationType
     */
    get featuresData() {
        return [
            {
                id: 'pipelines',
                title: 'Policy Pipelines',
                description: 'Comprehensive view of all policy pipelines including New Business, Renewals, and Cancellations',
                iconName: 'utility:flow',
                gradient: 'purple-to-pink',
                iconContainerClass: 'feature-icon-container gradient-purple-to-pink',
                ariaLabel: 'Open Policy Pipelines',
                componentName: 'ri_ConsolidatedPolicyPipeline',
                navigationType: 'lwc',
                tabApiName: 'Consolidated_Policy_Pipeline'
            },
            {
                id: 'quick-submission',
                title: 'Quick Submission',
                description: 'Streamlined submission flow for fast and efficient policy submissions',
                iconName: 'utility:flash',
                gradient: 'green-to-emerald',
                iconContainerClass: 'feature-icon-container gradient-green-to-emerald',
                ariaLabel: 'Open Quick Submission',
                componentName: 'ri_Quick_Submission',
                navigationType: 'lwc',
                tabApiName: 'Quick_Submission'
            },
            {
                id: 'new-business',
                title: 'New Business Flow',
                description: 'Add and manage new business opportunities with our intuitive workflow',
                iconName: 'utility:add',
                gradient: 'orange-to-red',
                iconContainerClass: 'feature-icon-container gradient-orange-to-red',
                ariaLabel: 'Open New Business Flow',
                componentName: null,
                navigationType: 'tab',
                tabApiName: 'New_Business_Flow'
            },
            {
                id: 'renewal-pipeline',
                title: 'Renewal Pipeline',
                description: 'Track and manage policy renewals with advanced pipeline management tools',
                iconName: 'utility:refresh',
                gradient: 'indigo-to-purple',
                iconContainerClass: 'feature-icon-container gradient-indigo-to-purple',
                ariaLabel: 'Open Renewal Pipeline',
                componentName: 'ri_renewalPipelineLandingPage',
                navigationType: 'lwc',
                tabApiName: 'Renewal_Pipeline'
            },
            {
                id: 'lifecycle-automation',
                title: 'Lifecycle Automation',
                description: 'Automate business processes and workflows throughout the policy lifecycle',
                iconName: 'utility:settings',
                gradient: 'blue-to-indigo',
                iconContainerClass: 'feature-icon-container gradient-blue-to-indigo',
                ariaLabel: 'Open Lifecycle Automation',
                componentName: 'ri_LifecycleAutomationLayout',
                navigationType: 'lwc',
                tabApiName: 'Lifecycle_Automation_Tab'
            },
            {
                id: 'communication-automation',
                title: 'Communication Automation',
                description: 'Automate communications and notifications to improve customer engagement',
                iconName: 'utility:email',
                gradient: 'amber-to-yellow',
                iconContainerClass: 'feature-icon-container gradient-amber-to-yellow',
                ariaLabel: 'Open Communication Automation',
                componentName: 'ri_CommunicationAutomationLayout',
                navigationType: 'lwc',
                tabApiName: 'Communication_Automation_Tab'
            }
        ];
    }

    /**
     * Getter for features array
     * @returns {Array} Array of feature objects
     */
    get features() {
        return this.featuresData;
    }

    /**
     * Getter to check if we're showing the showcase view
     * @returns {Boolean} True if current view is showcase
     */
    get isShowcaseView() {
        return this.currentView === 'showcase';
    }

    /**
     * Getter to check if we're showing a feature view
     * @returns {Boolean} True if current view is a feature
     */
    get isFeatureView() {
        return this.currentView !== 'showcase';
    }

    /**
     * Getter for the currently selected feature object
     * @returns {Object} Selected feature object or null
     */
    get currentFeature() {
        return this.featuresData.find(f => f.id === this.currentView) || null;
    }

    /**
     * Getter for the header icon class of current feature
     * @returns {String} CSS class string for feature header icon
     */
    get currentFeatureHeaderIconClass() {
        if (!this.currentFeature) {
            return '';
        }
        return 'feature-header-icon gradient-' + this.currentFeature.gradient;
    }

    /**
     * Getter for the component name of current feature
     * @returns {String} Component name in kebab-case format
     */
    get currentFeatureComponent() {
        if (!this.currentFeature || !this.currentFeature.componentName) {
            return null;
        }
        // Convert camelCase to kebab-case for LWC component reference
        return this.currentFeature.componentName
            .replace(/([A-Z])/g, '-$1')
            .toLowerCase()
            .replace(/^-/, '');
    }

    /**
     * Computed properties for conditional rendering of feature components
     */
    get isPolicyPipelines() {
        return this.currentView === 'pipelines';
    }

    get isQuickSubmission() {
        return this.currentView === 'quick-submission';
    }

    get isRenewalPipeline() {
        return this.currentView === 'renewal-pipeline';
    }

    get isLifecycleAutomation() {
        return this.currentView === 'lifecycle-automation';
    }

    get isCommunicationAutomation() {
        return this.currentView === 'communication-automation';
    }

    get isNewBusinessFlow() {
        return this.currentView === 'new-business';
    }

    /**
     * Handle card click event - navigate to feature
     * @param {Event} event - Click event from feature card
     */
    handleCardClick(event) {
        const featureId = event.currentTarget.dataset.featureId;
        const feature = this.featuresData.find(f => f.id === featureId);

        if (!feature) {
            return;
        }

        // If feature uses tab navigation (FlexiPage), navigate to tab
        if (feature.navigationType === 'tab') {
            this.navigateToTab(feature.tabApiName);
        } else {
            // Otherwise, show feature component in same view
            this.selectedFeature = feature;
            this.currentView = featureId;
            
            // Dispatch event to parent component (platformHub)
            // Use setTimeout to ensure the event is dispatched after the view change
            setTimeout(() => {
                this.dispatchEvent(new CustomEvent('featureselected', {
                    detail: {
                        featureId: featureId,
                        feature: feature
                    },
                    bubbles: true,
                    composed: true
                }));
            }, 0);
        }
    }

    /**
     * Navigate to a Salesforce tab
     * @param {String} tabApiName - API name of the tab
     */
    navigateToTab(tabApiName) {
        this[NavigationMixin.Navigate]({
            type: 'standard__navItemPage',
            attributes: {
                apiName: tabApiName
            }
        });
    }

    /**
     * Handle back button click - return to showcase
     * Can be called externally from parent component
     * @param {Boolean} skipEvent - If true, don't dispatch event back to parent
     */
    @api
    handleBackToShowcase(skipEvent = false) {
        this.currentView = 'showcase';
        this.selectedFeature = null;
        
        // Dispatch event to parent component only if not called directly
        if (!skipEvent) {
            this.dispatchEvent(new CustomEvent('backtoshowcase', {
                bubbles: true,
                composed: true
            }));
        }
    }


    /**
     * Handle keyboard navigation on cards
     * @param {Event} event - Keyboard event
     */
    handleCardKeyDown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            event.currentTarget.click();
        }
    }
}

