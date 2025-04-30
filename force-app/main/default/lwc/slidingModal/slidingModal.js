import { LightningElement, api } from 'lwc';

export default class SlidingModal extends LightningElement {
    @api isOpen = false;
    isClosing = false;
    isOpening = false;

    get backdropClass() {
        return `custom-backdrop ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    get containerClass() {
        return `modal-container ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    renderedCallback() {
        if (this.isOpen && !this.isClosing) {
            this.isOpening = true;
            document.body.classList.add('modal-open');
            setTimeout(() => {
                this.isOpening = false;
            }, 300);
        } else if (!this.isOpen && !this.isOpening) {
            document.body.classList.remove('modal-open');
        }
    }

    handleClose() {
        this.isClosing = true;
        setTimeout(() => {
            this.isClosing = false;
            this.dispatchEvent(new CustomEvent('close'));
        }, 300); 
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('custom-backdrop')) {
            this.handleClose();
        }
    }
}