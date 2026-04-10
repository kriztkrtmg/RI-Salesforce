/**
 * @description       :
 * @author            : Sumee
 * @group             :
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
 **/
export const tagColors = {
    'Not Started': '#e0f7fa',
    'In Progress': '#a1d2fa',
    'Remarket Policy': '#FEF3C7',
    Saved: '#a8e8d4',
    Lost: '#f8bbd0',
};

export const typeColors = {
    'Non-Payment': '#ffcdd2',
    Underwriting: '#ffe0b2',
    'Insured Request': '#e0f7fa',
    'AOR / BOR': '#f3e5f5',
    Others: '#eceff1',
};

export const clientTierColors = {
    Platinum: '#b0bec5',
    Diamond: '#00bcd4',
    Gold: '#ffd600',
    Silver: '#eceff1',
};

export const billingTypeColors = {
    Direct: '#e0f7fa',
    'Agency Billed': '#e6f7b2',
    Broker: '#ffe0b2',
};

export const cancellationDateColors = {
    'Last 30 Days': '#ffcdd2',
    'Last 7 Days': '#ffe0b2',
    'Next 7 Days': '#e6f7b2',
    'Next 30 Days': '#e0f7fa',
};

export const termColors = {
    'NB - First 90 days': '#e8f5e8',
    'Renewal - First 90 days': '#fff3e0',
};

// Status colors matching renewal pipeline's statusColorMap
export const statusColors = {
    'Pre-Qualification': { bg: '#DEF9F3', text: '#0B827C' },
    'Renewal Prep': { bg: '#DEF9F3', text: '#0B827C' },
    Quoting: { bg: '#FCF2CF', text: '#914123' },
    Proposal: { bg: '#F6F2FB', text: '#7526E3' },
    Pending: { bg: '#FEF1ED', text: '#D83A00' },
    Expired: { bg: '#FEE2E2', text: '#991B1B' },
    Cancelled: { bg: '#FEE2E2', text: '#991B1B' },
    'Not Written (Not Sold)': { bg: '#FFE5E5', text: '#B91C1C' },
    'Flat Cancelled': { bg: '#edb09c', text: '#923c0a' },
    'Pending Cancellation': { bg: '#FEE2E2', text: '#991B1B' },
    'Non-Renewed': { bg: '#E6E9F0', text: '#191919' },
    New: { bg: '#D0F5E8', text: '#218C5A' },
    'Policy Review': { bg: '#D4FAD4', text: '#0A5E0E' },
    Renewed: { bg: '#C8F4E8', text: '#006B54' },
    Renewal: { bg: '#C8F4E8', text: '#006B54' },
    Lost: { bg: '#D1412A', text: '#FFFFFF' },
    'Written (Sold)': { bg: '#D4FAD4', text: '#0A5E0E' },
    'Submission To Carrier': { bg: '#EAF5FE', text: '#107CAD' },
    'Submission to Carrier(s)': { bg: '#EAF5FE', text: '#107CAD' },
    'No Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
    'CCV Remarket Shell': { bg: '#E6E9F0', text: '#191919' },
};

// Standard filter colors with background and text combinations (using exact renewal pipeline hex codes)
export const filterColors = {
    tag: {
        'Not Started': { bg: '#e0f7fa', text: '#00796b' },
        'In Progress': { bg: '#a1d2fa', text: '#0056b3' },
        'Remarket Policy': { bg: '#FEF3C7', text: '#92400E' },
        Saved: { bg: '#a8e8d4', text: '#218c5a' },
        Lost: { bg: '#f8bbd0', text: '#b71c5a' },
    },
    type: {
        'Non-Payment': { bg: '#ffcdd2', text: '#b71c1c' },
        Underwriting: { bg: '#ffe0b2', text: '#b26a00' },
        'Insured Request': { bg: '#e0f7fa', text: '#00796b' },
        'AOR / BOR': { bg: '#f3e5f5', text: '#7b1fa2' },
        Others: { bg: '#eceff1', text: '#263238' },
    },
    clientTier: {
        Platinum: { bg: '#b0bec5', text: '#263238' },
        Diamond: { bg: '#00bcd4', text: '#fff' },
        Gold: { bg: '#ffd600', text: '#795548' },
        Silver: { bg: '#eceff1', text: '#263238' },
    },
    billingType: {
        Direct: { bg: '#e0f7fa', text: '#00796b' },
        'Agency Billed': { bg: '#e6f7b2', text: '#7a9a01' },
        Broker: { bg: '#ffe0b2', text: '#b26a00' },
    },
    cancellationDate: {
        'Last 30 Days': { bg: '#ffcdd2', text: '#b71c1c' },
        'Last 7 Days': { bg: '#ffe0b2', text: '#b26a00' },
        'Next 7 Days': { bg: '#e6f7b2', text: '#7a9a01' },
        'Next 30 Days': { bg: '#e0f7fa', text: '#00796b' },
    },
    term: {
        'NB - First 90 days': { bg: '#e8f5e8', text: '#2e7d32' },
        'Renewal - First 90 days': { bg: '#fff3e0', text: '#f57c00' },
    },
    paymode: {
        Manual: { bg: '#e3f2fd', text: '#1565c0' },
        Autopay: { bg: '#e8f5e8', text: '#2e7d32' },
    },
    supportType: {
        'Quote Assist': { bg: '#f3e5f5', text: '#7b1fa2' },
        'Referral Handoff': { bg: '#e8eaf6', text: '#283593' },
    },
};

// Policy stages that are prior to proposal for explore markets functionality
export const POLICY_STAGES_PRIOR_TO_PROPOSAL = [
    'Renewal Prep',
    'Policy Review',
    'Quoting',
];
