import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCreatableObjects from '@salesforce/apex/DataImportController.getCreatableObjects';
import getFieldsForObject from '@salesforce/apex/DataImportController.getFieldsForObject';
import insertRecords from '@salesforce/apex/DataImportController.insertRecords';
import loadCSVData from '@salesforce/apex/DataImportController.loadCSVData';

export default class DataImportUpload extends LightningElement {
    @api recordId;
    @track selectedObject = '';
    @track availableObjects = [];
    @track availableFields = [];
    @track csvData = [];
    @track fieldMappings = [];
    @track isLoading = false;
    @track currentStep = 1;
    @track uploadedFileId = '';
    @track showFieldMapping = false;
    @track showPreview = false;
    @track previewData = [];
    @track mappedRecords = [];
    @track importResult = null;
    @track showImportResults = false;

    // Step titles
    get stepTitles() {
        return [
            'Select Object',
            'Upload CSV File',
            'Map Fields',
            'Preview & Import'
        ];
    }

    // Step visibility
    get isStep1() { return this.currentStep === 1; }
    get isStep2() { return this.currentStep === 2; }
    get isStep3() { return this.currentStep === 3; }
    get isStep4() { return this.currentStep === 4; }

    // Get current step title
    get currentStepTitle() {
        return this.stepTitles[this.currentStep - 1];
    }

    // Object options for combobox
    get objectOptions() {
        console.log('Object options:', this.availableObjects);
        return this.availableObjects.map(obj => ({
            label: obj.label,
            value: obj.apiName
        }));
    }

    // Field options for combobox
    get fieldOptions() {
        console.log('Field options:', this.availableFields);
        return this.availableFields.map(field => ({
            label: field.label,
            value: field.apiName
        }));
    }

    // CSV headers
    get csvHeaders() {
        if (this.csvData.length === 0) return [];
        return Object.keys(this.csvData[0]);
    }

    // Preview columns for datatable
    get previewColumns() {
        if (this.previewData.length === 0) return [];
        
        return Object.keys(this.previewData[0]).map(key => ({
            label: key,
            fieldName: key,
            type: 'text'
        }));
    }

    // Import result columns for datatable
    get importResultColumns() {
        const columns = [
            { label: 'Status', fieldName: 'status', type: 'text' },
            { label: 'Message', fieldName: 'message', type: 'text' }
        ];
        
        // Add all CSV headers as columns
        this.csvHeaders.forEach(header => {
            columns.push({
                label: header,
                fieldName: header,
                type: 'text'
            });
        });
        
        return columns;
    }

    // Import result data for datatable
    get importResultData() {
        if (!this.importResult) return [];
        
        const resultData = [];
        
        // Add successful records
        this.importResult.successfulRecords.forEach(record => {
            const originalRow = this.csvData[record.rowNumber - 1]; // rowNumber is 1-based
            const resultRecord = {
                rowNumber: record.rowNumber, // Keep for internal use
                status: 'Success',
                message: record.message
            };
            
            // Add all CSV field values
            if (originalRow) {
                Object.keys(originalRow).forEach(fieldName => {
                    resultRecord[fieldName] = originalRow[fieldName] || '';
                });
            }
            
            resultData.push(resultRecord);
        });
        
        // Add failed records
        this.importResult.failedRecords.forEach(record => {
            const originalRow = this.csvData[record.rowNumber - 1]; // rowNumber is 1-based
            const resultRecord = {
                rowNumber: record.rowNumber, // Keep for internal use
                status: 'Failed',
                message: record.message
            };
            
            // Add all CSV field values
            if (originalRow) {
                Object.keys(originalRow).forEach(fieldName => {
                    resultRecord[fieldName] = originalRow[fieldName] || '';
                });
            }
            
            resultData.push(resultRecord);
        });
        
        return resultData;
    }

    // Accepted file formats
    get acceptedFormats() {
        return ['.csv'];
    }

    // Check if we can proceed to next step
    get canProceedToNext() {
        switch(this.currentStep) {
            case 1:
                return this.selectedObject !== '';
            case 2:
                return this.uploadedFileId !== '';
            case 3:
                return this.fieldMappings.length > 0;
            default:
                return true;
        }
    }

    // Check if we can go back
    get canGoBack() {
        return this.currentStep > 1;
    }

    // Check if we can import
    get canImport() {
        return this.currentStep === 4 && this.mappedRecords.length > 0;
    }

    connectedCallback() {
        this.loadAvailableObjects();
    }

    // Load available objects
    async loadAvailableObjects() {
        try {
            this.isLoading = true;
            console.log('Loading available objects...');
            this.availableObjects = await getCreatableObjects();
            console.log('Available objects loaded:', this.availableObjects);
        } catch (error) {
            console.error('Error loading objects:', error);
            this.showToast('Error', 'Failed to load available objects: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Handle object selection
    handleObjectSelection(event) {
        this.selectedObject = event.detail.value;
        console.log('Selected object:', this.selectedObject);
        this.loadFieldsForObject();
    }

    // Load fields for selected object
    async loadFieldsForObject() {
        if (!this.selectedObject) return;

        try {
            this.isLoading = true;
            console.log('Loading fields for object:', this.selectedObject);
            this.availableFields = await getFieldsForObject({ objectName: this.selectedObject });
            console.log('Fields loaded:', this.availableFields);
        } catch (error) {
            console.error('Error loading fields:', error);
            this.showToast('Error', 'Failed to load fields: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Handle file upload finished
    handleUploadFinished(event) {
        const uploadedFiles = event.detail.files;
        if (uploadedFiles.length > 0) {
            this.uploadedFileId = uploadedFiles[0].documentId;
            this.loadCSVFromFile();
        }
    }

    // Load CSV data from uploaded file
    async loadCSVFromFile() {
        try {
            this.isLoading = true;
            const csvLines = await loadCSVData({ documentId: this.uploadedFileId });
            this.csvData = this.parseCSV(csvLines);
            this.showToast('Success', 'File uploaded and processed successfully', 'success');
        } catch (error) {
            this.showToast('Error', 'Failed to process CSV file: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Parse CSV content
    parseCSV(csvLines) {
        if (csvLines.length === 0) return [];

        const headers = csvLines[0].split(',').map(h => h.trim().replace(/"/g, ''));
        const data = [];

        for (let i = 1; i < csvLines.length; i++) {
            if (csvLines[i].trim()) {
                const values = csvLines[i].split(',').map(v => v.trim().replace(/"/g, ''));
                const row = {};
                headers.forEach((header, index) => {
                    row[header] = values[index] || '';
                });
                data.push(row);
            }
        }

        return data;
    }

    // Handle field mapping
    handleFieldMapping(event) {
        const csvField = event.target.dataset.csvField;
        const salesforceField = event.detail.value;
        
        console.log('Field mapping:', csvField, '->', salesforceField);
        
        // Remove existing mapping for this CSV field
        this.fieldMappings = this.fieldMappings.filter(mapping => mapping.csvField !== csvField);
        
        // Add new mapping
        if (salesforceField) {
            this.fieldMappings.push({
                csvField: csvField,
                salesforceField: salesforceField
            });
        }
    }

    // Get mapped field for display
    getMappedField(csvField) {
        const mapping = this.fieldMappings.find(m => m.csvField === csvField);
        return mapping ? mapping.salesforceField : '';
    }

    // Generate preview data
    generatePreview() {
        if (this.csvData.length === 0 || this.fieldMappings.length === 0) return;

        this.mappedRecords = this.csvData.map(row => {
            const mappedRecord = {};
            this.fieldMappings.forEach(mapping => {
                if (row[mapping.csvField] !== undefined) {
                    mappedRecord[mapping.salesforceField] = row[mapping.csvField];
                }
            });
            return mappedRecord;
        });

        this.previewData = this.mappedRecords.slice(0, 5); // Show first 5 for preview
        this.showPreview = true;
    }

    // Import records
    async importRecords() {
        if (this.mappedRecords.length === 0) {
            this.showToast('Error', 'No records to import', 'error');
            return;
        }

        try {
            this.isLoading = true;
            this.importResult = await insertRecords({ records: this.mappedRecords, objectName: this.selectedObject });
            
            // Set total count
            this.importResult.totalCount = this.mappedRecords.length;
            
            // Show results
            this.showImportResults = true;
            
            // Show summary toast
            const message = `Import completed: ${this.importResult.successCount} successful, ${this.importResult.failureCount} failed`;
            const variant = this.importResult.failureCount === 0 ? 'success' : 'warning';
            this.showToast('Import Results', message, variant);
            
        } catch (error) {
            this.showToast('Error', 'Failed to import records: ' + error.body.message, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Navigation methods
    nextStep() {
        if (this.canProceedToNext) {
            if (this.currentStep === 3) {
                this.generatePreview();
            }
            this.currentStep++;
        }
    }

    previousStep() {
        if (this.canGoBack) {
            this.currentStep--;
        }
    }

    // Reset component
    resetComponent() {
        this.selectedObject = '';
        this.availableObjects = [];
        this.availableFields = [];
        this.csvData = [];
        this.fieldMappings = [];
        this.uploadedFileId = '';
        this.showFieldMapping = false;
        this.showPreview = false;
        this.previewData = [];
        this.mappedRecords = [];
        this.importResult = null;
        this.showImportResults = false;
        this.currentStep = 1;
        this.loadAvailableObjects();
    }

    // Show toast message
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }
} 