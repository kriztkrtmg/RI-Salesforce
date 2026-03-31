/**
 * Merge Field Pill Service — encapsulates DOM creation and cleanup
 * for merge field pill elements in contenteditable areas.
 *
 * All pill DOM manipulation is centralized here to prevent memory leaks
 * and ensure consistent pill behavior across SMS and Email template builders.
 */

// WeakMap to track listeners per pill for cleanup
const pillListeners = new WeakMap();

/**
 * Creates a merge field pill element with proper styling, event listeners, and data attributes.
 * @param {Object} fieldData - The merge field data {label, value}
 * @param {Function} onRemove - Callback invoked when the pill is removed (receives pillElement)
 * @returns {HTMLElement} The pill container element
 */
export function createPill(fieldData, onRemove) {
    const pillContainer = document.createElement('span');
    pillContainer.className = 'merge-field-pill';
    Object.assign(pillContainer.style, {
        display: 'inline-flex',
        alignItems: 'center',
        backgroundColor: '#e8f4fd',
        padding: '2px 4px',
        borderRadius: '12px',
        border: '1px solid #1589ee',
        fontWeight: 'bold',
        cursor: 'default',
        userSelect: 'none',
        margin: '0 2px',
        fontSize: '0.875rem',
        fontFamily: 'Salesforce Sans, Arial, sans-serif'
    });
    pillContainer.setAttribute('data-field', fieldData.value);
    pillContainer.setAttribute('data-label', fieldData.label);
    pillContainer.setAttribute('contenteditable', 'false');
    pillContainer.setAttribute('spellcheck', 'false');

    // Create label text
    const labelSpan = document.createElement('span');
    labelSpan.textContent = fieldData.label;
    labelSpan.style.color = '#0176d3';
    labelSpan.style.marginRight = '4px';

    // Create remove button
    const removeButton = document.createElement('span');
    removeButton.innerHTML = '×';
    Object.assign(removeButton.style, {
        color: '#706e6b',
        cursor: 'pointer',
        fontSize: '14px',
        fontWeight: 'bold',
        marginLeft: '2px',
        padding: '0 2px',
        borderRadius: '50%',
        width: '16px',
        height: '16px',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        lineHeight: '1'
    });
    removeButton.title = 'Remove merge field';

    // Define all listeners with stored references for cleanup
    const listeners = {
        removeMouseenter: () => {
            removeButton.style.backgroundColor = '#ea001e';
            removeButton.style.color = '#ffffff';
        },
        removeMouseleave: () => {
            removeButton.style.backgroundColor = 'transparent';
            removeButton.style.color = '#706e6b';
        },
        removeClick: (e) => {
            e.preventDefault();
            e.stopPropagation();
            if (onRemove) onRemove(pillContainer);
        },
        pillKeydown: (e) => {
            e.preventDefault();
            e.stopPropagation();
        },
        pillInput: (e) => {
            e.preventDefault();
            e.stopPropagation();
        },
        pillPaste: (e) => {
            e.preventDefault();
            e.stopPropagation();
        },
        pillClick: (e) => {
            e.preventDefault();
            e.stopPropagation();
            const range = document.createRange();
            range.setStartAfter(pillContainer);
            range.setEndAfter(pillContainer);
            const selection = window.getSelection();
            selection.removeAllRanges();
            selection.addRange(range);
        },
        pillMousedown: (e) => {
            e.preventDefault();
            e.stopPropagation();
        }
    };

    // Attach listeners
    removeButton.addEventListener('mouseenter', listeners.removeMouseenter);
    removeButton.addEventListener('mouseleave', listeners.removeMouseleave);
    removeButton.addEventListener('click', listeners.removeClick);
    pillContainer.addEventListener('keydown', listeners.pillKeydown);
    pillContainer.addEventListener('input', listeners.pillInput);
    pillContainer.addEventListener('paste', listeners.pillPaste);
    pillContainer.addEventListener('click', listeners.pillClick);
    pillContainer.addEventListener('mousedown', listeners.pillMousedown);

    // Store listeners for cleanup
    pillListeners.set(pillContainer, { listeners, removeButton });

    // Assemble
    pillContainer.appendChild(labelSpan);
    pillContainer.appendChild(removeButton);

    return pillContainer;
}

/**
 * Removes all event listeners from a pill and removes it from the DOM.
 * @param {HTMLElement} pill - The pill container element
 */
export function destroyPill(pill) {
    const stored = pillListeners.get(pill);
    if (stored) {
        const { listeners, removeButton } = stored;
        removeButton.removeEventListener('mouseenter', listeners.removeMouseenter);
        removeButton.removeEventListener('mouseleave', listeners.removeMouseleave);
        removeButton.removeEventListener('click', listeners.removeClick);
        pill.removeEventListener('keydown', listeners.pillKeydown);
        pill.removeEventListener('input', listeners.pillInput);
        pill.removeEventListener('paste', listeners.pillPaste);
        pill.removeEventListener('click', listeners.pillClick);
        pill.removeEventListener('mousedown', listeners.pillMousedown);
        pillListeners.delete(pill);
    }
    if (pill.parentNode) {
        pill.parentNode.removeChild(pill);
    }
}

/**
 * Destroys all merge field pills within a container element.
 * Call this in disconnectedCallback to prevent memory leaks.
 * @param {HTMLElement} container - The container to search for pills
 */
export function destroyAllPills(container) {
    if (!container) return;
    const pills = container.querySelectorAll('.merge-field-pill');
    pills.forEach(pill => destroyPill(pill));
}
