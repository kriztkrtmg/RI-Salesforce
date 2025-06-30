/**
 * @description       : Landing page for partner bank
 * @author            : Sushant Babu Luitel
 * @group             : Partner Bank
 * @last modified on  : 01-07-2025
 * @last modified by  : Sushant Babu Luitel
 */
import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getPartnerBank from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBank';
import getPartnerBankCount from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBankCount';
import USER_ID from '@salesforce/user/Id';
import getPartnerClaimableLimit from '@salesforce/apex/RI_UserAccountQuery.getPartnerClaimableLimit';
import getClaimedPartnersCount from '@salesforce/apex/RI_PartnerBankQueryService.getClaimedPartnersCount';
import claimPartners from '@salesforce/apex/RI_PartnerBankQueryService.claimPartners';

export default class Ri_PartnerBankLandingPage extends LightningElement {
    @track heading = 'Partner Bank';
    @track partners = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    isAppending = false;
    isLoadMoreDisabled = false;
    totalCount = 0;
    @track filters = {
        limitSize: null,
        offsetSize: null,
        searchTerm: '',
        partnerTypeFilter: [],
        leadPotentialFilter: [],
        stateFilter: '',
        cityFilter: '',
        zipCodeFilter: ''
    };
    @track modals = {
        filter: false,
        addNew: false,
        claimConfirmation: false,
    };
    @track activeFilterSections = [];
    @track selectedRows = [];
    @track partnerClaimableLimit = 10;
    @track partnerClaimed = 0;

    get totalPartners() {
        return this.partners.length;
    }

    get selectedRowsCount() {
        return this.selectedRows.length;
    }

    get remainingClaimableLimit() {
        return this.partnerClaimableLimit - this.partnerClaimed;
    }

    get canClaimSelected() {
        return this.selectedRows.length <= this.remainingClaimableLimit;
    }

    get claimConfirmationMessage() {
        if (this.selectedRows.length === 1) {
            return `You are about to claim 1 partner.`;
        }
        return `You are about to claim ${this.selectedRows.length} partners.`;
    }

    get selectedPartnerNames() {
        return this.selectedRows.map(row => 
            row.Name || row.name || row.Partner_Name__c || 'Unknown Partner'
        ).slice(0, 5); // Show only first 5 names
    }

    get hasMoreSelectedPartners() {
        return this.selectedRows.length > 5;
    }

    get additionalPartnersCount() {
        return this.selectedRows.length - 5;
    }
    get loadMoreLabel() {
        return this.isAppending ? 'Loading...' : 'Load More';
    }
    get isLoadMoreDisabled() {
        return this.totalPartners >= this.totalCount || this.isAppending;
    }
    connectedCallback() {
        this.init();
    }

    /**
     * @description Initialize the component
     */
    async init() {
        this.loading = true;
        this.error = null;
        try {
            await Promise.all([this.loadData(), this.getClaimedPartnersCount(), this.calculatePartnerClaimableLimit()]);
        
        } catch (err) {
            this.error = err;
            this.partners = [];
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Load data
     */
    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const params = {
                limitSize: this.pageSize,
                offsetSize: offset,
                searchTerm: this.filters.searchTerm,
                partnerTypeFilter: this.filters.partnerTypeFilter,
                leadPotentialFilter: this.filters.leadPotentialFilter,
                stateFilter: this.filters.stateFilter,
                cityFilter: this.filters.cityFilter,
                zipCodeFilter: this.filters.zipCodeFilter,
            };
            const data = await getPartnerBank({ params: params });
            
            // Format addresses for each partner
            if (this.pageNumber === 1) {
                this.partners = data.map(partner => ({
                    ...partner,
                    formattedAddress: this._formatAddress(partner)
                }));
            } else {
                this.partners = [...this.partners, ...data.map(partner => ({
                    ...partner, 
                    formattedAddress: this._formatAddress(partner)
                }))];
            }
            console.log('the data fetched is', this.partners);
        } catch (error) {
            console.error('Error loading data:', error);
            throw error;
        }
    }

    async fetchTotalCount() {
        try {
            const countParams = {
                searchTerm: this.filters.searchTerm,
                partnerTypeFilter: this.filters.partnerTypeFilter,
                leadPotentialFilter: this.filters.leadPotentialFilter,
                stateFilter: this.filters.stateFilter,
                cityFilter: this.filters.cityFilter,
                zipCodeFilter: this.filters.zipCodeFilter,
            };
            const count = await getPartnerBankCount({ params: countParams });
            this.totalCount = count;
        } catch (error) {
            console.error('Error fetching total count:', error);
            throw error;
        }

    }

    async getClaimedPartnersCount() {
        try {
            const data = await getClaimedPartnersCount({ userId: USER_ID });
            this.partnerClaimed = data;
            console.log('the claimed partners count is', this.partnerClaimed);
        } catch (error) {
            console.error('Error loading data:', error);
            throw error;
        }
    }

    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;
        this.pageNumber = 1;
        await this.init();
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
    }

    async handleLoadMore() {
        if (!this.isLoadMoreDisabled && !this.isAppending) {
            this.isAppending = true;
            this.error = null;
            try {
                this.pageNumber++;
                await this.loadData();
            } catch (err) {
                this.error = err;
            } finally {
                this.isAppending = false;
            }
        }
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;
        Object.keys(filterChanges).forEach((key) => {
            this.filters[key] = filterChanges[key];
        });
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: this.pageSize,
            offsetSize: 1,
            searchTerm: '',
            partnerTypeFilter: [],
            leadPotentialFilter: [],
            stateFilter: '',
            cityFilter: '',
            zipCodeFilter: ''
        };
        this.pageNumber = 1;
        await this.init();
    }

    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    /**
     * @description Handle row selection from the table
     */
    handleRowSelection(event) {
        this.selectedRows = event.detail.dispatchedRows || [];
    }

    /**
     * @description Handle Add New button click
     */
    handleAddNew() {
        this.modals.addNew = true;
    }

    /**
     * @description Handle close Add New modal
     */
    handleCloseAddNewModal() {
        this.modals.addNew = false;
    }

    /**
     * @description Handle successful partner creation
     */
    async handlePartnerCreated(event) {
        const partnerId = event.detail.partnerId;
        console.log('New partner created with ID:', partnerId);
        
        // Close the modal
        this.modals.addNew = false;
        
        // Refresh the partner list to include the new partner
        this.pageNumber = 1;
        await this.init();
    }

    /**
     * @description Handle Import button click
     */
    handleImport() {
        // TODO: Implement import functionality
        console.log('Import button clicked');
        // You can add file upload or import modal functionality here
    }

    /**
     * @description Handle Claim button click
     */
    handleClaim() {
        if (this.selectedRows.length === 0) {
            this.showToast('No Selection', 'Please select partners to claim', 'warning');
            return;
        }
        
        // Check if selection exceeds claimable limit
        if (this.selectedRows.length > this.partnerClaimableLimit) {
            this.showToast('Limit Exceeded', 
                `You can only claim up to ${this.partnerClaimableLimit} partners. You have selected ${this.selectedRows.length} partners.`, 
                'error');
            return;
        }
        
        // Open claim confirmation modal
        this.modals.claimConfirmation = true;
    }

    /**
     * @description Handle claim confirmation
     */
    async handleConfirmClaim() {
        try {
            this.loading = true;
            
            await claimPartners({ partnerIds: this.selectedRows.map(row => row.Id || row.id) , userId: USER_ID });

            // Simulate claim process
            await this.delay(2000);
            
            console.log('Claiming partners:', {
                selectedCount: this.selectedRows.length,
                partnerIds: this.selectedRows.map(row => row.Id || row.id),
                partnerNames: this.selectedRows.map(row => row.Name || row.name)
            });
            
            // Store count before clearing selections
            const claimedCount = this.selectedRows.length;
            
            // Update partner claimed count
            this.partnerClaimed += claimedCount;
            
            // Clear selections
            this.selectedRows = [];
            
            // Close modal
            this.modals.claimConfirmation = false;
            
            // Show success message
            this.showToast('Success', 
                `Successfully claimed ${claimedCount} partners!`, 
                'success');
            
            // Refresh the partner list
            await this.init();
            
        } catch (error) {
            console.error('Error claiming partners:', error);
            this.showToast('Error', 'Failed to claim partners. Please try again.', 'error');
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Handle claim cancellation
     */
    handleCancelClaim() {
        this.modals.claimConfirmation = false;
    }

    /**
     * @description Format partner address, handling empty values and commas
     * @param {Object} partner - Partner object containing address fields
     * @returns {String} Formatted address string
     */
    _formatAddress(partner) {
        if (!partner) {
            return '';
        }

        const addressParts = [
            partner.Partner_Full_Address__City__s,
            partner.Partner_Full_Address__StateCode__s,
            partner.Partner_Full_Address__CountryCode__s
        ];

        // Filter out empty, null, undefined values and trim whitespace
        const validParts = addressParts
            .filter(part => part && typeof part === 'string' && part.trim() !== '')
            .map(part => part.trim());

        // Join with commas and space
        return validParts.join(', ');
    }



    // trial for the file import utils
    @track uploadResults = [];

    get hasResults() {
        return this.uploadResults.length > 0;
    }

    handleCsvSelected(event) {
        const { newFiles, allFiles, metadata, csvPreviewData } = event.detail;
        console.log('PartnerBankLandingPage - CSV Selected:', { 
            newFiles, 
            allFiles, 
            metadata,
            csvPreviewData 
        });
        
        if (csvPreviewData) {
            console.log('PartnerBankLandingPage - CSV Preview Data:', {
                headers: csvPreviewData.headers,
                rowCount: csvPreviewData.rowCount,
                columnCount: csvPreviewData.columnCount,
                sampleData: csvPreviewData.data.slice(0, 3) // Log first 3 rows
            });
            
            // Store CSV preview data for processing
            this.csvPreviewData = csvPreviewData;
        }
        
        this.showToast('CSV File Selected', 
            `Selected: ${newFiles[0].name} for data import${csvPreviewData ? ` (${csvPreviewData.rowCount} rows, ${csvPreviewData.columnCount} columns)` : ''}`, 
            'info');
    }

    handleCsvUpload(event) {
        const { files, metadata, csvPreviewData } = event.detail;
        console.log('PartnerBankLandingPage - CSV Upload Requested:', { 
            files, 
            metadata,
            csvPreviewData 
        });
        
        if (csvPreviewData) {
            console.log('PartnerBankLandingPage - Uploading CSV with preview data:', {
                fileName: files[0].name,
                previewHeaders: csvPreviewData.headers,
                previewRowCount: csvPreviewData.rowCount,
                previewColumnCount: csvPreviewData.columnCount
            });
            
            // Process the actual CSV data
            this.importCsvData(files[0], csvPreviewData);
        }
    }

    async importCsvData(file, csvPreviewData) {
        try {
            console.log('PartnerBankLandingPage - Starting CSV import process:', {
                fileName: file.name,
                fileSize: file.sizeFormatted,
                hasPreviewData: !!csvPreviewData
            });

            if (csvPreviewData) {
                // Extract and process the actual CSV data
                const processedData = this.processCsvDataForPartnerBank(csvPreviewData);
                
                console.log('PartnerBankLandingPage - Processed CSV data:', {
                    totalRecords: processedData.length,
                    sampleRecord: processedData[0],
                    validRecords: processedData.filter(record => record.isValid).length,
                    invalidRecords: processedData.filter(record => !record.isValid).length
                });
                
                // Here you would typically send the data to Apex for database insertion
                // const result = await this.insertPartnerBankRecords({ records: processedData });
                
                // For now, simulate the import
                await this.simulatePartnerBankImport(processedData);
            }
            
        } catch (error) {
            console.error('PartnerBankLandingPage - CSV import failed:', error);
            this.showToast('Import Failed', error.message, 'error');
        }
    }

    /**
     * @description Process CSV data into Partner Bank record format
     * @param {Object} csvPreviewData - The CSV data from fileImportUtils
     * @returns {Array} Array of processed partner bank records
     */
    processCsvDataForPartnerBank(csvPreviewData) {
        const processedRecords = [];
        
        // Create header mapping for easier data extraction
        const headerMap = {};
        csvPreviewData.headers.forEach((header, index) => {
            const cleanHeader = header.label.toLowerCase().trim();
            headerMap[cleanHeader] = header.key;
        });
        
        console.log('Header mapping:', headerMap);
        
        // Process each data row
        csvPreviewData.data.forEach((row, index) => {
            try {
                // Create a record object from the row data
                const record = this.extractPartnerBankFields(row, headerMap, csvPreviewData.headers);
                
                // Validate the record
                const validation = this.validatePartnerBankRecord(record);
                
                processedRecords.push({
                    ...record,
                    rowIndex: row.rowIndex,
                    isValid: validation.isValid,
                    errors: validation.errors,
                    originalRow: row
                });
                
            } catch (error) {
                console.error(`Error processing row ${index}:`, error);
                processedRecords.push({
                    rowIndex: row.rowIndex,
                    isValid: false,
                    errors: [error.message],
                    originalRow: row
                });
            }
        });
        
        return processedRecords;
    }

    /**
     * @description Extract partner bank fields from CSV row
     * @param {Object} row - CSV row object
     * @param {Object} headerMap - Mapping of header names to keys
     * @param {Array} headers - Array of header objects
     * @returns {Object} Partner bank record object
     */
    extractPartnerBankFields(row, headerMap, headers) {
        // Helper function to get cell value by header name
        const getCellValue = (headerName) => {
            const headerKey = headerMap[headerName.toLowerCase()];
            if (!headerKey) return '';
            const cell = row.cells.find(cell => cell.headerKey === headerKey);
            return cell ? cell.value.trim() : '';
        };
        
        // Map CSV columns to Partner Bank fields
        // Adjust these field mappings based on your CSV structure
        const record = {
            // Basic Information
            name: getCellValue('name') || getCellValue('partner name') || getCellValue('company name'),
            partnerType: getCellValue('partner type') || getCellValue('type'),
            leadPotential: getCellValue('lead potential') || getCellValue('potential'),
            
            // Address Information
            street: getCellValue('street') || getCellValue('address'),
            city: getCellValue('city'),
            state: getCellValue('state') || getCellValue('state code'),
            zipCode: getCellValue('zip') || getCellValue('zip code') || getCellValue('postal code'),
            country: getCellValue('country') || getCellValue('country code'),
            
            // Contact Information
            phone: getCellValue('phone') || getCellValue('phone number'),
            email: getCellValue('email') || getCellValue('email address'),
            website: getCellValue('website') || getCellValue('url'),
            
            // Additional Fields
            description: getCellValue('description') || getCellValue('notes'),
            status: getCellValue('status') || 'Active'
        };
        
        return record;
    }

    /**
     * @description Validate partner bank record
     * @param {Object} record - Partner bank record to validate
     * @returns {Object} Validation result with isValid flag and errors array
     */
    validatePartnerBankRecord(record) {
        const errors = [];
        
        // Required field validations
        if (!record.name) {
            errors.push('Partner name is required');
        }
        
        if (!record.city) {
            errors.push('City is required');
        }
        
        if (!record.state) {
            errors.push('State is required');
        }
        
        // Email validation
        if (record.email && !this.isValidEmail(record.email)) {
            errors.push('Invalid email format');
        }
        
        // Phone validation (basic)
        if (record.phone && record.phone.length < 10) {
            errors.push('Phone number must be at least 10 digits');
        }
        
        return {
            isValid: errors.length === 0,
            errors: errors
        };
    }

    /**
     * @description Validate email format
     * @param {String} email - Email to validate
     * @returns {Boolean} True if valid email format
     */
    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    /**
     * @description Simulate partner bank import (replace with actual Apex call)
     * @param {Array} processedData - Array of processed partner bank records
     */
    async simulatePartnerBankImport(processedData) {
        // Simulate processing time
        await this.delay(3000);
        
        const validRecords = processedData.filter(record => record.isValid);
        const invalidRecords = processedData.filter(record => !record.isValid);
        
        // Log import summary
        console.log('Import Summary:', {
            totalRecords: processedData.length,
            validRecords: validRecords.length,
            invalidRecords: invalidRecords.length,
            errorDetails: invalidRecords.map(record => ({
                row: record.rowIndex,
                errors: record.errors
            }))
        });

        // Console log the uploaded data in JSON format
        console.log('=== UPLOADED DATA (JSON) ===');
        console.log('Valid Records (Successfully Imported):');
        console.log(JSON.stringify(validRecords, null, 2));
        
        if (invalidRecords.length > 0) {
            console.log('Invalid Records (Failed Import):');
            console.log(JSON.stringify(invalidRecords, null, 2));
        }
        
        console.log('=== COMPLETE IMPORT DATA ===');
        console.log(JSON.stringify({
            importSummary: {
                totalRecords: processedData.length,
                successfulImports: validRecords.length,
                failedImports: invalidRecords.length,
                successRate: `${Math.round((validRecords.length / processedData.length) * 100)}%`
            },
            successfulData: validRecords,
            failedData: invalidRecords
        }, null, 2));
        
        // Create import result
        const result = {
            id: 'csv_' + Date.now(),
            example: 'Partner Bank CSV Import',
            fileCount: 1,
            totalSize: '2.5 MB',
            status: `Imported ${validRecords.length} records${invalidRecords.length > 0 ? `, ${invalidRecords.length} failed` : ''}`,
            statusClass: invalidRecords.length === 0 ? 'slds-text-color_success' : 'slds-text-color_error',
            csvSummary: {
                recordsProcessed: processedData.length,
                recordsImported: validRecords.length,
                recordsFailed: invalidRecords.length,
                importedData: validRecords, // Store the actual imported data
                failedData: invalidRecords  // Store failed records with errors
            }
        };

        this.uploadResults = [result, ...this.uploadResults];
        
        this.showToast('Import Complete', 
            `CSV import completed! ${validRecords.length} records imported successfully${invalidRecords.length > 0 ? `, ${invalidRecords.length} records failed` : ''}.`, 
            invalidRecords.length === 0 ? 'success' : 'warning');
        
        // Refresh the partner list to show imported data
        if (validRecords.length > 0) {
            await this.init();
        }
    }

    handleFileEventError(event) {
        const { originalEventName, errorMessage, timestamp } = event.detail;
        console.error('FileImportUtils Event Error:', { originalEventName, errorMessage, timestamp });
        
        this.showToast('File Event Error', 
            `Error in ${originalEventName}: ${errorMessage}`, 
            'error');
    }

    /**
     * @description Helper method to show toast messages
     */
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    /**
     * @description Helper method to create a delay
     */
    delay(ms) {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    async calculatePartnerClaimableLimit() {
        const claimLimitInAccount = await getPartnerClaimableLimit({ userId: USER_ID });
        if (claimLimitInAccount !== null) {
            this.partnerClaimableLimit = claimLimitInAccount - this.partnerClaimed;
            console.log('the partner claimable limit is', this.partnerClaimed);
        }
    }
}