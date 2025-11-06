import { LightningElement, track, api } from 'lwc';

export default class RI_BasicInfoSection extends LightningElement {
    @api automationName = '';
    @api lifecycleStage = '';
    @api scheduleFrequency = 'Daily';
    @api executionTime = '';
    @api isActive = false;
    @api description = '';
    @api userTimezone = '';
    @api lifecycleStageError = '';
    @api executionTimeError = '';
    @api showExecutionTime = false;
    
    @track isExpanded = true; // Always expanded as it's the first section
    @api isEditing = false; // Track if we're in edit/clone mode
    
    // Options for comboboxes
    @api lifecycleStageOptions = [];
    @api scheduleFrequencyOptions = [];
    
    get accordionIcon() {
        return this.isExpanded ? 'utility:down' : 'utility:right';
    }
    
    get contentClass() {
        return this.isExpanded ? 'section-content expanded' : 'section-content collapsed';
    }
    
    handleToggle() {
        this.isExpanded = !this.isExpanded;
        
        // Scroll into view when expanding
        if (this.isExpanded) {
            this.scrollToSection();
        }
    }

    // Public method to expand and scroll to this section
    @api
    expandAndScroll() {
        this.isExpanded = true;
        this.scrollToSection();
    }

    scrollToSection() {
        setTimeout(() => {
            const section = this.template.querySelector('.modal-section-box');
            if (section) {
                section.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }, 150);
    }
    
    handleAutomationNameChange(event) {
        this.dispatchEvent(new CustomEvent('automationnamechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleLifecycleStageChange(event) {
        this.dispatchEvent(new CustomEvent('lifecyclestagechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleScheduleFrequencyChange(event) {
        this.dispatchEvent(new CustomEvent('schedulefrequencychange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleExecutionTimeChange(event) {
        this.dispatchEvent(new CustomEvent('executiontimechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleIsActiveChange(event) {

        const checkedValue = event.detail.checked;
        
        this.dispatchEvent(new CustomEvent('isactivechange', {
            detail: { value: checkedValue }
        }));
    }
    
    handleDescriptionChange(event) {
        this.dispatchEvent(new CustomEvent('descriptionchange', {
            detail: { value: event.detail.value }
        }));
    }

    handleNext() {
        this.dispatchEvent(new CustomEvent('navigatenext'));
    }
}
