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
                    password: credential.password ? 'xxxxxxxxxx' : '', // Mask password for display
                    originalPassword: credential.password || '', // Store original password for editing
                    state: credential.states ? credential.states.join(', ') : '',
                    lobs: credential.policyTypes ? credential.policyTypes.join(', ') : '',
                    // Store additional fields for edit/delete operations
                    recordIds: credential.recordIds || [],
                    agentId: credential.agentId || '',
                    carrierCode: credential.carrierCode || '',
                    carrierName: credential.carrierName || '',
                    subcode: credential.subcode || '',
                    isDefault: credential.isDefault || false
                }));
                console.log('logins refreshed:', JSON.stringify(this.logins));
            })
            .catch(error => {
                console.error('Error fetching credentials:', error);
            });
    }

    connectedCallback() {
        this.loadLogins();
    }

    handleEdit(event) {
        console.log('handleEdit called', event);
        console.log('Current logins array:', this.logins);
        console.log('Event target:', event.target);
        console.log('Event target dataset:', event.target.dataset);
        
        // Get the data-id from the clicked element or its closest parent
        let rowId = event.target.dataset.id;
        
        // If not found on the target, look for it on the closest parent with data-id
        if (!rowId) {
            const parentWithId = event.target.closest('[data-id]');
            rowId = parentWithId ? parentWithId.dataset.id : null;
            console.log('Found rowId from parent:', rowId);
        }
        
        console.log('rowId found:', rowId);
        console.log('rowId type:', typeof rowId);
        console.log('rowId length:', rowId ? rowId.length : 'N/A');
        
        if (!rowId) {
            console.error('No rowId found in event');
            console.log('Event target element:', event.target);
            console.log('Event target outerHTML:', event.target.outerHTML);
            return;
        }
        
        // Find the row by matching the id field
        const row = this.logins.find(login => {
            console.log('Comparing login.id:', login.id, 'with rowId:', rowId);
            console.log('login.id type:', typeof login.id, 'length:', login.id ? login.id.length : 'N/A');
            return login.id === rowId;
        });
        
        console.log('Found row:', row);
        
        if (row) {
            // Dispatch the edit event with the row data
            this.dispatchEvent(new CustomEvent('editlogin', { detail: row }));
            console.log('Edit event dispatched successfully');
        } else {
            console.error('Row not found for id:', rowId);
            console.log('Available logins:', this.logins.map(l => ({ id: l.id, username: l.username })));
            console.log('All login IDs:', this.logins.map(l => l.id));
        }
    }

    handleDelete(event) {
        const rowId = event.target.dataset.id;
        const row = this.logins.find(login => login.id === rowId);
        this.logins = this.logins.filter(login => login.id !== rowId);
        this.dispatchEvent(new CustomEvent('deletelogin', { detail: row }));
    }
}