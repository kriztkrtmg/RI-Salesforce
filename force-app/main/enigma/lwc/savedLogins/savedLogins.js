import { LightningElement, track, api } from 'lwc';
import getCredentials from '@salesforce/apex/RI_EnigmaController.getCredentials';

export default class SavedLogins extends LightningElement {
    @api agentId;
    @api carrierCode;
    @track logins = [];
    
    // Method to refresh the logins data
    @api
    refreshLogins() {
        console.log('Refreshing logins data...');
        this.loadLogins();
    }
    /**
     * Loads saved login credentials for the current agent and carrier.
     * Makes an API call to fetch credentials and transforms the response into a display-friendly format.
     * Falls back to static sample data if the API call fails.
     * 
     * Sample transformed credential object:
     * {
     *   id: '1',                                      // Concatenated record IDs
     *   username: 'producer@renegadeinsurance.com',   // Login username
     *   password: 'xxxx',                            // Masked password for display
     *   originalPassword: 'testpass1',               // Unmasked password for editing
     *   state: 'AL',                                // Comma-separated states
     *   lobs: 'Auto',                               // Comma-separated lines of business
     *   subcode: 'SUB001',                          // Carrier subcode
     *   recordIds: ['1'],                           // Array of record IDs
     *   agentId: 'agentId',                         // Current agent ID
     *   carrierCode: 'carrierCode',                 // Current carrier code
     *   carrierName: 'Test Carrier'                 // Carrier name
     * }
     */
    // Extract the loading logic into a separate method
    loadLogins() {
        getCredentials({ agentId: this.agentId, carrierCode: this.carrierCode })
            .then(result => {
                this.logins = result.map(credential => ({
                    id: credential.recordIds ? credential.recordIds.join(', ') : '',
                    username: credential.username || '',
                    password: credential.password ? 'xxxxxxxxxx' : '',
                    originalPassword: credential.password || '', // Store original password for editing
                    state: credential.states ? credential.states.join(', ') : '',
                    lobs: credential.policyTypes ? credential.policyTypes.join(', ') : '',
                    // Store additional fields for edit/delete operations
                    recordIds: credential.recordIds || [],
                    agentId: credential.agentId || '',
                    carrierCode: credential.carrierCode || '',
                    carrierName: credential.carrierName || '',
                    subcode: credential.subcode || 'N/A',
                    isDefault: credential.isDefault || false
                }));
                console.log('logins refreshed:');
            })
            .catch(error => {
                console.error('Error fetching credentials:', error);
            });
    }

    connectedCallback() {
        this.loadLogins();
    }

    handleEdit(event) {
        // Get the data-id from the clicked element or its closest parent
        let rowId = event.target.dataset.id;
        
        // If not found on the target, look for it on the closest parent with data-id
        if (!rowId) {
            const parentWithId = event.target.closest('[data-id]');
            rowId = parentWithId ? parentWithId.dataset.id : null;
        }
        
        if (!rowId) {
            console.error('No rowId found in event');
            return;
        }
        
        // Find the row by matching the id field
        const row = this.logins.find(login => {
            return login.id === rowId;
        });
        
        if (row) {
            // Dispatch the edit event with the row data
            this.dispatchEvent(new CustomEvent('editlogin', { detail: row }));
            console.log('Edit event dispatched successfully');
        }
    }

    handleDelete(event) {
        const rowId = event.target.dataset.id;
        const row = this.logins.find(login => login.id === rowId);
        this.dispatchEvent(new CustomEvent('deletelogin', { detail: row }));
    }
}