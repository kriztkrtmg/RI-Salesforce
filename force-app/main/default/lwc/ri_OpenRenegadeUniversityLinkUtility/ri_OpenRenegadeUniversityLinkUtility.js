import { LightningElement } from "lwc";
import RENEGADE_UNIVERSITY_LINK from "@salesforce/label/c.RenegadeUniversityLink";
import RENEGADE_UNIVERSITY_LOGO from "@salesforce/resourceUrl/RenegadeUniversityLogo"; // Static resource

export default class OpenLinkUtility extends LightningElement {
	imageUrl = RENEGADE_UNIVERSITY_LOGO;
	connectedCallback() {
		window.open(RENEGADE_UNIVERSITY_LINK, "_blank");
	}
}
