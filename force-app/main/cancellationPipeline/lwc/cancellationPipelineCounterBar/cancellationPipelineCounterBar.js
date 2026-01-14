/**
 * @description       : Counter Bar for Cancellation Pipeline - Summary Cards
 * @author            : Renegade
 * @group             : Cancellation Pipeline
 * @last modified on  : 01-13-2026
 * @last modified by  : Renegade
**/
import { LightningElement, api } from 'lwc';

export default class CancellationPipelineCounterBar extends LightningElement {
    @api counterData = {};

    /**
     * @description Generates summary cards from Apex-provided counter data
     * This ensures counts are based on ALL policies matching the query, not just the current page
     */
    get summaryCards() {
        // Use Apex-provided counts (reflects all policies, not just current page)
        const pendingCount = this.counterData.pendingCancellationPolicyCount || 0;
        const flatCancelledCount = this.counterData.flatCancelledPolicyCount || 0;
        const cancelledCount = this.counterData.cancelledPolicyCount || 0;
        // Total premium = sum of Pending Cancellation + Flat Cancelled + Cancelled premiums
        const totalCancelledPremium = this.counterData.totalPremium || 0;

        return [
            { 
                label: 'Pending Cancellations',
                value: pendingCount,
                isPendingCancellations: true
            },
            { 
                label: 'Flat Cancelled Policies',
                value: flatCancelledCount,
                isFlatCancelled: true
            },
            { 
                label: 'Cancelled Policies',
                value: cancelledCount,
                isCancelled: true
            },
            { 
                label: 'Cancelled Premium',
                value: this.currencyFormat(totalCancelledPremium),
                isTotalPremium: true
            }
        ];
    }

    /**
     * @description Formats a number as currency (USD)
     * @param {Number} value - The value to format
     * @returns {String} Formatted currency string
     */
    currencyFormat(value) {
        if (!value && value !== 0) return '$0';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        }).format(value);
    }
}