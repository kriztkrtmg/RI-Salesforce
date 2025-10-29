import { LightningElement, track, api } from 'lwc';

export default class RI_BasicInfoSection extends LightningElement {
    @api automationName = '';
    @api targetObject = 'VRNA__Policy__c';
    @api lifecycleStage = '';
    @api scheduleFrequency = 'Daily';
    @api executionTime = '';
    @api isActive = false;
    @api description = '';
    @api userTimezone = '';
    @api lifecycleStageError = '';
    @api executionTimeError = '';
    @api showExecutionTime = false;
    
    @track isExpanded = true;
    
    // Options for comboboxes
    @api targetObjectOptions = [];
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
    }
    
    handleAutomationNameChange(event) {
        this.dispatchEvent(new CustomEvent('automationnamechange', {
            detail: { value: event.detail.value }
        }));
    }
    
    handleTargetObjectChange(event) {
        this.dispatchEvent(new CustomEvent('targetobjectchange', {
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
        this.dispatchEvent(new CustomEvent('isactivechange', {
            detail: { value: event.detail.checked }
        }));
    }
    
    handleDescriptionChange(event) {
        this.dispatchEvent(new CustomEvent('descriptionchange', {
            detail: { value: event.detail.value }
        }));
    }
}
