/**
 * @description       : LWC for UW Owner field
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 09-15-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import hasUWAdminAccess from '@salesforce/apex/RI_UWOwnerController.hasUWAdminAccess';
import getUWOwner from '@salesforce/apex/RI_UWOwnerController.getUWOwner';
import searchUnderwriters from '@salesforce/apex/RI_UWOwnerController.searchUnderwriters';
import updateUWOwner from '@salesforce/apex/RI_UWOwnerController.updateUWOwner';
import syncCurrentOwner from '@salesforce/apex/RI_UWOwnerController.syncCurrentOwner';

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
    
    // Store the wired result for refreshApex
    wiredUWOwner;
    
    connectedCallback() {
        this.initializeComponent();
    }
    
    async initializeComponent() {
        try {
            // Check permissions first
            const hasAccess = await hasUWAdminAccess();
            this.hasPermission = hasAccess;
            
            // Load UW Owner data directly (instead of relying on wire)
            await this.loadUWOwner();
            
            // Then sync owner if needed
            await this.autoSyncOwner();
        } catch (error) {
            console.error('Error initializing component:', error);
            this.hasPermission = false;
        }
    }
    
    async loadUWOwner() {
        if (!this.recordId) return;
        
        try {
            const uwOwnerData = await getUWOwner({ recordId: this.recordId });
            if (uwOwnerData) {
                this.selectedUser = uwOwnerData;
                this.searchTerm = uwOwnerData.Name || '';
            }
        } catch (error) {
            console.error('Error loading UW Owner:', error);
        }
    }
    
    
    async autoSyncOwner() {
        if (!this.recordId) return;
        
        try {
            // Try to sync the current owner with UW_Owner__c
            await syncCurrentOwner({ recordId: this.recordId });
        } catch (error) {
            console.error('Error syncing owner:', error);
        } finally {
            // Always refresh the UW Owner data after sync attempt
            try {
                await this.loadUWOwner();
            } catch (refreshError) {
                console.error('Error refreshing UW Owner data:', refreshError);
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
            
        } catch (error) {
            this.showToast('Error', 'Failed to update UW Owner: ' + error.body.message, 'error');
            throw error; // Re-throw to be handled by caller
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
