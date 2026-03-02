import { LightningElement, api, track } from 'lwc';

/**
 * Policy Layout Accordion Wrapper
 * Provides collapsible sections for all policy layout components
 */
export default class RiPolicyLayoutAccordion extends LightningElement {
    @api recordId; // Policy Record Id
    
    // Section collapse states - Only Policy Information is open by default
    @track sections = {
        policyInformation: { collapsed: false, label: 'Policy Information' },
        issuingBilling: { collapsed: true, label: 'Issuing & Billing' },
        agencyTeam: { collapsed: true, label: 'Agency and Team' },
        otherPolicies: { collapsed: true, label: 'Other Policies', count: 0 },
        otherOpportunities: { collapsed: true, label: 'Other Opportunities', count: 0 },
        contacts: { collapsed: true, label: 'Contacts' }
    };

    @track policies = [];
    @track opportunities = [];

    /**
     * Handle section toggle
     */
    handleSectionToggle(event) {
        const sectionKey = event.currentTarget.dataset.section;
        if (sectionKey && this.sections[sectionKey]) {
            this.sections[sectionKey].collapsed = !this.sections[sectionKey].collapsed;
            // Force re-render
            this.sections = { ...this.sections };
        }
    }

    /**
     * Get chevron icon for a section
     */
    getChevronIcon(sectionKey) {
        return this.sections[sectionKey]?.collapsed ? 'utility:chevrondown' : 'utility:chevronup';
    }

    // Computed properties for chevron icons
    get policyInformationChevron() {
        return this.getChevronIcon('policyInformation');
    }

    get issuingBillingChevron() {
        return this.getChevronIcon('issuingBilling');
    }

    get agencyTeamChevron() {
        return this.getChevronIcon('agencyTeam');
    }

    get otherPoliciesChevron() {
        return this.getChevronIcon('otherPolicies');
    }

    get otherOpportunitiesChevron() {
        return this.getChevronIcon('otherOpportunities');
    }

    get contactsChevron() {
        return this.getChevronIcon('contacts');
    }

    // Computed properties for collapsed states
    get isPolicyInformationCollapsed() {
        return this.sections.policyInformation.collapsed;
    }

    get isIssuingBillingCollapsed() {
        return this.sections.issuingBilling.collapsed;
    }

    get isAgencyTeamCollapsed() {
        return this.sections.agencyTeam.collapsed;
    }

    get isOtherPoliciesCollapsed() {
        return this.sections.otherPolicies.collapsed;
    }

    get isOtherOpportunitiesCollapsed() {
        return this.sections.otherOpportunities.collapsed;
    }

    get isContactsCollapsed() {
        return this.sections.contacts.collapsed;
    }

    /**
     * Get CSS class for contacts content (hide when collapsed)
     */
    get contactsContentClass() {
        return this.isContactsCollapsed ? 'section-content collapsed' : 'section-content';
    }

    /**
     * Handle toggle policies section
     */
    handleTogglePolicies() {
        this.sections.otherPolicies.collapsed = !this.sections.otherPolicies.collapsed;
        this.sections = { ...this.sections };
    }

    /**
     * Handle toggle opportunities section
     */
    handleToggleOpportunities() {
        this.sections.otherOpportunities.collapsed = !this.sections.otherOpportunities.collapsed;
        this.sections = { ...this.sections };
    }

    /**
     * Handle new contact click
     */
    handleNewContactClick(event) {
        event.stopPropagation(); // Prevent section toggle
        
        // First, ensure the contacts section is expanded
        if (this.isContactsCollapsed) {
            this.sections.contacts.collapsed = false;
            this.sections = { ...this.sections };
        }
        
        // Use setTimeout to ensure the component is rendered after state update
        setTimeout(() => {
            const contactsComponent = this.template.querySelector('c-ri_-linked-contacts-summary');
            if (contactsComponent) {
                contactsComponent.openNewContactModal();
            }
        }, 0);
    }
}

