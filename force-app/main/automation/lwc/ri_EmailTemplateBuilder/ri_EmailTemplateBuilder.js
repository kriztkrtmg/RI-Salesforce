import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMergeFields from '@salesforce/apex/RI_EmailTemplateBuilderController.getMergeFields';
import createEmailTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.createEmailTemplate';
import mergeTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.mergeTemplate';

export default class RiEmailTemplateBuilder extends LightningElement {
    @api recordId;
    @api recipientType = 'User'; // Default to User, can be 'Contact' for primary contact
    @api targetObjectType = 'Policy'; // Default target record type
    
    @track templateName = '';
    @track templateDescription = '';
    @track emailSubject = '';
    @track emailContent = '';
    @track mergeFields = [];
    @track isLoading = false;
    @track activeTab = 'editor';
    @track collapsedCategories = new Set(); // Track which categories are collapsed
    @track isDraggingMergeField = false; // Track if we're currently dragging a merge field
    @track searchTerm = ''; // Track search term for merge fields
    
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
        this.setupDragAndDropRestrictions();
    }

    disconnectedCallback() {
        // Clean up event listeners
        document.removeEventListener('dragover', this.handleGlobalDragOver);
        document.removeEventListener('drop', this.handleGlobalDrop);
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
            this.initializeCollapsedCategories();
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

    handleEmailSubjectChange(event) {
        this.emailSubject = event.target.value;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value.toLowerCase();
    }

    handleClearSearch() {
        this.searchTerm = '';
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
            emailContent: this.getProcessedEmailContent(),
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
        
        // Set flag to track merge field dragging
        this.isDraggingMergeField = true;
        
        // Add visual feedback for drag restrictions
        document.body.classList.add('dragging-merge-field');
        
        // Add dragend event listener to clean up dragging state
        event.target.addEventListener('dragend', () => {
            event.target.classList.remove('dragging');
            document.body.classList.remove('dragging-merge-field');
            this.isDraggingMergeField = false;
        }, { once: true });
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
        
        // Remove body class for visual feedback
        document.body.classList.remove('dragging-merge-field');
        
        // Reset the dragging flag
        this.isDraggingMergeField = false;
    }

    setupDragAndDropRestrictions() {
        // Bind the global event handlers to preserve 'this' context
        this.handleGlobalDragOver = this.handleGlobalDragOver.bind(this);
        this.handleGlobalDrop = this.handleGlobalDrop.bind(this);
        
        // Add global event listeners to prevent drops outside the editor
        // Use bubble phase to let the editor handle its own events first
        document.addEventListener('dragover', this.handleGlobalDragOver, false);
        document.addEventListener('drop', this.handleGlobalDrop, false);
    }

    handleGlobalDragOver(event) {
        // Only handle if we're dragging a merge field
        if (this.isDraggingMergeField) {
            const editor = this.template?.querySelector('.rich-text-editor');
            
            // Check if the drag is over the rich text editor or its container
            const isOverEditor = editor && (
                editor.contains(event.target) || 
                event.target === editor ||
                event.target.closest('.rich-text-editor') === editor ||
                event.target.closest('.email-content-area')?.contains(editor)
            );
            
            if (isOverEditor) {
                // Allow drop in editor
                event.preventDefault();
                event.stopPropagation();
            } else {
                // Prevent drop everywhere else
                event.preventDefault();
                event.stopPropagation();
            }
        }
    }

    handleGlobalDrop(event) {
        // Only handle if we're dragging a merge field and the event hasn't been handled yet
        if (this.isDraggingMergeField && !event.defaultPrevented) {
            const editor = this.template?.querySelector('.rich-text-editor');
            
            // Only prevent if we're clearly outside the editor area
            // Check if the target is NOT in the editor or its parent containers
            const isOutsideEditor = !editor || (
                !editor.contains(event.target) && 
                event.target !== editor &&
                !event.target.closest('.rich-text-editor') &&
                !event.target.closest('.email-content-area')
            );
            
            if (isOutsideEditor) {
                // Prevent drop outside the editor
                event.preventDefault();
                event.stopPropagation();
                
                // Remove dragging class from all merge field items
                const draggingItems = this.template.querySelectorAll('.dragging');
                draggingItems.forEach(item => item.classList.remove('dragging'));
                
                // Remove body class for visual feedback
                document.body.classList.remove('dragging-merge-field');
                
                // Reset the dragging flag
                this.isDraggingMergeField = false;
                
                // Show a toast message to inform the user
                this.showToast('Invalid Drop Zone', 'Merge fields can only be dropped in the email editor', 'warning');
            }
        }
    }

    insertMergeField(fieldData) {
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;

        // Ensure the editor is focused and has a proper selection
        editor.focus();
        
        const selection = window.getSelection();
        let range;
        
        if (selection.rangeCount > 0) {
            range = selection.getRangeAt(0);
            // Check if the selection is actually in the editor
            if (!editor.contains(range.commonAncestorContainer)) {
                // If not, create a new range at the end of the editor
                range = document.createRange();
                range.selectNodeContents(editor);
                range.collapse(false); // Collapse to end
                selection.removeAllRanges();
                selection.addRange(range);
            }
        } else {
            // No selection, create one at the end of the editor
            range = document.createRange();
            range.selectNodeContents(editor);
            range.collapse(false); // Collapse to end
            selection.removeAllRanges();
            selection.addRange(range);
        }
        
        range.deleteContents();
        
        // Create the main pill container
        const pillContainer = document.createElement('span');
        pillContainer.className = 'merge-field-pill';
        pillContainer.style.display = 'inline-flex';
        pillContainer.style.alignItems = 'center';
        pillContainer.style.backgroundColor = '#e8f4fd';
        pillContainer.style.padding = '2px 4px';
        pillContainer.style.borderRadius = '12px';
        pillContainer.style.border = '1px solid #1589ee';
        pillContainer.style.fontWeight = 'bold';
        pillContainer.style.cursor = 'default';
        pillContainer.style.userSelect = 'none';
        pillContainer.style.margin = '0 2px';
        pillContainer.style.fontSize = '0.875rem';
        pillContainer.style.fontFamily = 'Salesforce Sans, Arial, sans-serif';
        pillContainer.setAttribute('data-field', fieldData.value);
        pillContainer.setAttribute('data-label', fieldData.label);
        pillContainer.setAttribute('contenteditable', 'false');
        pillContainer.setAttribute('spellcheck', 'false');
        
        // Create the label text
        const labelSpan = document.createElement('span');
        labelSpan.textContent = fieldData.label;
        labelSpan.style.color = '#0176d3';
        labelSpan.style.marginRight = '4px';
        
        // Create the remove button
        const removeButton = document.createElement('span');
        removeButton.innerHTML = '×';
        removeButton.style.color = '#706e6b';
        removeButton.style.cursor = 'pointer';
        removeButton.style.fontSize = '14px';
        removeButton.style.fontWeight = 'bold';
        removeButton.style.marginLeft = '2px';
        removeButton.style.padding = '0 2px';
        removeButton.style.borderRadius = '50%';
        removeButton.style.width = '16px';
        removeButton.style.height = '16px';
        removeButton.style.display = 'flex';
        removeButton.style.alignItems = 'center';
        removeButton.style.justifyContent = 'center';
        removeButton.style.lineHeight = '1';
        removeButton.title = 'Remove merge field';
        
        // Add hover effect to remove button
        removeButton.addEventListener('mouseenter', () => {
            removeButton.style.backgroundColor = '#ea001e';
            removeButton.style.color = '#ffffff';
        });
        
        removeButton.addEventListener('mouseleave', () => {
            removeButton.style.backgroundColor = 'transparent';
            removeButton.style.color = '#706e6b';
        });
        
        // Add click handler for remove button
        removeButton.addEventListener('click', (e) => {
            e.preventDefault();
            e.stopPropagation();
            this.removeMergeField(pillContainer);
        });
        
        // Assemble the pill
        pillContainer.appendChild(labelSpan);
        pillContainer.appendChild(removeButton);
        
        // Make the merge field non-editable
        pillContainer.addEventListener('keydown', (e) => {
            e.preventDefault();
            e.stopPropagation();
        });
        
        pillContainer.addEventListener('input', (e) => {
            e.preventDefault();
            e.stopPropagation();
        });
        
        pillContainer.addEventListener('paste', (e) => {
            e.preventDefault();
            e.stopPropagation();
        });
        
        pillContainer.addEventListener('click', (e) => {
            e.preventDefault();
            e.stopPropagation();
            // Move cursor after the merge field
            const range = document.createRange();
            range.setStartAfter(pillContainer);
            range.setEndAfter(pillContainer);
            const selection = window.getSelection();
            selection.removeAllRanges();
            selection.addRange(range);
        });
        
        pillContainer.addEventListener('mousedown', (e) => {
            e.preventDefault();
            e.stopPropagation();
        });
        
        // Insert the pill into the editor
        range.insertNode(pillContainer);
        
        // Position cursor after the inserted pill
        range.setStartAfter(pillContainer);
        range.setEndAfter(pillContainer);
        selection.removeAllRanges();
        selection.addRange(range);
        
        // Ensure editor stays focused
        editor.focus();
        
        // Update the email content
        this.updateEmailContent();
    }

    updateEmailContent() {
        const editor = this.template.querySelector('.rich-text-editor');
        if (editor) {
            this.emailContent = editor.innerHTML;
        }
    }

    removeMergeField(pillElement) {
        // Remove the pill from the DOM
        if (pillElement && pillElement.parentNode) {
            pillElement.parentNode.removeChild(pillElement);
            
            // Update the email content
            this.updateEmailContent();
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
            // Get the processed email content (with merge field syntax)
            const processedContent = this.getProcessedEmailContent();
            console.log('Processed content:', processedContent);
            console.log('Email subject:', this.emailSubject || 'Email Subject');
            
            // Use the mergeTemplate method to get the final HTML
            mergeTemplate({ 
                body: processedContent, 
                subject: this.emailSubject || 'Email Subject' 
            })
            .then(result => {
                console.log('Merged template result:', result);
                console.log('Result length:', result.length);
                previewContainer.innerHTML = result;
            })
            .catch(error => {
                console.error('Error merging template:', error);
                // Fallback to showing the processed content directly
                previewContainer.innerHTML = processedContent;
            });
        }
    }

    getProcessedEmailContent() {
        // Create a temporary div to process the content
        const tempDiv = document.createElement('div');
        tempDiv.innerHTML = this.emailContent;
        
        // Find all merge field pills and replace them with the actual merge field syntax
        const mergeFieldPills = tempDiv.querySelectorAll('.merge-field-pill');
        mergeFieldPills.forEach(pill => {
            const fieldValue = pill.getAttribute('data-field');
            if (fieldValue) {
                // Replace the pill with the actual merge field syntax
                const textNode = document.createTextNode(fieldValue);
                pill.parentNode.replaceChild(textNode, pill);
            }
        });
        
        // Also handle legacy merge-field class for backward compatibility
        const mergeFieldSpans = tempDiv.querySelectorAll('.merge-field');
        mergeFieldSpans.forEach(span => {
            const fieldValue = span.getAttribute('data-field');
            if (fieldValue) {
                // Replace the span with the actual merge field syntax
                const textNode = document.createTextNode(fieldValue);
                span.parentNode.replaceChild(textNode, span);
            }
        });
        
        return tempDiv.innerHTML;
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
        
        // Filter fields based on search term
        const filteredFields = this.mergeFields.filter(field => {
            if (!this.searchTerm) return true;
            return field.label.toLowerCase().includes(this.searchTerm) || 
                   field.value.toLowerCase().includes(this.searchTerm);
        });
        
        // Group filtered fields by type
        filteredFields.forEach(field => {
            if (!categories[field.type]) {
                categories[field.type] = {
                    type: field.type,
                    title: this.getCategoryTitle(field.type),
                    icon: this.getCategoryIcon(field.type),
                    fields: [],
                    isCollapsed: this.collapsedCategories.has(field.type),
                    chevronIcon: this.collapsedCategories.has(field.type) ? 'utility:chevronright' : 'utility:chevrondown'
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

    // Handle category collapse/expand
    handleCategoryToggle(event) {
        const categoryType = event.currentTarget.dataset.category;
        const newCollapsedCategories = new Set();
        
        // If the clicked category is currently collapsed, expand it and collapse all others
        if (this.collapsedCategories.has(categoryType)) {
            // Expand only this category, keep all others collapsed
            // Don't add this category to the collapsed set
        } else {
            // Collapse this category and keep all others collapsed
            newCollapsedCategories.add(categoryType);
        }
        
        // Add all other categories to collapsed set
        this.mergeFields.forEach(field => {
            if (field.type !== categoryType) {
                newCollapsedCategories.add(field.type);
            }
        });
        
        this.collapsedCategories = newCollapsedCategories;
    }

    // Check if a category is collapsed
    isCategoryCollapsed(categoryType) {
        return this.collapsedCategories.has(categoryType);
    }

    // Initialize all categories as collapsed
    initializeCollapsedCategories() {
        const allCategories = new Set();
        this.mergeFields.forEach(field => {
            allCategories.add(field.type);
        });
        this.collapsedCategories = allCategories;
    }
}

