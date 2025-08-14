/**
 * @description       : Quick Action Cell component for the Renewal Pipeline
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-22-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track } from 'lwc';

export default class QuickActionCell extends LightningElement {
    @api typeAttributes;
    showDocumentModal = false;
    showNotesModal = false;
    showContactModal = false;
    showTaskModal = false;
    disableSMS = true;
    
    @track activeTab = 'call';

    handleContactClick() {
        this.showContactModal = true;
        this.activeTab = 'call'; // Default to call tab
    }

    handleTabClick(event) {
        const tabName = event.currentTarget.dataset.tab;
        this.activeTab = tabName;
    }

    handleTaskClick() {
        this.showTaskModal = true;
    }

    handleNoteClick() {
        this.showNotesModal = true;
    }

    handleDocumentClick() {
        this.showDocumentModal = true;
    }

    closeContactModal() {
        this.showContactModal = false;
    }

    closeTaskModal() {
        this.showTaskModal = false;
    }

    closeNotesModal() {
        this.showNotesModal = false;
    }

    closeDocumentModal() {
        this.showDocumentModal = false;
    }

    // Computed properties for tab styling
    get contactActiveTab() {
        return this.activeTab === 'call' ? 'active' : '';
    }

    get emailActiveTab() {
        return this.activeTab === 'email' ? 'active' : '';
    }

    get smsActiveTab() {
        return this.activeTab === 'sms' ? 'active' : '';
    }

    // Computed properties for tab content visibility
    get isCallTab() {
        return this.activeTab === 'call';
    }

    get isEmailTab() {
        return this.activeTab === 'email';
    }

    get isSMSTab() {
        return this.activeTab === 'sms';
    }
}