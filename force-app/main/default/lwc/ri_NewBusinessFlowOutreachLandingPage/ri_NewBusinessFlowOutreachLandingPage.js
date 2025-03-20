import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	imageUrl = imageUrl;
	@api email;
	@api policyType;

	handleGoToPolicyPage() {
		window.open(`/${this.policyId}`, "_blank");
	}
}
