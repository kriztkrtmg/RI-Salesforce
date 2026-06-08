import { LightningElement, track, api } from 'lwc';

export default class RI_BasicInfoSection extends LightningElement {
    @api automationName = '';
    @api lifecycleStage = '';
    @api period = '';
    @api subMenu = '';
    @api scheduleFrequency = 'Daily';
    @api executionTime = '';
    @api isActive = false;
    @api description = '';
    @api ownerId = '';
    @api userTimezone = '';
    @api showBackButton = false;
    @api lifecycleStageError = '';
    @api executionTimeError = '';
    @api showExecutionTime = false;
    
    @track isExpanded = false;
    @api isEditing = false;
    @api isViewMode = false;
    @track currentEstTime = '';
    estTimeInterval;
    
    // Options for comboboxes
    @api lifecycleStageOptions = [];
    @api periodOptions = [];
    @api subMenuOptions = [];
    @api scheduleFrequencyOptions = [];
    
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
        return this.isExpanded ? 'utility:collapse_all' : 'utility:expand_all';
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

    handlePeriodChange(event) {
        this.dispatchEvent(new CustomEvent('periodchange', {
            detail: { value: event.detail.value }
        }));
    }

    handleSubMenuChange(event) {
        this.dispatchEvent(new CustomEvent('submenuchange', {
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

    handleBack() {
        this.dispatchEvent(new CustomEvent('navigateback'));
    }
}
