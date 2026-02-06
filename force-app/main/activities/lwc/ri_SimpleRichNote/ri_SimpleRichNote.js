/**
 * @description Simple Rich Note component for creating and viewing notes
 * @author      Auto-generated
 * @date        2026-01-23
 * @group       Notes
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import USER_ID from '@salesforce/user/Id';
import USER_FIRST_NAME from '@salesforce/schema/User.FirstName';
import USER_LAST_NAME from '@salesforce/schema/User.LastName';

// Apex methods
import getNotes from '@salesforce/apex/RI_SimpleRichNoteController.getNotes';
import insertNote from '@salesforce/apex/RI_SimpleRichNoteController.insertNote';
import updateNote from '@salesforce/apex/RI_SimpleRichNoteController.updateNote';

// Constants
const MAX_TITLE_LENGTH = 80;

// Object configuration - maps object API names to their name fields, icons, and lookup fields
const OBJECT_CONFIG = {
    'Request__c': {
        nameField: 'Request__c.Name',
        icon: 'standard:service_request',
        lookupField: 'Request__c'
    },
    'VRNA__Policy__c': {
        nameField: 'VRNA__Policy__c.Name',
        icon: 'standard:policy',
        lookupField: 'Policy__c'
    },
    'Account': {
        nameField: 'Account.Name',
        icon: 'standard:account',
        lookupField: 'Account__c'
    }
};

export default class Ri_SimpleRichNote extends LightningElement {
    @api recordId;
    @api objectApiName;
    @api title = 'Notes';

    @track notes = [];
    @track showModal = false;
    @track showViewModal = false;
    @track noteTitle = '';
    @track noteContent = '';
    @track recordNameValue = '';
    @track currentUserName = '';
    @track currentUserId = USER_ID;
    @track viewingNote = null;
    @track editNoteTitle = '';
    @track editNoteContent = '';
    @track originalNoteContent = ''; // Store original content for comparison
    @track isLoading = false;
    @track titleError = '';

    // Store wired result for refresh
    wiredNotesResult;

    // Rich text formats available in the editor
    richTextFormats = [
        'font',
        'size',
        'bold',
        'italic',
        'underline',
        'strike',
        'list',
        'indent',
        'align',
        'link',
        'image',
        'clean',
        'table',
        'header'
    ];

    /**
     * @description Check if object is supported
     */
    get isObjectSupported() {
        return OBJECT_CONFIG.hasOwnProperty(this.objectApiName);
    }

    /**
     * @description Get the fields to query based on object type
     */
    get fieldsToQuery() {
        const config = OBJECT_CONFIG[this.objectApiName];
        if (config) {
            return [config.nameField];
        }
        return [];
    }

    /**
     * @description Wire adapter to fetch notes for the record
     */
    @wire(getNotes, { recordId: '$recordId', objectApiName: '$objectApiName' })
    wiredNotes(result) {
        this.wiredNotesResult = result;
        const { error, data } = result;
        
        if (data) {
            this.notes = data.map(note => this.formatNoteForDisplay(note));
        } else if (error) {
            console.error('Error fetching notes:', error);
            this.notes = [];
        }
    }

    /**
     * @description Wire adapter to fetch record data
     */
    @wire(getRecord, { recordId: '$recordId', fields: '$fieldsToQuery' })
    wiredRecord({ error, data }) {
        if (data) {
            // Extract the Name field value from the record
            const nameField = data.fields.Name;
            this.recordNameValue = nameField ? nameField.value : '';
        } else if (error) {
            console.error('Error fetching record:', error);
            this.recordNameValue = '';
        }
    }

    /**
     * @description Wire adapter to fetch current user data
     */
    @wire(getRecord, { recordId: USER_ID, fields: [USER_FIRST_NAME, USER_LAST_NAME] })
    wiredUser({ error, data }) {
        if (data) {
            const firstName = data.fields.FirstName?.value || '';
            const lastName = data.fields.LastName?.value || '';
            this.currentUserName = `${firstName} ${lastName}`.trim() || 'Unknown User';
        } else if (error) {
            console.error('Error fetching user:', error);
            this.currentUserName = 'Unknown User';
        }
    }

    /**
     * @description Set rich text editor height after render
     */
    renderedCallback() {
        this.setRichTextHeight();
    }

    /**
     * @description Set the height of rich text editors
     */
    setRichTextHeight() {
        const richTextEditors = this.template.querySelectorAll('lightning-input-rich-text');
        richTextEditors.forEach(editor => {
            editor.style.setProperty('--slds-c-textarea-sizing-min-height', '280px');
            editor.style.minHeight = '300px';
            editor.style.height = '100%';
            editor.style.display = 'flex';
            editor.style.flexDirection = 'column';
            editor.style.flex = '1';
        });
    }

    /**
     * @description Format a note record for display in the UI
     * @param {Object} note - The RI_Notes__c record
     * @returns {Object} Formatted note object
     */
    formatNoteForDisplay(note) {
        const modifiedByFirstName = note.LastModifiedBy?.FirstName || '';
        const modifiedByLastName = note.LastModifiedBy?.LastName || '';
        const modifiedByName = `${modifiedByFirstName} ${modifiedByLastName}`.trim() || 'Unknown User';
        
        return {
            id: note.Id,
            title: note.Name || 'Untitled Note',
            content: note.Content__c || '',
            contentPreview: this.getContentPreview(note.Content__c),
            modifiedByName: modifiedByName,
            modifiedById: note.LastModifiedById,
            modifiedByLink: `/lightning/r/User/${note.LastModifiedById}/view`,
            formattedDate: this.formatDate(new Date(note.LastModifiedDate)),
            link: `/lightning/r/RI_Notes__c/${note.Id}/view`
        };
    }

    /**
     * @description Computed property for card title with note count
     */
    get cardTitle() {
        return `${this.title} (${this.notes.length})`;
    }

    /**
     * @description Check if there are any notes
     */
    get hasNotes() {
        return this.notes && this.notes.length > 0;
    }

    /**
     * @description Get record name for display
     */
    get recordName() {
        return this.recordNameValue || '';
    }

    /**
     * @description Check if we have a record name to display
     */
    get hasRecordName() {
        return this.recordId && this.recordNameValue;
    }

    /**
     * @description Get appropriate icon for the record type
     */
    get recordIcon() {
        const config = OBJECT_CONFIG[this.objectApiName];
        return config ? config.icon : 'standard:record';
    }

    /**
     * @description Check if title has error
     */
    get hasTitleError() {
        return this.titleError && this.titleError.length > 0;
    }

    /**
     * @description Get remaining characters for title
     */
    get titleCharacterCount() {
        const remaining = MAX_TITLE_LENGTH - (this.noteTitle?.length || 0);
        return `${remaining} characters remaining`;
    }

    /**
     * @description Get remaining characters for edit title
     */
    get editTitleCharacterCount() {
        const remaining = MAX_TITLE_LENGTH - (this.editNoteTitle?.length || 0);
        return `${remaining} characters remaining`;
    }

    /**
     * @description Validate title length
     * @param {String} title - The title to validate
     * @returns {Boolean} True if valid
     */
    validateTitle(title) {
        if (title && title.length > MAX_TITLE_LENGTH) {
            this.titleError = `Title cannot exceed ${MAX_TITLE_LENGTH} characters.`;
            return false;
        }
        this.titleError = '';
        return true;
    }

    /**
     * @description Get title or default value
     * @param {String} title - The title input
     * @returns {String} Title or 'Untitled Note'
     */
    getTitleOrDefault(title) {
        return title && title.trim().length > 0 ? title.trim() : 'Untitled Note';
    }

    /**
     * @description Open the new note modal
     */
    handleNewNote() {
        if (!this.isObjectSupported) {
            this.showToast('Error', 'This object type is not supported for notes.', 'error');
            return;
        }
        this.noteTitle = '';
        this.noteContent = '';
        this.titleError = '';
        this.showModal = true;
    }

    /**
     * @description Close the modal
     */
    handleCloseModal() {
        this.showModal = false;
        this.noteTitle = '';
        this.noteContent = '';
        this.titleError = '';
    }

    /**
     * @description Handle title input change
     * @param {Event} event - The change event
     */
    handleTitleChange(event) {
        this.noteTitle = event.target.value;
        // Clear error on change, validate on save
        if (this.noteTitle.length <= MAX_TITLE_LENGTH) {
            this.titleError = '';
        } else {
            this.titleError = `Title cannot exceed ${MAX_TITLE_LENGTH} characters.`;
        }
    }

    /**
     * @description Handle rich text content change
     * @param {Event} event - The change event
     */
    handleContentChange(event) {
        this.noteContent = event.target.value;
    }

    /**
     * @description Handle save button click - creates a new note
     */
    async handleSave() {
        // Validate title
        if (!this.validateTitle(this.noteTitle)) {
            return;
        }

        // Check if object is supported
        if (!this.isObjectSupported) {
            this.showToast('Error', 'This object type is not supported for notes.', 'error');
            return;
        }

        // If both title and content are empty, just close the modal without saving
        const hasTitle = this.noteTitle && this.noteTitle.trim().length > 0;
        const hasContent = this.noteContent && this.noteContent.trim().length > 0;
        if (!hasTitle && !hasContent) {
            this.handleCloseModal();
            return;
        }

        this.isLoading = true;

        try {
            const result = await insertNote({
                noteInput: {
                    title: this.getTitleOrDefault(this.noteTitle),
                    content: this.noteContent,
                    recordId: this.recordId,
                    objectApiName: this.objectApiName
                }
            });

            // Close modal first
            this.handleCloseModal();
            
            // Refresh the notes list
            await refreshApex(this.wiredNotesResult);
            
            // Show toast after modal closes (delay for animation)
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                this.showToast('Success', 'Note created successfully.', 'success');
            }, 350);
        } catch (error) {
            console.error('Error creating note:', error);
            const errorMessage = error.body?.message || 'An error occurred while creating the note.';
            this.showToast('Error', errorMessage, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * @description Handle clicking on a note title to view/edit it
     * @param {Event} event - The click event
     */
    handleViewNote(event) {
        event.preventDefault();
        const noteId = event.currentTarget.dataset.id;
        this.viewingNote = this.notes.find(note => note.id === noteId);
        if (this.viewingNote) {
            // Populate edit fields with current note values
            this.editNoteTitle = this.viewingNote.title;
            this.editNoteContent = this.viewingNote.content;
            this.originalNoteContent = this.viewingNote.content; // Store original for comparison
            this.titleError = '';
            this.showViewModal = true;
        }
    }

    /**
     * @description Handle edit title input change
     * @param {Event} event - The change event
     */
    handleEditTitleChange(event) {
        this.editNoteTitle = event.target.value;
        // Clear error on change, validate on save
        if (this.editNoteTitle.length <= MAX_TITLE_LENGTH) {
            this.titleError = '';
        } else {
            this.titleError = `Title cannot exceed ${MAX_TITLE_LENGTH} characters.`;
        }
    }

    /**
     * @description Handle edit rich text content change
     * @param {Event} event - The change event
     */
    handleEditContentChange(event) {
        this.editNoteContent = event.target.value;
    }

    /**
     * @description Handle update note button click
     */
    async handleUpdateNote() {
        if (!this.viewingNote?.id) {
            this.showToast('Error', 'No note selected for update.', 'error');
            return;
        }

        // Check if content has changed - if not, just close the modal
        if (this.editNoteContent === this.originalNoteContent) {
            this.handleCloseViewModal();
            return;
        }

        this.isLoading = true;

        try {
            const result = await updateNote({
                noteId: this.viewingNote.id,
                title: this.editNoteTitle,
                content: this.editNoteContent
            });

            // Close modal first
            this.handleCloseViewModal();
            
            // Refresh the notes list
            await refreshApex(this.wiredNotesResult);
            
            // Show toast after modal closes (delay for animation)
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                this.showToast('Success', 'Note updated successfully.', 'success');
            }, 350);
        } catch (error) {
            console.error('Error updating note:', error);
            const errorMessage = error.body?.message || 'An error occurred while updating the note.';
            this.showToast('Error', errorMessage, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    /**
     * @description Close the view modal
     */
    handleCloseViewModal() {
        this.showViewModal = false;
        this.viewingNote = null;
        this.editNoteTitle = '';
        this.editNoteContent = '';
        this.originalNoteContent = '';
        this.titleError = '';
    }

    /**
     * @description Get a preview of the content (strip HTML and truncate)
     * @param {String} content - The HTML content
     * @returns {String} Plain text preview
     */
    getContentPreview(content) {
        if (!content) return '';
        // Strip HTML tags
        let plainText = content.replace(/<[^>]*>/g, ' ').trim();
        // Decode HTML entities
        plainText = this.decodeHtmlEntities(plainText);
        // Truncate to 100 characters
        return plainText.length > 100 ? plainText.substring(0, 100) + '...' : plainText;
    }

    /**
     * @description Decode HTML entities to their actual characters
     * @param {String} text - Text with HTML entities
     * @returns {String} Decoded text
     */
    decodeHtmlEntities(text) {
        if (!text) return '';
        const entities = {
            '&#39;': "'",
            '&#x27;': "'",
            '&apos;': "'",
            '&quot;': '"',
            '&#34;': '"',
            '&amp;': '&',
            '&#38;': '&',
            '&lt;': '<',
            '&#60;': '<',
            '&gt;': '>',
            '&#62;': '>',
            '&nbsp;': ' ',
            '&#160;': ' '
        };
        
        let decoded = text;
        for (const [entity, char] of Object.entries(entities)) {
            decoded = decoded.split(entity).join(char);
        }
        return decoded;
    }

    /**
     * @description Format date for display
     * @param {Date} date - The date to format
     * @returns {String} Formatted date string
     */
    formatDate(date) {
        const options = {
            month: 'numeric',
            day: 'numeric',
            year: 'numeric',
            hour: 'numeric',
            minute: '2-digit',
            hour12: true
        };
        return date.toLocaleDateString('en-US', options);
    }

    /**
     * @description Show a toast message
     * @param {String} title - Toast title
     * @param {String} message - Toast message
     * @param {String} variant - Toast variant (success, error, warning, info)
     */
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
