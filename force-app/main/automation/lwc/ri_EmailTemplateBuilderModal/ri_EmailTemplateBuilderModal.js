import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiEmailTemplateBuilderModal extends LightningElement {
    @api showModal = false;
    @api recipientType;
    @api targetObjectType;
    @api lifecycleStage;
    // When set, the embedded builder opens in edit mode for this existing template.
    @api editingTemplateId;

    @track isLoading = false;

    get headingTitle() {
        return this.editingTemplateId ? 'Edit Email Template' : 'Create Email Template';
    }

    connectedCallback() {
        console.log('EmailTemplateBuilderModal connected - lifecycleStage:', this.lifecycleStage);
        console.log('EmailTemplateBuilderModal connected - recipientType:', this.recipientType);
        console.log('EmailTemplateBuilderModal connected - targetObjectType:', this.targetObjectType);
        // Add event listener for template creation
        this.addEventListener('templatecreated', this.handleTemplateCreated.bind(this));
    }

    renderedCallback() {
        if (this.showModal) {
            // Add attribute to prevent body scroll and trigger animations
            this.template.host.setAttribute('data-modal-open', 'true');
            
            // Force a reflow to ensure animations work
            setTimeout(() => {
                const slider = this.template.querySelector('.template-builder-slider');
                const backdrop = this.template.querySelector('.template-builder-backdrop');
                
                if (slider) {
                    slider.classList.add('show');
                }
                if (backdrop) {
                    backdrop.classList.add('show');
                }
            }, 10);
        }
    }

    handleCloseModal() {
        // Remove animation classes first
        const slider = this.template.querySelector('.template-builder-slider');
        const backdrop = this.template.querySelector('.template-builder-backdrop');
        
        if (slider) {
            slider.classList.remove('show');
        }
        if (backdrop) {
            backdrop.classList.remove('show');
        }
        
        // Remove modal attribute
        this.template.host.removeAttribute('data-modal-open');
        
        // Hide modal after animation
        setTimeout(() => {
            this.showModal = false;
            const closeEvent = new CustomEvent('closemodal');
            this.dispatchEvent(closeEvent);
        }, 300);
    }

    handleTemplateCreated(event) {
        const isUpdate = !!(event.detail && event.detail.isUpdate);
        this.showToast('Success', isUpdate ? 'Email template updated successfully!' : 'Email template created successfully!', 'success');

        // Close modal
        this.handleCloseModal();

        // Dispatch event to parent to refresh template list
        const refreshEvent = new CustomEvent('templaterefreshed', {
            detail: {
                templateId: event.detail.templateId,
                templateName: event.detail.templateName,
                isUpdate
            }
        });
        this.dispatchEvent(refreshEvent);
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}
