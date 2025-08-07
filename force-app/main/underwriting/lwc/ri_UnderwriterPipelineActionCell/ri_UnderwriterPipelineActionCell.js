import {
	LightningElement,
	api
} from 'lwc';

export default class RI_UnderwriterPipelineActionCell extends LightningElement {
	@api actionLabel;
	@api rowId;

	handleActionClick() {
		const event = new CustomEvent('actionevent', {
			detail: {
				rowId: this.rowId,
				eventName: this.actionLabel.toLowerCase().replace(/\s+/g, ''),
				label: this.actionLabel
			},
			bubbles: true,
			composed: true
		});
		this.dispatchEvent(event);
	}
}