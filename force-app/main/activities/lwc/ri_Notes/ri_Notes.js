/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 09-02-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api, track, wire } from 'lwc';
import getNotes from '@salesforce/apex/RI_NotesController.getNotes';
import saveNoteRecord from '@salesforce/apex/RI_NotesController.saveNoteRecord';
import getRecentNotes from '@salesforce/apex/RI_NotesController.getRecentNotes';
import getRecentNotesForPolicy from '@salesforce/apex/RI_NotesController.getRecentNotesForPolicy';
import getNotesForPolicy from '@salesforce/apex/RI_NotesController.getNotesForPolicy';
import getAllNotes from '@salesforce/apex/RI_NotesController.getNotes';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class RI_Notes extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api modalMode = false; // When true, show only the form without the list
    @track notes = [];
    @track showAddForm = false;
    newNoteTitle = '';
    newNoteContent = '';
    newNotePriority = '';
    recentNotes = [];
    allNotes = [];
    showModal = false;
    @track totalNotes = 0;
    @track hasMoreNotes = false;
    @track loading = false;
    @track loadingMessage = '';
    @track isNotesLoaded = false;
    @track noteId = '';
    @track showUploadButton = false;
    @track showDocumentType = true;

    @track isMultiple = true;
    @track titleError = '';
    @track contentError = '';
    @track priorityError = '';
    @track isUploadRequired = false;
    @track isHighlightChecked = false;
    @track shareWithAgent = false;
    @track showSharingControl = false;
    
    // Detect if we're in UW context
    get isUnderwritingSubmission() {
        // Check if we have an objectApiName property passed from parent
        if (this.objectApiName) {
            return this.objectApiName === 'Underwriting_Submission__c';
        }
        
        // Fallback: Check if the recordId is from an Underwriting_Submission__c object
        // This is more reliable than hardcoded prefixes
        if (this.recordId) {
            // We'll need to get this from the parent component or use a different approach
            // For now, we'll rely on the parent component passing objectApiName
            return false;
        }
        return false;
    }

    // Detect if we're on a policy page
    get isPolicyPage() {
        return this.objectApiName === 'VRNA__Policy__c';
    }

    get cleanedNoteContent() {
        if (!this.newNoteContent) {
            return '';
        }
        // Strip HTML tags for document uploader comments
        return this.newNoteContent.replace(/<[^>]*>/g, '').trim();
    }
    
    columns = [
        {
            label: 'Title',
            fieldName: 'linkName',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_blank'
            }
        },
        { label: 'Priority', fieldName: 'Priority__c' },
        { label: 'Created By', fieldName: 'CreatedByName' },
        { label: 'Created Date', fieldName: 'createdDateFormatted' }
    ];

    priorityOptions = [
        { label: 'High', value: 'High' },
        { label: 'Medium', value: 'Medium' },
        { label: 'Low', value: 'Low' }
    ];
    formats = ["font", "size", "bold", "italic", "underline", "list", "indent", "align", "link", "table", "color"];

    wiredRecentNotesResult;

    get formWrapperClass() {
        return this.modalMode 
            ? 'slds-p-around_medium' 
            : 'slds-box slds-theme_default slds-m-top_medium';
    }

    connectedCallback() {
        // In modal mode, automatically show the form
        if (this.modalMode) {
            this.showAddForm = true;
        }
    }

    @wire(getRecentNotes, { recordId: '$recordId' })
    wiredRecentNotes(result) {
        this.wiredRecentNotesResult = result;
        const { data, error } = result;
        if (data) {
            // For policy pages, use sharing-aware method instead of wire data
            if (this.isPolicyPage) {
                this.loadNotesWithSharing();
            } else {
                // For non-policy pages, use wire data
                this.isNotesLoaded = data.length > 0;
                this.recentNotes = data.map(this.mapNote);
                this.loadNotes();
            }
        } else if (error) {
            console.error('Error loading notes:', error);
        }
    }

    mapNote(note) {
        const content = note.Content__c || '';
        const plainContent = content.replace(/<[^>]+>/g, ' ');
        const trimmedContent = plainContent.length > 45 ? plainContent.slice(0, 45) + '...' : plainContent;
        const displayText = `${trimmedContent}`;
    
        return {
            ...note,
            CreatedByName: note.CreatedBy?.Name || 'Unknown',
            linkName: `/lightning/r/${note.Id}/view`,
            createdDateFormatted: new Date(note.CreatedDate).toLocaleDateString('en-US', {
                month: 'short',
                day: 'numeric',
                year: 'numeric'
            }),
            priority: note.Priority__c,
            content: note.Content__c,
            createdDateObj: new Date(note.CreatedDate),
            displayText
        };
    }

    // Load notes with sharing control for policy pages
    async loadNotesWithSharing() {
        if (this.isPolicyPage) {
            try {
                // For policy pages, use the sharing-aware method
                // This will show:
                // 1. Notes created on policy page (always visible)
                // 2. Notes created on UW page that are explicitly shared
                const result = await getRecentNotesForPolicy({ 
                    policyId: this.recordId, 
                    isAgentView: true, 
                    limitCount: 5 
                });
                
                this.isNotesLoaded = result.length > 0;
                this.recentNotes = result.map(this.mapNote);
                
            } catch (error) {
                console.error('Error loading notes with sharing:', error);
                // Fallback to regular method
                this.loadNotes();
            }
        } else {
            // For non-policy pages, use regular method
            this.loadNotes();
        }
    }


    getDateLabel(date) {
        const today = new Date();
        const noteDate = new Date(date);
        const oneDay = 24 * 60 * 60 * 1000;
        const diffDays = Math.floor((today - noteDate) / oneDay);

        if (diffDays === 0) return 'Today';
        if (diffDays === 1) return 'Yesterday';

        const options = { month: 'long', year: 'numeric' };
        return noteDate.toLocaleDateString(undefined, options);
    }

    loadNotes() {
        this.loading = true;
        this.loadingMessage = 'Loading notes...';

        // For policy pages, use sharing-aware method
        if (this.isPolicyPage) {
            getNotesForPolicy({ 
                policyId: this.recordId, 
                isAgentView: true 
            })
            .then(result => {
                this.notes = result.map(note => ({
                    ...note,
                    CreatedByName: note.CreatedBy?.Name,
                    linkName: `/lightning/r/${note.Id}/view`,
                    priority: note.Priority__c
                }));
                this.totalNotes = result.length;
                this.hasMoreNotes = result.length > 5;
            })
            .catch(error => {
                console.error('Error loading notes with sharing:', error);
                this.showToast('Error', 'Error loading notes', 'error');
            })
            .finally(() => {
                this.loading = false;
            });
        } else {
            // For non-policy pages, use regular method
            getNotes({ recordId: this.recordId })
                .then(result => {
                    this.notes = result.map(note => ({
                        ...note,
                        CreatedByName: note.CreatedBy?.Name,
                        linkName: `/lightning/r/${note.Id}/view`,
                        priority: note.Priority__c
                    }));
                    this.totalNotes = result.length;
                    this.hasMoreNotes = result.length > 5;
                })
                .catch(error => {
                    console.error('Error loading notes', error);
                    this.showToast('Error', 'Error loading notes', 'error');
                })
                .finally(() => {
                    this.loading = false;
                });
        }
    }

    handleRowAction(event) {
        const noteId = event.detail.row.Id;
        window.open('/' + noteId, '_blank');
    }

    toggleAddForm() {
        this.showAddForm = !this.showAddForm;
        if (this.showAddForm) {
            this.newNotePriority = 'Medium'; // Default priority
        }
    }

    handleTitleChange(event) {
        this.newNoteTitle = event.target.value;
        this.titleError = '';
    }

    handleContentChange(event) {
        this.newNoteContent = event.target.value;
        this.contentError = '';
    }

    handlePriorityChange(event) {
        this.newNotePriority = event.target.value;
        this.priorityError = '';
    }

    handleHighlightToggle(event) {
        this.isHighlightChecked = event.target.checked;
    }

    handleShareWithAgentChange(event) {
        this.shareWithAgent = event.target.checked;
        
        // Automatically check E&O when sharing with agent
        if (this.shareWithAgent) {
            this.isErrorAndOmissionChecked = true;
        }
    }

    handleKeyPress(event) {
        if (event.key === 'Enter' && event.ctrlKey) {
            this.saveNote();
        }
    }

    validateFields() {
        let isValid = true;
        
        if (!this.newNoteTitle) {
            this.titleError = 'Please enter a title';
            isValid = false;
        }
        
        if (!this.newNoteContent) {
            this.contentError = 'Please enter content';
            isValid = false;
        }
        
        if (!this.newNotePriority) {
            this.priorityError = 'Please select a priority';
            isValid = false;
        }
        
        return isValid;
    }

    async saveNote() {
        try {
            // Validate required fields
            if (!this.validateFields()) {
                return;
            }
    
            this.loading = true;
            this.loadingMessage = 'Saving note...';
    
            // Prepare note data
            const noteData = {
                parentId: this.recordId,
                title: this.newNoteTitle,
                content: this.newNoteContent,
                priority: this.newNotePriority,
                isHighlight: this.isHighlightChecked,
                shareWithAgent: this.shareWithAgent
            };
            // Save the note record
            const result = await saveNoteRecord({ params: noteData });
            if (result) {
                this.noteId = result.Id;
                // Upload documents using the child component with unified sharing control
                const documentUploader = this.template.querySelector('c-ri_document-uploader');
                if (documentUploader) {
                    try {
                        // Check if there are files to upload
                        const hasFiles = await documentUploader.checkIfHasFiles();
                        if (hasFiles) {
                            // Pass the sharing preference to the document uploader
                            // This will be used by the document uploader to set sharing metadata
                            documentUploader.shareDocumentWithAgent = this.shareWithAgent;
                            console.log('Notes component - Setting shareWithAgent on document uploader:', this.shareWithAgent);
                            
                            // For UW submissions
                            if (this.isUnderwritingSubmission) {
                                // Pass the note ID as additional metadata for document linking
                                documentUploader.noteId = this.noteId;
                                documentUploader.recordId = this.recordId;
                                documentUploader.objectApiName = this.objectApiName;
                                documentUploader.isErrorAndOmissionChecked = true;
                                await documentUploader.uploadAllFiles();
            
                            } else {
                                // For Policy pages, upload to the note record (Notes tab)
                                documentUploader.recordId = this.noteId;
                                documentUploader.objectApiName = this.objectApiName;
                                documentUploader.isErrorAndOmissionChecked = true;
                                await documentUploader.uploadAllFiles();
                            }
                        }
                    } catch (uploadError) {
                        console.error('Error uploading documents:', uploadError);
                        this.showToast('Warning', 'Note saved but document upload failed: ' + uploadError.message, 'warning');
                    }
                }
    
                // Refresh the notes list
                if (this.isPolicyPage) {
                    // For policy pages, manually refresh with sharing
                    await this.loadNotesWithSharing();
                } else {
                    // For non-policy pages, use wire refresh
                    await refreshApex(this.wiredRecentNotesResult);
                }
                
                // Reset form and show success message
                this.resetForm();
                this.showToast('Success', 'Note saved successfully', 'success');
                this.refreshActivities();
            }
    
        } catch (error) {
            console.error('Error saving note:', error);
            this.showToast('Error', error?.body?.message || error?.message || 'Error saving note', 'error');
        } finally {
            this.loading = false;
            this.loadingMessage = '';
            // Fire event to close parent modal always
            this.dispatchEvent(new CustomEvent('closeparentmodal', { bubbles: true, composed: true }));
        }
    }

    handleViewAll(event) {
        event.preventDefault();
        // For policy pages, use sharing-aware method
        if (this.isPolicyPage) {
            getNotesForPolicy({ 
                policyId: this.recordId, 
                isAgentView: true 
            })
            .then(result => {
                this.allNotes = result.map(note => ({
                    ...note,
                    CreatedByName: note.CreatedBy?.Name,
                    createdDateFormatted: new Date(note.CreatedDate).toLocaleDateString('en-US', {
                        month: 'short',
                        day: 'numeric',
                        year: 'numeric'
                    }),
                    linkName: '/' + note.Id
                }));
                this.showModal = true;
            })
            .catch(error => {
                console.error('Error loading all notes with sharing:', error);
            });
        } else {
            // For non-policy pages, use regular method
            getAllNotes({ recordId: this.recordId })
                .then(result => {
                    this.allNotes = result.map(note => ({
                        ...note,
                        CreatedByName: note.CreatedBy?.Name,
                        createdDateFormatted: new Date(note.CreatedDate).toLocaleDateString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric'
                        }),
                        linkName: '/' + note.Id
                    }));
                    this.showModal = true;
                })
                .catch(error => {
                    console.error('Error loading all notes', error);
                });
        }
    }

    handleCloseModal() {
        this.showModal = false;
        this.allNotes = [];
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    resetForm() {
        this.newNoteTitle = '';
        this.newNoteContent = '';
        this.newNotePriority = '';
        this.titleError = '';
        this.contentError = '';
        this.shareWithAgent = false;
        this.priorityError = '';
        this.showAddForm = false;
    }

    refreshActivities() {
    // Send message to refresh activities timeline
    window.postMessage({
                    source: 'ri_notes',
                    action: 'refreshActivities',
            recordId: this.recordId,
            timestamp: Date.now()
        }, '*');
    }

    // Method to refresh notes when component is refreshed
    @api
    refreshNotes() {
        if (this.isPolicyPage) {
            this.loadNotesWithSharing();
        } else {
            refreshApex(this.wiredRecentNotesResult);
        }
    }
}
