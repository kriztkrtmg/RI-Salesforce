import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMergeFields from '@salesforce/apex/RI_EmailTemplateBuilderController.getMergeFields';
import createEmailTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.createEmailTemplate';

export default class RiEmailTemplateBuilder extends LightningElement {
    @api recordId;
    @api recipientType = 'User'; // Default to User, can be 'Contact' for primary contact
    @api targetObjectType = 'Policy'; // Default target record type
    
    @track templateName = '';
    @track templateDescription = '';
    @track emailContent = '';
    @track mergeFields = [];
    @track isLoading = false;
    @track activeTab = 'editor';
    
    // Rich text editor state
    @track editorState = {
        canUndo: false,
        canRedo: false,
        isBold: false,
        isItalic: false,
        isUnderline: false,
        alignment: 'left'
    };

    connectedCallback() {
        this.loadMergeFields();
        this.setupKeyboardShortcuts();
    }

    setupKeyboardShortcuts() {
        document.addEventListener('keydown', (event) => {
            // Only handle shortcuts when the rich text editor is focused
            const editor = this.template?.querySelector('.rich-text-editor');
            if (!editor || !editor.contains(document.activeElement)) {
                return;
            }

            if (event.ctrlKey || event.metaKey) {
                switch (event.key) {
                    case 'b':
                        event.preventDefault();
                        this.handleBold();
                        break;
                    case 'i':
                        event.preventDefault();
                        this.handleItalic();
                        break;
                    case 'u':
                        event.preventDefault();
                        this.handleUnderline();
                        break;
                    case 'z':
                        event.preventDefault();
                        if (event.shiftKey) {
                            this.handleRedo();
                        } else {
                            this.handleUndo();
                        }
                        break;
                    case 'y':
                        event.preventDefault();
                        this.handleRedo();
                        break;
                }
            }
        });
    }

    loadMergeFields() {
        this.isLoading = true;
        getMergeFields({ 
            recipientType: this.recipientType,
            targetObjectType: this.targetObjectType 
        })
        .then(result => {
            this.mergeFields = result;
            this.isLoading = false;
        })
        .catch(error => {
            console.error('Error loading merge fields:', error);
            this.showToast('Error', 'Failed to load merge fields', 'error');
            this.isLoading = false;
        });
    }

    handleTemplateNameChange(event) {
        this.templateName = event.target.value;
    }

    handleTemplateDescriptionChange(event) {
        this.templateDescription = event.target.value;
    }

    handleContentChange(event) {
        this.emailContent = event.target.innerHTML;
        this.updateEditorState();
        this.protectMergeFields();
    }
    
    protectMergeFields() {
        // Ensure all merge fields remain non-editable after content changes
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;
        
        const mergeFields = editor.querySelectorAll('.merge-field');
        mergeFields.forEach(field => {
            if (!field.hasAttribute('contenteditable')) {
                field.setAttribute('contenteditable', 'false');
                field.setAttribute('spellcheck', 'false');
                field.style.pointerEvents = 'none';
                field.style.userSelect = 'none';
            }
        });
    }

    handleSaveTemplate() {
        if (!this.validateTemplate()) {
            return;
        }

        this.isLoading = true;
        const templateData = {
            templateName: this.templateName,
            templateDescription: this.templateDescription,
            emailContent: this.emailContent,
            recipientType: this.recipientType,
            targetObjectType: this.targetObjectType
        };
        createEmailTemplate({ templateData })
        .then(result => {
            this.showToast('Success', 'Email template created successfully', 'success');
            
            // Dispatch template created event
            const templateCreatedEvent = new CustomEvent('templatecreated', {
                detail: {
                    templateId: result,
                    templateName: this.templateName
                }
            });
            this.dispatchEvent(templateCreatedEvent);
            
            this.resetForm();
            this.isLoading = false;
        })
        .catch(error => {
            console.error('Error creating email template:', error);
            this.showToast('Error', 'Failed to create email template: ' + error.body.message, 'error');
            this.isLoading = false;
        });
    }

    validateTemplate() {
        const errors = [];
        
        // Validate template name
        if (!this.templateName.trim()) {
            errors.push('Template name is required');
        } else if (this.templateName.trim().length < 3) {
            errors.push('Template name must be at least 3 characters long');
        } else if (this.templateName.trim().length > 80) {
            errors.push('Template name must be less than 80 characters');
        }
        
        // Validate email content
        if (!this.emailContent.trim()) {
            errors.push('Email content is required');
        } else if (this.emailContent.trim().length < 10) {
            errors.push('Email content must be at least 10 characters long');
        }
        
        // Validate description if provided
        if (this.templateDescription.trim() && this.templateDescription.trim().length > 255) {
            errors.push('Description must be less than 255 characters');
        }
        
        // Check for required merge fields based on recipient type
        if (this.recipientType === 'Contact' && !this.emailContent.includes('Contact.')) {
            errors.push('Contact merge fields are recommended for Contact recipient type');
        }
        
        if (this.targetObjectType === 'Policy' && !this.emailContent.includes('Policy.')) {
            errors.push('Policy merge fields are recommended for Policy target object type');
        }
        
        if (errors.length > 0) {
            this.showToast('Validation Error', errors.join('. '), 'error');
            return false;
        }
        
        return true;
    }

    resetForm() {
        this.templateName = '';
        this.templateDescription = '';
        this.emailContent = '';
        const editor = this.template.querySelector('.rich-text-editor');
        if (editor) {
            editor.innerHTML = '';
        }
        this.activeTab = 'editor';
    }

    // Drag and Drop functionality
    handleDragStart(event) {
        const fieldData = {
            value: event.target.dataset.field,
            label: event.target.dataset.label
        };
        event.dataTransfer.setData('text/plain', JSON.stringify(fieldData));
        event.target.classList.add('dragging');
    }

    handleDragOver(event) {
        event.preventDefault();
        event.currentTarget.classList.add('drag-over');
    }

    handleDrop(event) {
        event.preventDefault();
        event.currentTarget.classList.remove('drag-over');
        
        const fieldData = JSON.parse(event.dataTransfer.getData('text/plain'));
        this.insertMergeField(fieldData);
        
        // Remove dragging class from all merge field items
        const draggingItems = this.template.querySelectorAll('.dragging');
        draggingItems.forEach(item => item.classList.remove('dragging'));
    }

    insertMergeField(fieldData) {
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;

        const selection = window.getSelection();
        if (selection.rangeCount > 0) {
            const range = selection.getRangeAt(0);
            range.deleteContents();
            
            const span = document.createElement('span');
            span.className = 'merge-field';
            span.style.backgroundColor = '#e8f4fd';
            span.style.padding = '2px 4px';
            span.style.borderRadius = '3px';
            span.style.border = '1px solid #1589ee';
            span.style.fontWeight = 'bold';
            span.style.display = 'inline-block';
            span.style.cursor = 'default';
            span.style.userSelect = 'none';
            span.textContent = fieldData.value;
            span.setAttribute('data-field', fieldData.value);
            span.setAttribute('data-label', fieldData.label);
            span.setAttribute('contenteditable', 'false');
            span.setAttribute('spellcheck', 'false');
            
            // Make the merge field non-editable
            span.addEventListener('keydown', (e) => {
                e.preventDefault();
                e.stopPropagation();
            });
            
            span.addEventListener('input', (e) => {
                e.preventDefault();
                e.stopPropagation();
            });
            
            span.addEventListener('paste', (e) => {
                e.preventDefault();
                e.stopPropagation();
            });
            
            span.addEventListener('click', (e) => {
                e.preventDefault();
                e.stopPropagation();
                // Move cursor after the merge field
                const range = document.createRange();
                range.setStartAfter(span);
                range.setEndAfter(span);
                const selection = window.getSelection();
                selection.removeAllRanges();
                selection.addRange(range);
            });
            
            span.addEventListener('mousedown', (e) => {
                e.preventDefault();
                e.stopPropagation();
            });
            
            range.insertNode(span);
            range.setStartAfter(span);
            range.setEndAfter(span);
            selection.removeAllRanges();
            selection.addRange(range);
            
            editor.focus();
        }
    }

    handlePaste(event) {
        // Allow paste but clean up any unwanted formatting
        event.preventDefault();
        const text = (event.clipboardData || window.clipboardData).getData('text/plain');
        document.execCommand('insertText', false, text);
    }

    // Rich text editor commands
    handleBold() {
        document.execCommand('bold');
        this.updateEditorState();
    }

    handleItalic() {
        document.execCommand('italic');
        this.updateEditorState();
    }

    handleUnderline() {
        document.execCommand('underline');
        this.updateEditorState();
    }

    handleAlignLeft() {
        document.execCommand('justifyLeft');
        this.updateEditorState();
    }

    handleAlignCenter() {
        document.execCommand('justifyCenter');
        this.updateEditorState();
    }

    handleAlignRight() {
        document.execCommand('justifyRight');
        this.updateEditorState();
    }

    handleJustify() {
        document.execCommand('justifyFull');
        this.updateEditorState();
    }

    handleBulletList() {
        document.execCommand('insertUnorderedList');
        this.updateEditorState();
    }

    handleNumberList() {
        document.execCommand('insertOrderedList');
        this.updateEditorState();
    }

    handleBlockquote() {
        document.execCommand('formatBlock', false, 'blockquote');
        this.updateEditorState();
    }

    handleUndo() {
        document.execCommand('undo');
        this.updateEditorState();
    }

    handleRedo() {
        document.execCommand('redo');
        this.updateEditorState();
    }

    handleClearFormatting() {
        document.execCommand('removeFormat');
        this.updateEditorState();
    }

    updateEditorState() {
        this.editorState.canUndo = document.queryCommandEnabled('undo');
        this.editorState.canRedo = document.queryCommandEnabled('redo');
        this.editorState.isBold = document.queryCommandState('bold');
        this.editorState.isItalic = document.queryCommandState('italic');
        this.editorState.isUnderline = document.queryCommandState('underline');
        
        // Update alignment state
        if (document.queryCommandState('justifyLeft')) {
            this.editorState.alignment = 'left';
        } else if (document.queryCommandState('justifyCenter')) {
            this.editorState.alignment = 'center';
        } else if (document.queryCommandState('justifyRight')) {
            this.editorState.alignment = 'right';
        } else if (document.queryCommandState('justifyFull')) {
            this.editorState.alignment = 'justify';
        } else {
            this.editorState.alignment = 'left';
        }
    }

    // Tab handling
    handleEditorTab() {
        this.activeTab = 'editor';
    }

    handlePreviewTab() {
        this.activeTab = 'preview';
        this.updatePreview();
    }

    updatePreview() {
        const previewContainer = this.template.querySelector('.preview-content');
        if (previewContainer) {
            previewContainer.innerHTML = this.emailContent;
        }
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    // Getters for template validation
    get isTemplateValid() {
        return this.templateName.trim() && this.emailContent.trim();
    }

    get canSave() {
        return this.isTemplateValid && !this.isLoading;
    }

    get isSaveDisabled() {
        return !this.canSave;
    }

    // Getters for tab states
    get isEditorTabActive() {
        return this.activeTab === 'editor';
    }

    get isPreviewTabActive() {
        return this.activeTab === 'preview';
    }

    // Getter for categorized merge fields
    get categorizedMergeFields() {
        const categories = {};
        
        // Group fields by type
        this.mergeFields.forEach(field => {
            if (!categories[field.type]) {
                categories[field.type] = {
                    type: field.type,
                    title: this.getCategoryTitle(field.type),
                    icon: this.getCategoryIcon(field.type),
                    fields: []
                };
            }
            categories[field.type].fields.push(field);
        });
        
        // Convert to array and sort
        return Object.values(categories).sort((a, b) => this.getCategoryOrder(a.type) - this.getCategoryOrder(b.type));
    }

    getCategoryTitle(type) {
        const titles = {
            'User': 'User Information',
            'Contact': 'Contact Information',
            'Policy': 'Policy Details',
            'Account': 'Account Information',
            'System': 'System Information'
        };
        return titles[type] || type;
    }

    getCategoryIcon(type) {
        const icons = {
            'User': 'utility:user',
            'Contact': 'utility:contact',
            'Policy': 'utility:policy',
            'Account': 'utility:account',
            'System': 'utility:settings'
        };
        return icons[type] || 'utility:unknown';
    }

    getCategoryOrder(type) {
        const order = {
            'User': 1,
            'Contact': 2,
            'Policy': 3,
            'Account': 4,
            'System': 5
        };
        return order[type] || 999;
    }
}

