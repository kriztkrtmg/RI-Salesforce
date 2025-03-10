import { LightningElement } from "lwc";

export default class Ri_NewBusinessFlow extends LightningElement {
	get lobOptions() {
		return [
			{ label: "Personal", value: "Personal" },
			{ label: "Commercial", value: "Commercial" }
		];
	}
}
