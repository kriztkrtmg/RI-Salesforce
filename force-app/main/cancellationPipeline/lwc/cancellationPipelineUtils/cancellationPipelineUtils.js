/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
**/
export const tagColors = {
	"Not Started": "#e0f7fa",
	"In Progress": "#a1d2fa",
	"Remarket Policy": "#FEF3C7",
	"Saved": "#a8e8d4",
	"Lost": "#f8bbd0"
};

export const typeColors = {
	"Non-Payment": "#ffcdd2",
	"Underwriting": "#ffe0b2", 
	"Insured Request": "#e0f7fa",
	"AOR / BOR": "#f3e5f5",
	"Others": "#eceff1"
};

export const clientTierColors = {
	"Platinum": "#b0bec5",
	"Diamond": "#00bcd4", 
	"Gold": "#ffd600",
	"Silver": "#eceff1"
};

export const billingTypeColors = {
	"Direct": "#e0f7fa",
	"Agency Billed": "#e6f7b2",
	"Broker": "#ffe0b2"
};

export const cancellationDateColors = {
	"Last 30 Days": "#ffcdd2",
	"Last 7 Days": "#ffe0b2",
	"Next 7 Days": "#e6f7b2", 
	"Next 30 Days": "#e0f7fa"
};

export const termColors = {
	"NB - First 90 days": "#e8f5e8",
	"Renewal - First 90 days": "#fff3e0"
};

// Status colors using exact same stageColors from renewal pipeline
export const statusColors = {
	'Pre-Qualification': { bg: '#e0f7fa', text: '#00796b' },
	'Renewal Prep': { bg: '#e0f7fa', text: '#00796b' },
	'Quoting': { bg: '#e6f7b2', text: '#7a9a01' },
	'Proposal': { bg: '#c8f7c5', text: '#218c5a' },
	'Pending': { bg: '#d0f5e8', text: '#218c5a' },
	'Expired': { bg: '#5f5f5f', text: '#f5f5f5' },
	'Cancelled': { bg: '#f8bbd0', text: '#b71c5a' },
	'Not Written (Not Sold)': { bg: '#f8bbd0', text: '#b71c5a' },
	'Flat Cancelled': { bg: '#f8bbd0', text: '#b71c5a' },
	'Pending Cancellation': { bg: '#ffe0ec', text: '#b71c5a' },
	'Non-Renewed': { bg: '#ffe0ec', text: '#b71c5a' },
	'New': { bg: '#d0f5e8', text: '#218c5a' },
	'Policy Review': { bg: '#a1d2fa', text: '#0056b3' },
	'Renewed': { bg: '#98d0dc', text: '#423838' },
	'Lost': { bg: '#f8bbd0', text: '#b71c5a' }
};

// Standard filter colors with background and text combinations (using exact renewal pipeline hex codes)
export const filterColors = {
	tag: {
		"Not Started": { bg: "#e0f7fa", text: "#00796b" },
		"In Progress": { bg: "#a1d2fa", text: "#0056b3" },
		"Remarket Policy": { bg: "#FEF3C7", text: "#92400E" },
		"Saved": { bg: "#a8e8d4", text: "#218c5a" },
		"Lost": { bg: "#f8bbd0", text: "#b71c5a" }
	},
	type: {
		"Non-Payment": { bg: "#ffcdd2", text: "#b71c1c" },
		"Underwriting": { bg: "#ffe0b2", text: "#b26a00" }, 
		"Insured Request": { bg: "#e0f7fa", text: "#00796b" },
		"AOR / BOR": { bg: "#f3e5f5", text: "#7b1fa2" },
		"Others": { bg: "#eceff1", text: "#263238" }
	},
	clientTier: {
		"Platinum": { bg: "#b0bec5", text: "#263238" },
		"Diamond": { bg: "#00bcd4", text: "#fff" }, 
		"Gold": { bg: "#ffd600", text: "#795548" },
		"Silver": { bg: "#eceff1", text: "#263238" }
	},
	billingType: {
		"Direct": { bg: "#e0f7fa", text: "#00796b" },
		"Agency Billed": { bg: "#e6f7b2", text: "#7a9a01" },
		"Broker": { bg: "#ffe0b2", text: "#b26a00" }
	},
	cancellationDate: {
		"Last 30 Days": { bg: "#ffcdd2", text: "#b71c1c" },
		"Last 7 Days": { bg: "#ffe0b2", text: "#b26a00" },
		"Next 7 Days": { bg: "#e6f7b2", text: "#7a9a01" }, 
		"Next 30 Days": { bg: "#e0f7fa", text: "#00796b" }
	},
	term: {
		"NB - First 90 days": { bg: "#e8f5e8", text: "#2e7d32" },
		"Renewal - First 90 days": { bg: "#fff3e0", text: "#f57c00" }
	},
	paymode: {
		"Manual": { bg: "#e3f2fd", text: "#1565c0" },
		"Autopay": { bg: "#e8f5e8", text: "#2e7d32" }
	}
};

// Policy stages that are prior to proposal for explore markets functionality
export const POLICY_STAGES_PRIOR_TO_PROPOSAL = [
    'Renewal Prep',
    'Policy Review', 
    'Quoting'
];

