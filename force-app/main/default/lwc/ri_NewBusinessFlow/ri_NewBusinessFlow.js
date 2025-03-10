import { LightningElement } from "lwc";

export default class Ri_NewBusinessFlow extends LightningElement {
	selectedLOB = "";
	isPersonal = false;
	isCommercial = false;

	get lobOptions() {
		return [
			{ label: "Personal", value: "Personal" },
			{ label: "Commercial", value: "Commercial" }
		];
	}

	handleLOBChange(event) {
		this.selectedLOB = event.detail.value;
		this.toggleLOBFields();
	}
	toggleLOBFields() {
		if (this.selectedLOB === "Personal") {
			this.isPersonal = true;
			this.isCommercial = false;
		} else if (this.selectedLOB === "Commercial") {
			this.isPersonal = false;
			this.isCommercial = true;
		}
	}
}
