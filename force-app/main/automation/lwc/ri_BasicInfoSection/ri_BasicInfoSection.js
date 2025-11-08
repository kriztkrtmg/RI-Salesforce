import { LightningElement, track, api } from 'lwc';

export default class RI_BasicInfoSection extends LightningElement {
    @api automationName = '';
    @api lifecycleStage = '';
    @api scheduleFrequency = 'Daily';
    @api executionTime = '';
    @api isActive = false;
    @api description = '';
    @api ownerId = '';
    @api showOwnerField = false;
    @api userTimezone = '';
    @api lifecycleStageError = '';
    @api executionTimeError = '';
    @api showExecutionTime = false;
    
    @track isExpanded = true; // Always expanded as it's the first section
    @api isEditing = false; // Track if we're in edit/clone mode
    @track currentEstTime = '';
    estTimeInterval;
    
    // Options for comboboxes
    @api lifecycleStageOptions = [];
    @api scheduleFrequencyOptions = [];
    
    // Filter criteria for User lookup
    get userFilterCriteria() {
        return {
            criteria: [
                {
                    fieldPath: 'IsActive',
                    operator: 'eq',
                    value: true
                }
            ]
        };
    }
    
    connectedCallback() {
        this.updateCurrentEstTime();
        // Update EST time every second
        this.estTimeInterval = setInterval(() => {
            this.updateCurrentEstTime();
        }, 1000);
    }

    disconnectedCallback() {
        // Clear interval when component is destroyed
        if (this.estTimeInterval) {
            clearInterval(this.estTimeInterval);
        }
    }

    updateCurrentEstTime() {
        const now = new Date();
        const formatter = new Intl.DateTimeFormat('en-US', {
            timeZone: 'America/New_York',
            year: 'numeric',
            month: '2-digit',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit',
            second: '2-digit',
            hour12: true
        });
        
        const parts = formatter.formatToParts(now);
        const month = parts.find(p => p.type === 'month').value;
        const day = parts.find(p => p.type === 'day').value;
        const year = parts.find(p => p.type === 'year').value;
        const hour = parts.find(p => p.type === 'hour').value;
        const minute = parts.find(p => p.type === 'minute').value;
        const second = parts.find(p => p.type === 'second').value;
        const dayPeriod = parts.find(p => p.type === 'dayPeriod').value;
        
        this.currentEstTime = `${month}/${day}/${year} ${hour}:${minute}:${second} ${dayPeriod} EST`;
    }
    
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
    
    handleOwnerChange(event) {
        // lightning-record-picker uses event.detail.recordId for the selected record
        const newOwnerId = event.detail.recordId;
        this.dispatchEvent(new CustomEvent('ownerchange', {
            detail: { value: newOwnerId }
        }));
    }

    handleNext() {
        this.dispatchEvent(new CustomEvent('navigatenext'));
    }
}
