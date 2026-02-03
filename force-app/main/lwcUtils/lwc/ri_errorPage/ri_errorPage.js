/**
 * @description Reusable Error Page component for displaying error states
 * Supports 403 (Access Denied), 404 (Not Found), and 500 (Server Error)
 * @author Renegade
 * @group LWC Utils
 */
import { LightningElement, api } from 'lwc';

// Error type constants
const ERROR_TYPES = {
    ACCESS_DENIED: '403',
    NOT_FOUND: '404',
    SERVER_ERROR: '500'
};

// Error configurations
const ERROR_CONFIG = {
    '403': {
        label: 'ERROR 403',
        title: 'Access forbidden!',
        message: "You don't have permission to view this page. Please contact your administrator if you believe this is an error."
    },
    '404': {
        label: 'ERROR 404',
        title: 'Page not found!',
        message: "The page you're looking for doesn't exist or has been removed. Please verify the URL and try again."
    },
    '500': {
        label: 'ERROR 500',
        title: 'Internal server error!',
        message: "Sorry! It seems there's an internal server error. Please know that our IT department is working to fix this. Check back soon!"
    },
    'default': {
        label: 'ACCESS DENIED',
        title: 'Access Restricted',
        message: "You don't have access to view this content. Please contact your administrator if you believe this is an error."
    }
};

export default class Ri_errorPage extends LightningElement {
    /**
     * @description Error type to display: '403', '404', '500', or empty for default
     */
    @api errorType = '';

    /**
     * @description Custom error label (overrides default)
     */
    @api customLabel = '';

    /**
     * @description Custom error title (overrides default)
     */
    @api customTitle = '';

    /**
     * @description Custom error message (overrides default)
     */
    @api customMessage = '';

    /**
     * @description Button label for the action button
     */
    @api buttonLabel = 'Back to Pipeline';

    /**
     * @description Whether to hide the action button (default: false = button is shown)
     */
    @api hideButton = false;

    // Computed properties for error display
    get errorConfig() {
        return ERROR_CONFIG[this.errorType] || ERROR_CONFIG['default'];
    }

    get errorLabel() {
        return this.customLabel || this.errorConfig.label;
    }

    get errorTitle() {
        return this.customTitle || this.errorConfig.title;
    }

    get errorMessage() {
        return this.customMessage || this.errorConfig.message;
    }

    // Determine which illustration to show
    get isError403() {
        return this.errorType === ERROR_TYPES.ACCESS_DENIED;
    }

    get isError404() {
        return this.errorType === ERROR_TYPES.NOT_FOUND;
    }

    get isError500() {
        return this.errorType === ERROR_TYPES.SERVER_ERROR;
    }

    get isDefaultError() {
        return !this.errorType || 
               (this.errorType !== ERROR_TYPES.ACCESS_DENIED && 
                this.errorType !== ERROR_TYPES.NOT_FOUND && 
                this.errorType !== ERROR_TYPES.SERVER_ERROR);
    }

    get displayButton() {
        return !(this.hideButton === true || this.hideButton === 'true');
    }

    /**
     * @description Handle button click - dispatches 'buttonclick' event
     */
    handleButtonClick() {
        this.dispatchEvent(new CustomEvent('buttonclick'));
    }
}
