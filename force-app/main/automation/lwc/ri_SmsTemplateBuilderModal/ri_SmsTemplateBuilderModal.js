import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiSmsTemplateBuilderModal extends LightningElement {
    @api showModal = false;
    @api recipientType;
    @api targetObjectType;
    @api lifecycleStage;
    
    @track isLoading = false;

    connectedCallback() {
        // Add event listener for template creation
        this.addEventListener('templaterefreshed', this.handleTemplateRefreshed.bind(this));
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

    handleTemplateRefreshed(event) {
        // Show success message
        this.showToast('Success', 'SMS template created successfully!', 'success');
        
        // Close modal
        this.handleCloseModal();
        
        // Dispatch event to parent to refresh template list
        const refreshEvent = new CustomEvent('templaterefreshed', {
            detail: {
                templateId: event.detail.templateId,
                templateName: event.detail.templateName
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

