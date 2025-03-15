import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	isAddQuotes = false;
	isLaunchRater = false;
	addMore = false;

	handleGoToPolicyPage() {
		window.open(`/${this.policyId}`, "_self");
	}

	handleAddQuotes() {
		this.isAddQuotes = true;
	}

	handleLaunchRater() {
		this.isLaunchRater = true;
	}

	handleAddMore() {
		this.addMore = true;
	}
}
