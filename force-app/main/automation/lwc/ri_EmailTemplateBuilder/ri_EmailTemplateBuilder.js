import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMergeFields from '@salesforce/apex/RI_EmailTemplateBuilderController.getMergeFields';
import createEmailTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.createEmailTemplate';
import updateEmailTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.updateEmailTemplate';
import getEmailTemplateById from '@salesforce/apex/RI_EmailTemplateBuilderController.getEmailTemplateById';
import mergeTemplate from '@salesforce/apex/RI_EmailTemplateBuilderController.mergeTemplate';

export default class RiEmailTemplateBuilder extends LightningElement {
    @api recordId;
    @api recipientType;
    @api targetObjectType;
    @api lifecycleStage;
    // When set, the builder loads the existing template's fields on connect and
    // routes Save to updateEmailTemplate instead of createEmailTemplate.
    @api editingTemplateId;
    
    set recipientType(value) {
        this._recipientType = value;
        if (this.connected) {
            this.loadMergeFields();
        }
    }
    
    get recipientType() {
        return this._recipientType || 'User';
    }
    
    set targetObjectType(value) {
        this._targetObjectType = value;
        if (this.connected) {
            this.loadMergeFields();
        }
    }
    
    get targetObjectType() {
        return this._targetObjectType || 'VRNA__Policy__c';
    }
    
    @track templateName = '';
    @track templateDescription = '';
    @track emailSubject = '';
    @track emailContent = '';
    @track useRenegadeHeaderFooter = false;
    @track connected = false;
    @track mergeFields = [];
    @track isLoading = false;
    @track activeTab = 'editor';
    @track collapsedCategories = new Set(); // Track which categories are collapsed
    @track isDraggingMergeField = false; // Track if we're currently dragging a merge field
    @track searchTerm = ''; // Track search term for merge fields
    dropPosition = null; // Store the drop position for merge field insertion
    lastCursorPosition = null; // Store the last cursor position in the editor
    
    // AI Composer state
    @track showAIComposer = false;
    @track aiImproveMode = false;
    
    // HTML Import Modal state
    @track showHtmlImportModal = false;
    @track htmlImportValue = '';

    // _savedLinkRange remembers the editor
    // selection at the moment the user clicked the Link button, so we can restore
    // it after the modal closes and insert the <a> at the right cursor position.
    @track showLinkModal = false;
    @track linkUrl = '';
    @track linkText = '';
    _savedLinkRange = null;

    // Insert Field popover state for the subject input.
    @track showSubjectFieldPicker = false;
    @track subjectFieldSearchTerm = '';
    _subjectCursorPosition = 0;
    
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
        this.connected = true;
        console.log('EmailTemplateBuilder connected - lifecycleStage:', this.lifecycleStage);
        console.log('EmailTemplateBuilder connected - recipientType:', this.recipientType);
        console.log('EmailTemplateBuilder connected - targetObjectType:', this.targetObjectType);
        this.loadMergeFields();
        this.setupKeyboardShortcuts();
        this.setupDragAndDropRestrictions();
        // Outside-click close for the subject's "Insert Field" picker. Uses
        // composedPath() to penetrate the LWC shadow boundary.
        this._documentMousedownHandler = this._handleDocumentMousedownForSubject.bind(this);
        document.addEventListener('mousedown', this._documentMousedownHandler);

        // If we were opened in edit mode, load the template's stored fields. Merge
        // tokens stay as plain `{!Object.Field}` text in the editor (no pillification
        // on load yet — deferred). Admins can still see / edit / delete them.
        if (this.editingTemplateId) {
            this._loadTemplateForEditing();
        }

        // Initialize editor state and preview after component is rendered
        setTimeout(() => {
            this.updateEditorState();
            this.updatePreview();
        }, 100);
    }

    get isEditMode() {
        return Boolean(this.editingTemplateId);
    }

    get builderHeading() {
        return this.isEditMode ? 'Edit Email Template' : 'Email Template Builder';
    }

    get saveButtonLabel() {
        return this.isEditMode ? 'Update Template' : 'Save Template';
    }

    async _loadTemplateForEditing() {
        try {
            this.isLoading = true;
            const data = await getEmailTemplateById({ templateId: this.editingTemplateId });
            if (!data) return;
            this.templateName = data.templateName || '';
            this.templateDescription = data.templateDescription || '';
            this.emailSubject = data.emailSubject || '';
            this.emailContent = data.emailContent || '';
            this.useRenegadeHeaderFooter = data.useHeaderFooter === true;
            // Wait for the rich-text-editor element to exist, then write the body
            // contents into it. innerHTML is the canonical input for the
            // contenteditable RTE (matches the AI Compose / HTML Import paths).
            Promise.resolve().then(() => {
                const editor = this.template.querySelector('.rich-text-editor');
                if (editor) {
                    editor.innerHTML = this.emailContent;
                }
                this.updatePreview();
            });
        } catch (error) {
            console.error('Error loading template for editing:', error);
            const msg = (error && error.body && error.body.message) || 'Failed to load template';
            this.showToast('Error', msg, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    disconnectedCallback() {
        if (this._documentMousedownHandler) {
            document.removeEventListener('mousedown', this._documentMousedownHandler);
            this._documentMousedownHandler = null;
        }
    }

    renderedCallback() {
        // Ensure preview is updated on render
        if (this.emailContent) {
            this.updatePreview();
        }
    }

    disconnectedCallback() {
        this.connected = false;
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
        // Clear validation error when user starts typing
        this.clearFieldErrorByDataId('template-name', 'template-name-error');
    }

    handleTemplateDescriptionChange(event) {
        this.templateDescription = event.target.value;
    }

    handleUseRenegadeHeaderFooterChange(event) {
        this.useRenegadeHeaderFooter = event.target.checked;
        // Update preview when checkbox changes
        this.updatePreview();
    }

    handleEmailSubjectChange(event) {
        this.emailSubject = event.target.value;
        // Track cursor for the Insert Merge Field button — capturing it on click is
        // unreliable because some browsers reset selectionStart on blur.
        if (event.target.selectionStart != null) {
            this._subjectCursorPosition = event.target.selectionStart;
        }
        // Clear validation error when user starts typing
        this.clearFieldErrorByDataId('email-subject', 'email-subject-error');
    }

    // Fired on every click / keyup / select inside the subject input so the saved
    // cursor position always reflects where the caret is. Without this, clicking the
    // Insert Merge Field button blurs the input and `selectionStart` returns 0 in
    // some browsers — the token would land at the start instead of where the user
    // had placed the caret.
    handleSubjectCursorMove(event) {
        if (event.target.selectionStart != null) {
            this._subjectCursorPosition = event.target.selectionStart;
        }
    }

    // Inserts a merge token like `{!Account.Name}` into the subject input at the
    // saved cursor position. Runtime RI_FieldMerger resolves it on send, matching
    // how body merge fields work (which the editor stores as data-field on a pill
    // and serializes to the same token in getProcessedEmailContent).

    handleSubjectInsertFieldClick(event) {
        event.preventDefault();
        // Cursor position is already kept up-to-date by handleSubjectCursorMove /
        // handleEmailSubjectChange. If the user never interacted with the input,
        // _subjectCursorPosition stays 0 — fine for new templates where the subject
        // is empty anyway.
        this.showSubjectFieldPicker = !this.showSubjectFieldPicker;
        if (!this.showSubjectFieldPicker) {
            this.subjectFieldSearchTerm = '';
        }
    }

    handleSubjectFieldSearchChange(event) {
        // Preserve the user's case in state so the input doesn't visibly rewrite
        // their keystrokes (typing "Acc" should display "Acc", not "acc"). The
        // getter lowercases for comparison only.
        this.subjectFieldSearchTerm = event.target.value || '';
    }

    // Mousedown anywhere inside the picker (search input, options, padding) must
    // NOT reach the document-level outside-click handler. lightning-input lives in
    // its own shadow root, so composedPath() retargeting was sometimes failing to
    // include the .subject-field-picker host — relying on a check there closed the
    // picker on first click in the search input. Stopping propagation at the
    // picker boundary is more reliable than path inspection.
    handleSubjectPickerMousedown(event) {
        event.stopPropagation();
    }

    // onmousedown (not onclick) so the field-pick fires before the document
    // mousedown listener closes the picker.
    handleSubjectFieldSelect(event) {
        event.preventDefault();
        const token = event.currentTarget.dataset.value;
        if (!token) return;
        const current = this.emailSubject || '';
        const pos = Math.min(this._subjectCursorPosition, current.length);
        const next = current.substring(0, pos) + token + current.substring(pos);
        this.emailSubject = next;
        this.showSubjectFieldPicker = false;
        this.subjectFieldSearchTerm = '';
        // Restore focus + cursor position to just after the inserted token.
        // Defer via Promise to let the LWC re-render apply the new value first.
        const newCursor = pos + token.length;
        Promise.resolve().then(() => {
            const input = this.template.querySelector('#email-subject');
            if (input) {
                input.focus();
                try {
                    input.setSelectionRange(newCursor, newCursor);
                } catch (e) {
                    // setSelectionRange throws on some input types if value isn't a string yet
                }
            }
        });
    }

    get subjectFieldOptions() {
        const term = (this.subjectFieldSearchTerm || '').trim().toLowerCase();
        if (!term) return this.mergeFields;
        return (this.mergeFields || []).filter(f => {
            if (!f) return false;
            const label = (f.label || '').toLowerCase();
            const value = (f.value || '').toLowerCase();
            return label.includes(term) || value.includes(term);
        });
    }

    get hasSubjectFieldMatches() {
        return this.subjectFieldOptions.length > 0;
    }

    _handleDocumentMousedownForSubject(event) {
        if (!this.showSubjectFieldPicker) return;
        const path = typeof event.composedPath === 'function' ? event.composedPath() : [];
        const clickedInsidePicker = path.some(el =>
            el && el.classList && (
                el.classList.contains('subject-field-picker') ||
                el.classList.contains('subject-insert-field-btn')
            )
        );
        if (clickedInsidePicker) return;
        this.showSubjectFieldPicker = false;
        this.subjectFieldSearchTerm = '';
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
        // Clear validation error when user starts typing
        this.clearFieldErrorByDataId('email-content', 'email-content-error');
        // Update preview in real-time
        this.updatePreview();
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

    async handleSaveTemplate() {
        const validationResult = this.validateTemplate();

        if (!validationResult) {
            return;
        }

        this.isLoading = true;

        // Get the processed email content (with merge field syntax)
        const processedContent = this.getProcessedEmailContent();
        const isUpdate = this.isEditMode;
        const savePromise = isUpdate
            ? updateEmailTemplate({
                templateId: this.editingTemplateId,
                templateName: this.templateName || '',
                templateDescription: this.templateDescription || '',
                emailContent: processedContent || '',
                emailSubject: this.emailSubject || '',
                useHeaderFooter: this.useRenegadeHeaderFooter
            })
            : createEmailTemplate({
                templateName: this.templateName || '',
                templateDescription: this.templateDescription || '',
                emailContent: processedContent || '',
                emailSubject: this.emailSubject || '',
                recipientType: this.recipientType || 'Contact',
                targetObjectType: this.targetObjectType || 'VRNA__Policy__c',
                lifecycleStage: this.lifecycleStage || '',
                useHeaderFooter: this.useRenegadeHeaderFooter
            });

        savePromise
        .then(result => {
            try {
                // Emit the same templatecreated event in both flows so existing parent
                // listeners keep working; isUpdate flag distinguishes them for callers
                // that care.
                const templateCreatedEvent = new CustomEvent('templatecreated', {
                    detail: {
                        templateId: result,
                        templateName: this.templateName,
                        isUpdate
                    },
                    bubbles: true,
                    composed: true
                });
                this.dispatchEvent(templateCreatedEvent);

                if (!isUpdate) {
                    this.resetForm();
                }
                this.isLoading = false;
            } catch (error) {
                console.error('Error in success callback:', error);
                this.isLoading = false;
            }
        })
        .catch(error => {
            console.error('Error saving email template:', error);
            const msg = (error && error.body && error.body.message) || error;
            this.showToast('Error', (isUpdate ? 'Failed to update email template: ' : 'Failed to create email template: ') + msg, 'error');
            this.isLoading = false;
        });
    }

    validateTemplate() {
        let isValid = true;
        
        // Clear previous validation errors
        this.clearValidationErrors();
        
        // Validate template name
        if (!this.templateName || !this.templateName.trim()) {
            this.setFieldErrorByDataId('template-name', 'template-name-error', 'Template name is required');
            isValid = false;
        } else {
            this.clearFieldErrorByDataId('template-name', 'template-name-error');
        }
        
        // Validate email subject (required)
        if (!this.emailSubject || !this.emailSubject.trim()) {
            this.setFieldErrorByDataId('email-subject', 'email-subject-error', 'Email subject is required');
            isValid = false;
        } else {
            this.clearFieldErrorByDataId('email-subject', 'email-subject-error');
        }
        
        // Validate email content
        if (!this.emailContent || !this.emailContent.trim()) {
            this.setFieldErrorByDataId('email-content', 'email-content-error', 'Email content is required');
            isValid = false;
        } else {
            this.clearFieldErrorByDataId('email-content', 'email-content-error');
        }
        
        return isValid;
    }

    setFieldErrorByDataId(fieldDataId, errorDataId, message) {
        const field = this.template.querySelector(`[data-id="${fieldDataId}"]`);
        const errorDiv = this.template.querySelector(`[data-id="${errorDataId}"]`);
        
        if (field) {
            field.classList.add('slds-has-error');
        }
        
        if (errorDiv) {
            errorDiv.textContent = message;
            errorDiv.classList.add('slds-text-color_error');
        }
    }

    clearFieldErrorByDataId(fieldDataId, errorDataId) {
        const field = this.template.querySelector(`[data-id="${fieldDataId}"]`);
        const errorDiv = this.template.querySelector(`[data-id="${errorDataId}"]`);
        
        if (field) {
            field.classList.remove('slds-has-error');
        }
        
        if (errorDiv) {
            errorDiv.textContent = '';
            errorDiv.classList.remove('slds-text-color_error');
        }
    }

    setFieldError(field, message) {
        if (field) {
            field.setAttribute('data-error', 'true');
            field.setAttribute('data-error-message', message);
            field.classList.add('slds-has-error');
            
            // Find the form element container (slds-form-element)
            let formElement = field.closest('.slds-form-element');
            
            if (!formElement) {
                formElement = field.parentNode;
            }
            
            // Add error message element if it doesn't exist
            let errorElement = formElement.querySelector('.slds-form-element__help');
            
            if (!errorElement) {
                errorElement = document.createElement('div');
                errorElement.className = 'slds-form-element__help';
                formElement.appendChild(errorElement);
            }
            errorElement.textContent = message;
        }
    }

    clearFieldError(field) {
        if (field) {
            field.removeAttribute('data-error');
            field.removeAttribute('data-error-message');
            field.classList.remove('slds-has-error');
            
            // Find the form element container (slds-form-element)
            let formElement = field.closest('.slds-form-element');
            if (!formElement) {
                formElement = field.parentNode;
            }
            
            // Remove error message element
            const errorElement = formElement.querySelector('.slds-form-element__help');
            if (errorElement) {
                errorElement.remove();
            }
        }
    }

    clearValidationErrors() {
        this.clearFieldErrorByDataId('template-name', 'template-name-error');
        this.clearFieldErrorByDataId('email-subject', 'email-subject-error');
        this.clearFieldErrorByDataId('email-content', 'email-content-error');
    }

    resetForm() {
        this.templateName = '';
        this.templateDescription = '';
        this.emailContent = '';
        this.emailSubject = '';
        
        // Clear the rich text editor
        const editor = this.template.querySelector('.rich-text-editor');
        if (editor) {
            editor.innerHTML = '';
        }
        
        // Clear the preview
        const previewContainer = this.template.querySelector('.preview-content');
        if (previewContainer) {
            previewContainer.innerHTML = '';
        }
        
        // Clear any validation errors
        this.clearValidationErrors();
        
        this.activeTab = 'editor';
    }

    // AI Composer handlers
    handleOpenAIComposer() {
        const editor = this.template.querySelector('.rich-text-editor');
        const currentContent = editor ? editor.innerHTML : '';
        
        // Determine if we're in improve mode (if editor has content)
        this.aiImproveMode = currentContent && currentContent.trim() !== '';
        this.showAIComposer = true;
    }

    handleCloseAIComposer() {
        this.showAIComposer = false;
        this.aiImproveMode = false;
    }

    handleAIGenerate(event) {
        const { aiContent, subject } = event.detail;
        
        // Always set the subject when AI generates it
        if (subject) {
            this.emailSubject = subject;
        }
        
        // Set the email content in the rich text editor
        const editor = this.template.querySelector('.rich-text-editor');
        if (editor && aiContent) {
            editor.innerHTML = aiContent;
            this.emailContent = aiContent;
            this.updateEditorState();
        }
        
        this.handleCloseAIComposer();
        this.showToast('Success', 'AI content applied to template', 'success');
    }

    // HTML Import Modal handlers
    handleOpenHtmlImport() {
        this.htmlImportValue = '';
        this.showHtmlImportModal = true;
    }

    handleCloseHtmlImport() {
        this.showHtmlImportModal = false;
        this.htmlImportValue = '';
    }

    handleHtmlImportChange(event) {
        this.htmlImportValue = event.target.value;
    }

    handleImportHtml() {
        if (!this.htmlImportValue || this.htmlImportValue.trim() === '') {
            this.showToast('Warning', 'Please paste HTML content to import', 'warning');
            return;
        }

        try {
            // Check if this is a complete HTML document (has <html>, <head>, <body> tags)
            const isCompleteHtmlDoc = this.htmlImportValue.toLowerCase().includes('<html') && 
                                      this.htmlImportValue.toLowerCase().includes('<body');
            
            if (isCompleteHtmlDoc) {
                // Automatically uncheck the checkbox since this HTML already has its own structure
                this.useRenegadeHeaderFooter = false;
                this.showToast('Info', 'Detected complete HTML document - "Use Renegade Header/Footer" has been unchecked', 'info');
            }
            
            // Set the HTML content in the rich text editor
            const editor = this.template.querySelector('.rich-text-editor');
            if (editor) {
                editor.innerHTML = this.htmlImportValue;
                this.emailContent = this.htmlImportValue;
                this.updateEditorState();
            }
            
            this.handleCloseHtmlImport();
            this.showToast('Success', 'HTML imported successfully into the editor', 'success');
        } catch (error) {
            console.error('Error importing HTML:', error);
            this.showToast('Error', 'Failed to import HTML: ' + error.message, 'error');
        }
    }

    get currentEmailDraft() {
        const editor = this.template.querySelector('.rich-text-editor');
        return editor ? editor.innerHTML : '';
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

    handleEditorClick(event) {
        // Store the current cursor position when user clicks in the editor
        const selection = window.getSelection();
        if (selection.rangeCount > 0) {
            this.lastCursorPosition = selection.getRangeAt(0).cloneRange();
        }
    }

    handleEditorKeyUp(event) {
        // Store the current cursor position when user types in the editor
        const selection = window.getSelection();
        if (selection.rangeCount > 0) {
            this.lastCursorPosition = selection.getRangeAt(0).cloneRange();
        }
    }

    handleDrop(event) {
        event.preventDefault();
        event.currentTarget.classList.remove('drag-over');
        
        const fieldData = JSON.parse(event.dataTransfer.getData('text/plain'));
        
        // Try to capture the drop position, but fall back to last cursor position
        this.captureDropPosition(event);
        
        // If we couldn't capture the drop position, use the last cursor position
        if (!this.dropPosition && this.lastCursorPosition) {
            this.dropPosition = this.lastCursorPosition.cloneRange();
        }
        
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

    captureDropPosition(event) {
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;

        // Get the drop coordinates
        const x = event.clientX;
        const y = event.clientY;

        // Try multiple methods to get the cursor position
        let range = null;

        // Method 1: Use caretRangeFromPoint (WebKit browsers)
        if (document.caretRangeFromPoint) {
            try {
                range = document.caretRangeFromPoint(x, y);
                if (range && !editor.contains(range.commonAncestorContainer)) {
                    range = null;
                }
            } catch (e) {
                range = null;
            }
        }

        // Method 2: Use caretPositionFromPoint (Firefox)
        if (!range && document.caretPositionFromPoint) {
            try {
                const caretPos = document.caretPositionFromPoint(x, y);
                if (caretPos && caretPos.offsetNode) {
                    range = document.createRange();
                    range.setStart(caretPos.offsetNode, caretPos.offset);
                    range.collapse(true);
                    if (!editor.contains(range.commonAncestorContainer)) {
                        range = null;
                    }
                }
            } catch (e) {
                range = null;
            }
        }

        // Method 3: Manual calculation using elementFromPoint
        if (!range) {
            const elementAtPoint = document.elementFromPoint(x, y);
            if (elementAtPoint && editor.contains(elementAtPoint)) {
                // Find the text node at the drop position
                const textNode = this.findTextNodeAtPoint(editor, x, y);
                if (textNode) {
                    range = document.createRange();
                    range.setStart(textNode.node, textNode.offset);
                    range.collapse(true);
                }
            }
        }

        // Store the range if we found a valid position
        if (range) {
            this.dropPosition = range;
        } else {
        }
    }

    findTextNodeAtPoint(element, x, y) {
        const walker = document.createTreeWalker(
            element,
            NodeFilter.SHOW_TEXT,
            null,
            false
        );

        let closestNode = null;
        let closestDistance = Infinity;
        let closestOffset = 0;

        let node;
        while (node = walker.nextNode()) {
            const range = document.createRange();
            range.selectNodeContents(node);
            const rect = range.getBoundingClientRect();
            
            // Check if the point is within this text node's bounds
            if (y >= rect.top && y <= rect.bottom && x >= rect.left && x <= rect.right) {
                // Calculate the character offset within the text node
                const text = node.textContent;
                if (text.length > 0) {
                    const charWidth = rect.width / text.length;
                    const offset = Math.round((x - rect.left) / charWidth);
                    return { node, offset: Math.min(Math.max(offset, 0), text.length) };
                }
            }
            
            // If not within bounds, calculate distance to find the closest node
            const centerX = rect.left + rect.width / 2;
            const centerY = rect.top + rect.height / 2;
            const distance = Math.sqrt(Math.pow(x - centerX, 2) + Math.pow(y - centerY, 2));
            
            if (distance < closestDistance) {
                closestDistance = distance;
                closestNode = node;
                // Calculate offset based on which side of the node the point is on
                if (x < rect.left) {
                    closestOffset = 0;
                } else if (x > rect.right) {
                    closestOffset = node.textContent.length;
                } else {
                    const charWidth = rect.width / node.textContent.length;
                    closestOffset = Math.round((x - rect.left) / charWidth);
                }
            }
        }

        if (closestNode) {
            return { node: closestNode, offset: Math.min(Math.max(closestOffset, 0), closestNode.textContent.length) };
        }
        
        return null;
    }

    insertMergeField(fieldData) {
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;

        // Ensure the editor is focused
        editor.focus();

        const selection = window.getSelection();
        let range;
        
        // Use the captured drop position if available
        if (this.dropPosition) {
            range = this.dropPosition;
            selection.removeAllRanges();
            selection.addRange(range);
            this.dropPosition = null; // Clear after use
        } else if (selection.rangeCount > 0) {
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


    // Fires on mousedown — BEFORE the button steals focus from the editor. By
    // calling preventDefault we keep the caret in the editor; document.execCommand
    // then drops a placeholder marker AT the native cursor position. No Range or
    // Selection cloning involved — the marker is a real DOM node we can find by id
    // at insert time, immune to focus changes and shadow-DOM retargeting.
    handleLinkMouseDown(event) {
        event.preventDefault();
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor) return;
        // Clean up any stale marker from a previous cancelled flow.
        const stale = editor.querySelector('#link-insert-marker');
        if (stale) stale.remove();
        // If editor doesn't currently have focus, fall back to appending the marker
        // at the end (user never clicked into the editor).
        const active = this.template.activeElement || document.activeElement;
        const editorHasFocus = active === editor;
        if (editorHasFocus) {
            // Insert marker at native cursor position. execCommand respects the
            // current selection; preventDefault above kept the editor focused.
            document.execCommand(
                'insertHTML',
                false,
                '<span id="link-insert-marker" data-link-marker="true" style="display:none"></span>'
            );
        } else {
            const marker = document.createElement('span');
            marker.id = 'link-insert-marker';
            marker.setAttribute('data-link-marker', 'true');
            marker.style.display = 'none';
            editor.appendChild(marker);
        }
        // Pre-fill Display Text with selected text if any was present at click time.
        const sel = window.getSelection();
        let preselected = '';
        if (sel && sel.rangeCount > 0) {
            const range = sel.getRangeAt(0);
            if (editor.contains(range.commonAncestorContainer)) {
                preselected = range.toString();
            }
        }
        this.linkUrl = '';
        this.linkText = preselected;
    }

    handleLinkClick() {
        // mousedown already dropped the marker; this just opens the modal.
        const editor = this.template.querySelector('.rich-text-editor');
        if (!editor || !editor.querySelector('#link-insert-marker')) {
            // Defensive: if mousedown was skipped for some reason, place marker now.
            const marker = document.createElement('span');
            marker.id = 'link-insert-marker';
            marker.setAttribute('data-link-marker', 'true');
            marker.style.display = 'none';
            if (editor) editor.appendChild(marker);
        }
        this.showLinkModal = true;
    }

    handleLinkUrlChange(event) {
        this.linkUrl = event.target.value || '';
    }

    handleLinkTextChange(event) {
        this.linkText = event.target.value || '';
    }

    get isLinkInsertDisabled() {
        return !this.linkUrl || !this.linkUrl.trim();
    }

    handleLinkCancel() {
        // Strip any leftover marker (success path already removed it via replaceChild).
        const editor = this.template.querySelector('.rich-text-editor');
        if (editor) {
            const marker = editor.querySelector('#link-insert-marker');
            if (marker) marker.remove();
        }
        this.showLinkModal = false;
        this.linkUrl = '';
        this.linkText = '';
        this._savedLinkRange = null;
    }

    handleLinkInsert() {
        if (this.isLinkInsertDisabled) return;
        const editor = this.template.querySelector('.rich-text-editor');
        const marker = editor && editor.querySelector('#link-insert-marker');
        if (!editor || !marker) {
            this.handleLinkCancel();
            return;
        }

        const a = document.createElement('a');
        a.href = this.linkUrl.trim();
        a.textContent = (this.linkText && this.linkText.trim()) || this.linkUrl.trim();
        a.target = '_blank';
        a.rel = 'noopener noreferrer';

        // Replace the placeholder marker with the real anchor. Single DOM op,
        // no Selection/Range/focus interaction.
        marker.parentNode.replaceChild(a, marker);

        this.emailContent = editor.innerHTML;
        this.updatePreview();
        this.handleLinkCancel();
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
            
            // Use the mergeTemplate method to get the final HTML with optional wrapper
            mergeTemplate({ 
                body: processedContent, 
                subject: this.emailSubject || 'Email Subject',
                useHeaderFooter: this.useRenegadeHeaderFooter
            })
            .then(result => {
                previewContainer.innerHTML = result;
            })
            .catch(error => {
                console.error('Error merging template:', error);
                // Fallback to showing the processed content directly
                previewContainer.innerHTML = processedContent;
            });
        }
    }

    async getPreviewHtmlContent() {
        // Get the processed email content (with merge field syntax)
        const processedContent = this.getProcessedEmailContent();
        
        try {
            // Use the mergeTemplate method to get the final HTML
            const result = await mergeTemplate({ 
                body: processedContent, 
                subject: this.emailSubject || 'Email Subject',
                useHeaderFooter: this.useRenegadeHeaderFooter
            });
            return result;
        } catch (error) {
            console.error('Error getting preview HTML:', error);
            // Fallback to processed content if mergeTemplate fails
            return processedContent;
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

    // Alignment state getters
    get isLeftAligned() {
        return this.editorState.alignment === 'left';
    }

    get isCenterAligned() {
        return this.editorState.alignment === 'center';
    }

    get isRightAligned() {
        return this.editorState.alignment === 'right';
    }

    get isJustifyAligned() {
        return this.editorState.alignment === 'justify';
    }

    // Disabled state getters
    get isUndoDisabled() {
        return !this.editorState.canUndo;
    }

    get isRedoDisabled() {
        return !this.editorState.canRedo;
    }

    // Getter for categorized merge fields
    get categorizedMergeFields() {
        const categories = {};
        
        // Define which categories to show based on object type and recipient type
        const allowedCategories = this.getAllowedCategories();
        
        // Filter fields based on search term and allowed categories
        const filteredFields = this.mergeFields.filter(field => {
            // Only include fields from allowed categories
            if (!allowedCategories.includes(field.type)) {
                return false;
            }
            
            // Filter by search term if provided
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

    getAllowedCategories() {
        const allowedCategories = ['System']; // System fields are always shown
        
        // Add categories based on target object type
        if (
            this.targetObjectType === 'VRNA__Policy__c' ||
            this.targetObjectType === 'Policy' ||
            this.targetObjectType === 'VRNA__Change_Request_Endorsement__c'
        ) {
            allowedCategories.push('Account', 'VRNA__Policy__c');
        } else if (this.targetObjectType === 'Account') {
            allowedCategories.push('Account');
        }
        
        // Add categories based on recipient type
        if (this.isUserRecipientType(this.recipientType)) {
            allowedCategories.push('User');
        } else if (this.isContactRecipientType(this.recipientType)) {
            allowedCategories.push('Contact');
        }
        return allowedCategories;
    }

    // Method to refresh merge fields when object type or recipient type changes
    refreshMergeFieldsForContext() {
        // Clear search term to show all relevant fields
        this.searchTerm = '';
        
        // Re-initialize collapsed categories for the new context
        this.initializeCollapsedCategories();
        
        // Force re-render of the categorized merge fields
        this.template.querySelector('.merge-fields-container')?.dispatchEvent(new CustomEvent('refresh'));
    }

    getCategoryTitle(type) {
        const titles = {
            'User': 'Recipient',
            'Contact': 'Recipient',
            'VRNA__Policy__c': 'Policy',
            'Account': 'Account',
            'System': 'System'
        };
        return titles[type] || type;
    }

    getCategoryIcon(type) {
        const icons = {
            'User': 'utility:user',
            'Contact': 'utility:contact',
            'VRNA__Policy__c': 'utility:policy',
            'Account': 'utility:account',
            'System': 'utility:settings'
        };
        return icons[type] || 'utility:unknown';
    }

    getCategoryOrder(type) {
        const order = {
            'User': 1,
            'Contact': 2,
            'VRNA__Policy__c': 3,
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

    /**
     * Determines if a recipient type should use User fields
     * @param {string} recipientType The recipient type value
     * @returns {boolean} True if it should use User fields
     */
    isUserRecipientType(recipientType) {
        if (!recipientType) {
            return false;
        }
        
        // User-related recipient types (these are typically internal users/staff)
        const userRecipientTypes = [
            'User',
            'Primary Producer',
            'Account Manager', 
            'Owner',
            'Producer',
            'Sub-Producer',
            'Customer Service Representative',
            'CSR'
        ];
        
        return userRecipientTypes.includes(recipientType);
    }

    /**
     * Determines if a recipient type should use Contact fields
     * @param {string} recipientType The recipient type value
     * @returns {boolean} True if it should use Contact fields
     */
    isContactRecipientType(recipientType) {
        if (!recipientType) {
            return false;
        }
        
        // Contact-related recipient types (these are typically external contacts/clients)
        const contactRecipientTypes = [
            'Contact',
            'Primary Contact',
            'Insured',
            'Client',
            'Customer'
        ];
        
        return contactRecipientTypes.includes(recipientType);
    }
}

