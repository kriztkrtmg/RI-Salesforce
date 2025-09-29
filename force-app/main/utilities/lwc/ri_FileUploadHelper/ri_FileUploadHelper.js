// force-app/main/utilities/lwc/riQuoteHelper.js

import getSynergyToken from '@salesforce/apex/RI_DocumentUploadController.getSynergyToken';
import getUploadUrl from '@salesforce/apex/RI_DocumentUploadController.getUploadUrl';

/**
 * Shared helper for quote/file logic
 * Handles file upload including token and URL retrieval internally.
 * Throws errors to be handled by the caller.
 */

export async function fileUpload({
    file,
    uploadFileRequestMeta,
    showToast,
    refreshApex,
    wiredDocumentsResult,
    setLoading
}) {
    if (!file || !uploadFileRequestMeta) {
        showToast("Error", "File or meta data is missing", "error");
        setLoading(false);
        throw new Error("File or meta data is missing");
    }
    setLoading(true);
    try {
        const [token, url] = await Promise.all([getSynergyToken(), getUploadUrl()]);
        const myHeaders = new Headers();
        myHeaders.append("Authorization", "Bearer " + token);
        const formData = new FormData();
        formData.append("file", file);
        formData.append("uploadFileRequestMeta", uploadFileRequestMeta);
        const response = await fetch(url, {
            method: "POST",
            headers: myHeaders,
            body: formData,
            redirect: "follow"
        });
        if (!response.ok) {
            showToast("Error", `Upload Failed HTTP status : ${response.status}`, "error");
            throw new Error(`Upload Failed HTTP status : ${response.status}`);
        }
        const result = await response.json();
        if (result && !Object.values(result).includes("Successfully linked file")) {
            showToast("Error", `Upload Failed due to error result: ${JSON.stringify(result)}`, "error");
            throw new Error(`Upload Failed due to error result: ${JSON.stringify(result)}`);
        }
    } finally {
        refreshApex(wiredDocumentsResult);
        setLoading(false);
    }
}

export function showToastHelper(component, title, message, variant) {
    // If in new business flow, set internal messages instead of toast
    if (component.isNewBusinessFlow) {
        if (variant === 'success') {
            component.successMessage = message;
            component.errorMessage = null;
        } else if (variant === 'error') {
            component.errorMessage = message;
            component.successMessage = null;
        }
    } else {
        // Use toast for other contexts
        const event = new CustomEvent('showtoast', {
            detail: { title, message, variant }
        });
        component.dispatchEvent(event);
    }
}