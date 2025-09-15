/**
 * @description       : LWC for UW Owner field
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 09-15-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import hasUWAdminAccess from '@salesforce/apex/RI_UWOwnerController.hasUWAdminAccess';
import getUWOwner from '@salesforce/apex/RI_UWOwnerController.getUWOwner';
import searchUnderwriters from '@salesforce/apex/RI_UWOwnerController.searchUnderwriters';
import updateUWOwner from '@salesforce/apex/RI_UWOwnerController.updateUWOwner';
import syncCurrentOwner from '@salesforce/apex/RI_UWOwnerController.syncCurrentOwner';

// Import the OwnerId field to sync with
import OWNER_ID_FIELD from '@salesforce/schema/Underwriting_Submission__c.OwnerId';

export default class RiUwOwnerField extends LightningElement {
    @api recordId;
    @api label = 'UW Owner';
    @api required = false;
    
    @track searchTerm = '';
    @track searchResults = [];
    @track selectedUser = null;
    @track showDropdown = false;
    @track isLoading = false;
    @track hasPermission = false;
    @track isEditing = false;
    @track isUpdating = false;
    
    // Wire the record to get current OwnerId and sync
    @wire(getRecord, { recordId: '$recordId', fields: [OWNER_ID_FIELD] })
    wiredRecord(result) {
        if (result.data) {
            const ownerId = getFieldValue(result.data, OWNER_ID_FIELD);
            if (ownerId) {
                this.loadUWOwner();
            }
        }
    }
    
    // Wire to check permissions
    @wire(hasUWAdminAccess)
    wiredPermission(result) {
        if (result.data) {
            this.hasPermission = result.data;
        } else if (result.error) {
            console.error('Error checking UW Admin Access:', result.error);
            this.hasPermission = false;
        }
    }
    
    // Wire to get current UW Owner
    @wire(getUWOwner, { recordId: '$recordId' })
    wiredUWOwner(result) {
        if (result.data) {
            this.selectedUser = result.data;
            this.searchTerm = result.data ? result.data.Name : '';
        } else if (result.error) {
            console.error('Error in wiredUWOwner:', result.error);
        }
    }
    
    connectedCallback() {
        this.loadUWOwner();
        this.autoSyncOwner();
    }
    
    loadUWOwner() {
        // This will be handled by the wire method
    }
    
    async autoSyncOwner() {
        if (!this.recordId) return;
        
        try {
            // Try to sync the current owner with UW_Owner__c
            const synced = await syncCurrentOwner({ recordId: this.recordId });
            
            // Always refresh the UW Owner data after sync attempt
            await refreshApex(this.wiredUWOwner);
            
            // Also explicitly call getUWOwner to get fresh data
            const uwOwnerData = await getUWOwner({ recordId: this.recordId });
            
            if (uwOwnerData) {
                this.selectedUser = uwOwnerData;
                this.searchTerm = uwOwnerData.Name || '';
            }
        } catch (error) {
            // Still try to refresh the data even if sync failed
            try {
                await refreshApex(this.wiredUWOwner);
            } catch (refreshError) {
                // Silent error handling
            }
        }
    }
    
    handleSearchChange(event) {
        this.searchTerm = event.target.value;
        
        if (this.searchTerm.length >= 2) {
            this.showDropdown = true;
            this.performSearch();
        } else {
            this.searchResults = [];
            this.showDropdown = false;
        }
    }
    
    async performSearch() {
        if (this.searchTerm.length < 2) return;
        
        this.isLoading = true;
        try {
            const results = await searchUnderwriters({
                searchTerm: this.searchTerm
            });
            this.searchResults = results;
            
            // Always show dropdown when we have results
            this.showDropdown = this.searchResults.length > 0;
        } catch (error) {
            console.error('Search error:', error);
            this.showToast('Error', 'Failed to search underwriters: ' + error.body.message, 'error');
            this.searchResults = [];
        } finally {
            this.isLoading = false;
        }
    }
    
    handleUserSelect(event) {
        const userId = event.currentTarget.dataset.userId;
        const user = this.searchResults.find(u => u.Id === userId);
        
        if (user) {
            this.selectedUser = user;
            this.searchTerm = user.Name;
            this.showDropdown = false;
            this.searchResults = []; // Clear search results
            // Don't exit edit mode or auto-assign - wait for Reassign button
        }
    }
    
    async handleReassign() {
        if (!this.recordId || !this.selectedUser) return;
        
        this.isUpdating = true;
        
        try {
            await this.updateUWOwner(this.selectedUser.Id);
            
            // Force reload the page to show updated data immediately
            window.location.reload();
            
        } catch (error) {
            console.error('Error in handleReassign:', error);
            // Error handling is done in updateUWOwner
        } finally {
            this.isUpdating = false;
        }
    }
    
    async updateUWOwner(userId) {
        if (!this.recordId) return;
        
        try {
            await updateUWOwner({
                recordId: this.recordId,
                userId: userId
            });
            
            this.showToast('Success', 'UW Owner updated successfully', 'success');
            
            // Refresh the record
            await refreshApex(this.wiredUWOwner);
            
        } catch (error) {
            this.showToast('Error', 'Failed to update UW Owner: ' + error.body.message, 'error');
        }
    }
    
    handleClear() {
        this.selectedUser = null;
        this.searchTerm = '';
        this.searchResults = [];
        this.showDropdown = false;
        this.updateUWOwner(null);
    }
    
    handleEdit() {
        if (this.hasPermission) {
            this.isEditing = true;
            this.searchTerm = this.selectedUser ? this.selectedUser.Name : '';
            this.showDropdown = false;
        }
    }
    
    handleCancel() {
        this.isEditing = false;
        this.showDropdown = false;
        this.searchResults = [];
        // Reset search term to current user
        this.searchTerm = this.selectedUser ? this.selectedUser.Name : '';
    }
    
    handleFocus() {
        if (this.hasPermission && this.searchResults.length > 0) {
            this.showDropdown = true;
        }
    }
    
    handleBlur() {
        // Delay hiding dropdown to allow for click events
        setTimeout(() => {
            this.showDropdown = false;
            // Don't exit edit mode on blur - let user click cancel or select
        }, 200);
    }
    
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
    
    get hasSearchResults() {
        return this.searchResults.length > 0;
    }
    
    get hasSelectedUser() {
        return this.selectedUser !== null;
    }
    
    get canEdit() {
        return this.hasPermission && this.isEditing;
    }
    
    get displayValue() {
        if (this.selectedUser) {
            return this.selectedUser.Name;
        }
        return 'No UW Owner assigned';
    }
    
    
    get inputClass() {
        let classes = 'slds-input';
        if (this.required && !this.hasSelectedUser) {
            classes += ' slds-has-error';
        }
        return classes;
    }
}
