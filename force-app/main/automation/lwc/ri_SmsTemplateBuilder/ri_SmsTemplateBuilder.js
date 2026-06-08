import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getMergeFields from '@salesforce/apex/RI_EmailTemplateBuilderController.getMergeFields';
import createSmsTemplate from '@salesforce/apex/RI_SmsTemplateBuilderController.createSmsTemplate';
import updateSmsTemplate from '@salesforce/apex/RI_SmsTemplateBuilderController.updateSmsTemplate';
import getSmsTemplateForEdit from '@salesforce/apex/RI_SmsTemplateBuilderController.getSmsTemplateForEdit';

export default class RiSmsTemplateBuilder extends LightningElement {
    @api recordId;
    @api recipientType;
    @api targetObjectType;
    @api lifecycleStage;
    // When set, the builder loads the existing SMS template's fields on connect and
    // routes Save to updateSmsTemplate instead of createSmsTemplate.
    @api editingTemplateId;

    @track templateName = '';
    @track templateDescription = '';
    @track smsContent = '';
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

    connectedCallback() {
        this.connected = true;
        this.loadMergeFields();
        this.setupKeyboardShortcuts();
        this.setupDragAndDropRestrictions();
        // If we were opened in edit mode, load the template's stored fields.
        if (this.editingTemplateId) {
            this._loadTemplateForEditing();
        }
    }

    get isEditMode() {
        return Boolean(this.editingTemplateId);
    }

    get builderHeading() {
        return this.isEditMode ? 'Edit SMS Template' : 'SMS Template Builder';
    }

    get saveButtonLabel() {
        return this.isEditMode ? 'Update Template' : 'Save Template';
    }

    async _loadTemplateForEditing() {
        try {
            this.isLoading = true;
            const data = await getSmsTemplateForEdit({ templateId: this.editingTemplateId });
            if (!data) return;
            this.templateName = data.templateName || '';
            this.smsContent = data.smsBody || '';
            // Write the loaded body into the contenteditable. Same pattern as the
            // email-side: defer one microtask so the editor element exists in DOM.
            Promise.resolve().then(() => {
                const editor = this.template.querySelector('.sms-editor');
                if (editor) {
                    editor.innerHTML = this.smsContent;
                }
            });
        } catch (error) {
            console.error('Error loading SMS template for editing:', error);
            const msg = (error && error.body && error.body.message) || 'Failed to load template';
            this.showToast('Error', msg, 'error');
        } finally {
            this.isLoading = false;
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
            // Only handle shortcuts when the SMS editor is focused
            const editor = this.template?.querySelector('.sms-editor');
            if (!editor || !editor.contains(document.activeElement)) {
                return;
            }

            if (event.ctrlKey || event.metaKey) {
                switch (event.key) {
                    case 'z':
                        event.preventDefault();
                        // Handle undo if needed
                        break;
                    case 'y':
                        event.preventDefault();
                        // Handle redo if needed
                        break;
                }
            }
        });
    }

    setupDragAndDropRestrictions() {
        // Prevent default drag and drop behavior on the document
        this.handleGlobalDragOver = (event) => {
            event.preventDefault();
        };
        
        this.handleGlobalDrop = (event) => {
            event.preventDefault();
        };
        
        document.addEventListener('dragover', this.handleGlobalDragOver);
        document.addEventListener('drop', this.handleGlobalDrop);
    }

    getMergeFieldRecipientType() {
        if (this.isUserRecipientType(this.recipientType)) {
            return 'User';
        }
        return 'Contact';
    }

    loadMergeFields() {
        this.isLoading = true;
        getMergeFields({
            recipientType: this.getMergeFieldRecipientType(),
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

    initializeCollapsedCategories() {
        // Initialize all categories as collapsed
        const allCategories = new Set();
        this.mergeFields.forEach(field => {
            allCategories.add(field.type);
        });
        this.collapsedCategories = allCategories;
    }

    handleTemplateNameChange(event) {
        this.templateName = event.target.value;
        // Clear validation error when user starts typing
        this.clearFieldErrorByDataId('template-name', 'template-name-error');
    }

    handleTemplateDescriptionChange(event) {
        this.templateDescription = event.target.value;
    }


    handleContentChange(event) {
        this.smsContent = event.target.textContent || event.target.innerText || '';
        // Clear validation error when user starts typing
        this.clearFieldErrorByDataId('sms-content', 'sms-content-error');
    }

    handleEditorMouseUp(event) {
        this.lastCursorPosition = event.target.selectionStart;
    }

    handleEditorKeyUp(event) {
        this.lastCursorPosition = event.target.selectionStart;
        this.updateSmsContent();
    }

    handleEditorFocus(event) {
        this.lastCursorPosition = event.target.selectionStart;
    }

    handleEditorBlur(event) {
        this.lastCursorPosition = event.target.selectionStart;
    }

    handleSearchChange(event) {
        this.searchTerm = event.target.value;
    }

    handleClearSearch() {
        this.searchTerm = '';
    }

    handleEditorTab() {
        this.activeTab = 'editor';
    }

    handlePreviewTab() {
        this.activeTab = 'preview';
    }

    get isEditorTabActive() {
        return this.activeTab === 'editor';
    }

    get isPreviewTabActive() {
        return this.activeTab === 'preview';
    }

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
        
        // Add recipient type category
        // SMS recipients are always contacts unless explicitly a User type
        if (this.isUserRecipientType(this.recipientType)) {
            allowedCategories.push('User');
        } else {
            allowedCategories.push('Contact');
        }

        return allowedCategories;
    }

    isUserRecipientType(recipientType) {
        if (!recipientType) {
            return false;
        }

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

    isContactRecipientType(recipientType) {
        if (!recipientType) {
            return false;
        }

        const contactRecipientTypes = [
            'Contact',
            'Primary Contact',
            'Insured',
            'Client',
            'Customer'
        ];

        return contactRecipientTypes.includes(recipientType);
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
        this.updateSmsContent();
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
        
        // Remove drag-over class from editor
        const editor = this.template.querySelector('.sms-editor');
        if (editor) {
            editor.classList.remove('drag-over');
        }
        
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
            const editor = this.template?.querySelector('.sms-editor');
            
            // Check if the drag is over the SMS editor or its container
            const isOverEditor = editor && (
                editor.contains(event.target) || 
                event.target === editor ||
                event.target.closest('.sms-editor') === editor ||
                event.target.closest('.sms-content-area')?.contains(editor)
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
            const editor = this.template?.querySelector('.sms-editor');
            
            // Only prevent if we're clearly outside the editor area
            // Check if the target is NOT in the editor or its parent containers
            const isOutsideEditor = !editor || (
                !editor.contains(event.target) && 
                event.target !== editor &&
                !event.target.closest('.sms-editor') &&
                !event.target.closest('.sms-content-area')
            );
            
            if (isOutsideEditor) {
                // Prevent drop outside the editor
                event.preventDefault();
                event.stopPropagation();
            }
        }
    }

    captureDropPosition(event) {
        const editor = this.template.querySelector('.sms-editor');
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
                    const offset = this.getTextOffsetAtPoint(textNode, x, y);
                    range = document.createRange();
                    range.setStart(textNode, offset);
                    range.collapse(true);
                }
            }
        }

        if (range) {
            this.dropPosition = range;
        }
    }

    findTextNodeAtPoint(container, x, y) {
        const walker = document.createTreeWalker(
            container,
            NodeFilter.SHOW_TEXT,
            null,
            false
        );

        let node;
        while (node = walker.nextNode()) {
            const rect = node.getBoundingClientRect();
            if (x >= rect.left && x <= rect.right && y >= rect.top && y <= rect.bottom) {
                return node;
            }
        }
        return null;
    }

    getTextOffsetAtPoint(textNode, x, y) {
        const range = document.createRange();
        const rect = textNode.getBoundingClientRect();
        
        // Simple approximation - could be improved
        const relativeX = x - rect.left;
        const charWidth = rect.width / textNode.textContent.length;
        return Math.floor(relativeX / charWidth);
    }

    insertMergeField(fieldData) {
        const editor = this.template.querySelector('.sms-editor');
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
        
        // Move cursor after the inserted pill
        range.setStartAfter(pillContainer);
        range.collapse(true);
        selection.removeAllRanges();
        selection.addRange(range);
        
        // Update the content
        this.updateSmsContent();
    }

    removeMergeField(pillContainer) {
        pillContainer.remove();
        this.updateSmsContent();
    }

    updateSmsContent() {
        const editor = this.template.querySelector('.sms-editor');
        if (!editor) return;
        
        try {
            // Extract text content from the editor, including merge field pills
            let content = '';
            const walker = document.createTreeWalker(
                editor,
                NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT,
                null,
                false
            );
            
            let node;
            while (node = walker.nextNode()) {
                if (node.nodeType === Node.TEXT_NODE) {
                    // Skip text nodes that are inside merge field pills
                    let parentElement = node.parentElement;
                    let shouldSkip = false;
                    
                    // Check if any parent element is a merge field pill
                    while (parentElement) {
                        if (parentElement.classList && 
                            (parentElement.classList.contains('merge-field-pill') || parentElement.classList.contains('merge-field'))) {
                            shouldSkip = true;
                            break;
                        }
                        parentElement = parentElement.parentElement;
                    }
                    
                    if (shouldSkip) {
                        console.log('Skipping text node inside merge field pill:', node.textContent);
                        continue; // Skip this text node
                    }
                    
                    console.log('Adding text node:', node.textContent);
                    content += node.textContent;
                } else if (node.nodeType === Node.ELEMENT_NODE && node.classList && node.classList.contains('merge-field-pill')) {
                    // Extract the merge field value from the pill's data attribute
                    const fieldValue = node.getAttribute('data-field');
                    if (fieldValue) {
                        console.log('Processing merge field pill with fieldValue:', fieldValue);
                        // Check if field value already contains merge field syntax
                        if (fieldValue.startsWith('{!') && fieldValue.endsWith('}')) {
                            // Already has merge field syntax, use as-is
                            content += fieldValue;
                        } else {
                            // Convert field value to proper merge field syntax {!Object.Field__c}
                            content += `{!${fieldValue}}`;
                        }
                    }
                }
            }
            
            this.smsContent = content;
            
            // Trigger input event to update the content
            const inputEvent = new Event('input', { bubbles: true });
            editor.dispatchEvent(inputEvent);
        } catch (error) {
            console.error('Error updating SMS content:', error);
            // Fallback to simple text content
            this.smsContent = editor.textContent || '';
        }
    }

    get characterCount() {
        return this.smsContent ? this.smsContent.length : 0;
    }

    get smsSegments() {
        // SMS segments calculation (160 characters per segment for standard SMS)
        const charCount = this.characterCount;
        if (charCount <= 160) return 1;
        if (charCount <= 320) return 2;
        if (charCount <= 480) return 3;
        return Math.ceil(charCount / 160);
    }

    get showCharacterWarning() {
        return this.characterCount > 160;
    }

    get characterWarningMessage() {
        if (this.characterCount > 160) {
            return `This message will be sent as ${this.smsSegments} SMS segments and may incur additional charges.`;
        }
        return '';
    }

    get previewSmsContent() {
        if (!this.smsContent) {
            return 'Your SMS message will appear here...';
        }
        return this.smsContent;
    }

    get isSaveDisabled() {
        return !this.templateName || !this.smsContent || this.isLoading;
    }

    async handleSaveTemplate() {
        // Validate form
        const validationResult = this.validateTemplate();
        if (!validationResult) {
            return;
        }

        this.isLoading = true;
        try {

            // Use 'Custom' as default if lifecycle stage is empty
            const folder = this.lifecycleStage || 'Custom';

            // Process the SMS content to convert merge field pills to proper syntax
            const processedSmsContent = this.getProcessedSmsContent();

            const isUpdate = this.isEditMode;
            const templateId = isUpdate
                ? await updateSmsTemplate({
                    templateId: this.editingTemplateId,
                    templateName: this.templateName,
                    smsBody: processedSmsContent,
                    folder: folder,
                    category: folder
                })
                : await createSmsTemplate({
                    templateName: this.templateName,
                    templateDescription: this.templateDescription,
                    smsBody: processedSmsContent,
                    folder: folder,
                    category: folder
                });

            // Same templaterefreshed event in both flows so existing parent
            // listeners keep working; isUpdate flag distinguishes them.
            this.dispatchEvent(new CustomEvent('templaterefreshed', {
                detail: {
                    templateId: templateId,
                    templateName: this.templateName,
                    body: processedSmsContent,
                    isUpdate
                }
            }));

        } catch (error) {
            console.error('Error saving SMS template:', error);
            const msg = (error && error.body && error.body.message) || error.message || 'Unknown error';
            this.showToast('Error', (this.isEditMode ? 'Failed to update SMS template: ' : 'Failed to create SMS template: ') + msg, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // AI Composer handlers
    handleOpenAIComposer() {
        const editor = this.template.querySelector('.sms-editor');
        const currentContent = editor ? editor.textContent : '';
        
        // Determine if we're in improve mode (if editor has content)
        this.aiImproveMode = currentContent && currentContent.trim() !== '';
        this.showAIComposer = true;
    }

    handleCloseAIComposer() {
        this.showAIComposer = false;
        this.aiImproveMode = false;
    }

    handleAIGenerate(event) {
        const { aiContent } = event.detail;
        
        // Set the SMS content in the editor
        const editor = this.template.querySelector('.sms-editor');
        if (editor && aiContent) {
            // Convert HTML line breaks to text for SMS
            const textContent = aiContent
                .replace(/<br\s*\/?>/gi, '\n')
                .replace(/<\/p>/gi, '\n')
                .replace(/<p[^>]*>/gi, '')
                .replace(/<[^>]+>/g, '')
                .trim();
            
            editor.textContent = textContent;
            this.smsContent = textContent;
            
            // Trigger input event to update character count
            const inputEvent = new Event('input', { bubbles: true });
            editor.dispatchEvent(inputEvent);
        }
        
        this.handleCloseAIComposer();
        this.showToast('Success', 'AI content applied to template', 'success');
    }

    get currentSmsDraft() {
        const editor = this.template.querySelector('.sms-editor');
        return editor ? editor.textContent : '';
    }

    getProcessedSmsContent() {
        // Get content directly from the editor to ensure we have the HTML structure with pills
        const editor = this.template.querySelector('.sms-editor');
        if (!editor) {
            return this.smsContent;
        }
        
        try {
            // Use a safer approach to avoid weak map issues
            let content = '';
            const walker = document.createTreeWalker(
                editor,
                NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT,
                null,
                false
            );
            
            let node;
            while (node = walker.nextNode()) {
                if (node.nodeType === Node.TEXT_NODE) {
                    // Skip text nodes that are inside merge field pills
                    let parentElement = node.parentElement;
                    let shouldSkip = false;
                    
                    // Check if any parent element is a merge field pill
                    while (parentElement) {
                        if (parentElement.classList && 
                            (parentElement.classList.contains('merge-field-pill') || parentElement.classList.contains('merge-field'))) {
                            shouldSkip = true;
                            break;
                        }
                        parentElement = parentElement.parentElement;
                    }
                    
                    if (shouldSkip) {
                        console.log('Skipping text node inside merge field pill:', node.textContent);
                        continue; // Skip this text node
                    }
                    
                    console.log('Adding text node:', node.textContent);
                    content += node.textContent;
                } else if (node.nodeType === Node.ELEMENT_NODE) {
                    if (node.classList && (node.classList.contains('merge-field-pill') || node.classList.contains('merge-field'))) {
                        // Extract the merge field value from the pill's data attribute
                        const fieldValue = node.getAttribute('data-field');
                        if (fieldValue) {
                            console.log('Processing merge field pill with fieldValue:', fieldValue);
                            // Field value already contains merge field syntax [!Object.Field__c]
                            // No need to wrap it, use as-is
                            content += fieldValue;
                        }
                    }
                }
            }
            
            return content;
        } catch (error) {
            console.error('Error processing SMS content:', error);
            // Fallback to simple text content
            return editor.textContent || this.smsContent;
        }
    }

    validateTemplate() {
        let isValid = true;
        
        // Validate template name
        if (!this.templateName || !this.templateName.trim()) {
            this.setFieldErrorByDataId('template-name', 'template-name-error', 'Template name is required');
            isValid = false;
        } else {
            this.clearFieldErrorByDataId('template-name', 'template-name-error');
        }
        
        // Validate SMS content
        if (!this.smsContent || !this.smsContent.trim()) {
            this.setFieldErrorByDataId('sms-content', 'sms-content-error', 'SMS content is required');
            isValid = false;
        } else {
            this.clearFieldErrorByDataId('sms-content', 'sms-content-error');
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

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(evt);
    }
}