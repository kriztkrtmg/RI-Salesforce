import { LightningElement, api, track } from 'lwc';

export default class Ri_LeadBankCategory extends LightningElement {
    
    @api isLeadAdmin = false;

    @api assignedLeads;
    @api assignedCount;
    
    assignedPageNumber = 1;

    @api unassignedLeads;
    @api unassignedCount;
    unassignedPageNumber = 1;
    
    @api claimedLeads;
    @api claimedCount;
    claimedPageNumber = 1;
    
    @api isLoading;
    @api pageSize;

    openPartialTab = true; // UnAssigned for Admin, Assigned for User
    openFullTab = false; // Assigned for Admin, Claimed for User

    handleToggle(event) {
        const category = event.currentTarget.dataset.category;
        if(category === 'partial') {
            if (!this.openPartialTab) {
                this.openPartialTab = true;
                this.openFullTab = false;
            }
        } else if(category === 'full') {
            if (!this.openFullTab) {
                this.openFullTab = true;
                this.openPartialTab = false;
            }
        }
    }

    handleAddNew() {
        this.dispatchEvent(new CustomEvent('handlenewlead', {}));
    }

    handleItemPageNavigate(event) {
        const { category, method } = event.detail;
        if(this.isLeadAdmin) {
            if(category === 'partial') {
                this.unassignedPageNumber = method === 'previousPage' ? this.unassignedPageNumber - 1 : this.unassignedPageNumber + 1;
                this.dispatchEvent(new CustomEvent('pagenavigate', {
                    detail: {
                        category: 'unassigned',
                        pageNumber: this.unassignedPageNumber
                    }
                }));
            } else if(category === 'full') {
                this.assignedPageNumber = method === 'previousPage' ? this.assignedPageNumber - 1 : this.assignedPageNumber + 1;
                this.dispatchEvent(new CustomEvent('pagenavigate', {
                    detail: {
                        category: 'assigned',
                        pageNumber: this.assignedPageNumber
                    }
                }));
            }
        } else {
            if(category === 'partial') {
                this.assignedPageNumber = method === 'previousPage' ? this.assignedPageNumber - 1 : this.assignedPageNumber + 1;
                this.dispatchEvent(new CustomEvent('pagenavigate', {
                    detail: {
                        category: 'assigned',
                        pageNumber: this.assignedPageNumber
                    }
                }));
            } else if(category === 'full') {
                this.claimedPageNumber = method === 'previousPage' ? this.claimedPageNumber - 1 : this.claimedPageNumber + 1;
                this.dispatchEvent(new CustomEvent('pagenavigate', {
                    detail: {
                        category: 'claimed',
                        pageNumber: this.claimedPageNumber
                    }
                }));
            }
        }
    }
}