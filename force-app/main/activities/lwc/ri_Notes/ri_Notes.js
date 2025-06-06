import { LightningElement, api, track, wire } from 'lwc';
import getNotes from '@salesforce/apex/RI_NotesController.getNotes';
import saveNoteRecord from '@salesforce/apex/RI_NotesController.saveNoteRecord';
import getRecentNotes from '@salesforce/apex/RI_NotesController.getRecentNotes';
import getAllNotes from '@salesforce/apex/RI_NotesController.getNotes';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class RI_Notes extends LightningElement {
    @api recordId;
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
    @track groupedNotes = [];
    @track isNotesLoaded = false;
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

    @wire(getRecentNotes, { recordId: '$recordId' })
    wiredRecentNotes(result) {
        this.wiredRecentNotesResult = result;
        const { data, error } = result;
        if (data) {
            this.isNotesLoaded = data.length > 0;
            this.recentNotes = data.map(this.mapNote);
            this.groupNotesByDate();
            this.loadNotes();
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
    

    groupNotesByDate() {
        const groups = {};
        this.recentNotes.forEach(note => {
            const dateLabel = this.getDateLabel(note.createdDateObj);
            if (!groups[dateLabel]) {
                groups[dateLabel] = [];
            }
            groups[dateLabel].push(note);
        });
        this.groupedNotes = Object.keys(groups).map(label => ({
            label,
            notes: groups[label]
        }));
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
    }

    handleContentChange(event) {
        this.newNoteContent = event.target.value;
    }

    handlePriorityChange(event) {
        this.newNotePriority = event.target.value;
    }

    handleKeyPress(event) {
        if (event.key === 'Enter' && event.ctrlKey) {
            this.saveNote();
        }
    }

    saveNote() {
        if (!this.newNoteTitle || !this.newNoteContent || !this.newNotePriority) {
            this.showToast('Error', 'Please fill in all fields', 'error');
            return;
        }

        this.loading = true;

        const params = {
            parentId: this.recordId,
            title: this.newNoteTitle,
            content: this.newNoteContent,
            priority: this.newNotePriority
        };

        saveNoteRecord({ params: params })
            .then(() => {
                return refreshApex(this.wiredRecentNotesResult);
            })
            .then(() => {
                this.newNoteTitle = '';
                this.newNoteContent = '';
                this.showAddForm = false;
                this.showToast('Success', 'Note saved successfully', 'success');
            })
            .catch(error => {
                console.error('Error saving note', error);
                this.showToast('Error', 'Error saving note: ' + error.body.message, 'error');
            })
            .finally(() => {
                this.loading = false;
            });
    }

    handleViewAll(event) {
        event.preventDefault();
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
}
