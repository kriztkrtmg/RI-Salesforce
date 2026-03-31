import { LightningElement, api, wire } from 'lwc';
import getActiveBannerConfigs from '@salesforce/apex/RI_PipelineBannerConfigController.getActiveBannerConfigs';

const PIPELINE_DESIGN = {
    Prospect: {
        background: 'linear-gradient(180deg, #FFFFFF -57.29%, #FFF3D9 35.72%, #F9E3B6 100%)',
        borderColor: '#F9E3B6',
        iconSvg: `<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><g clip-path="url(#clip0_prospect)"><path d="M14.0131 12.4922L19.2615 17.7534C19.4512 17.9753 19.4512 18.3873 19.2299 18.6092L18.4079 19.4332C18.1866 19.6551 17.8072 19.6551 17.5858 19.4332L12.369 14.172C10.883 15.2496 8.98599 15.7884 6.99411 15.5032C3.61108 15.0277 0.955249 12.207 0.639078 8.81573C0.164822 4.09332 4.08534 0.163264 8.73305 0.638674C12.1477 0.955614 14.8984 3.6496 15.3726 7.04086C15.6572 9.06928 15.0881 10.9709 14.0447 12.4605L14.0131 12.4922ZM8.00586 2.98403C5.22356 2.98403 2.94713 5.266 2.94713 8.08676C2.94713 10.9075 3.38977 10.4955 4.14858 11.3829C4.43313 10.654 5.31841 10.2103 6.26692 9.79824C7.02573 9.4813 7.18382 9.19605 7.18382 8.87911C7.18382 8.56217 6.9625 8.27693 6.70956 8.02338C6.29854 7.61135 6.01398 7.07256 6.01398 6.37529C6.01398 5.13922 6.80441 4.06163 8.19556 4.06163C9.58671 4.06163 10.3771 5.13922 10.3771 6.37529C10.3771 7.61135 10.1242 7.61135 9.68157 8.02338C9.42863 8.27693 9.20731 8.56217 9.20731 8.87911C9.20731 9.19605 9.33378 9.4813 10.1242 9.79824C10.9462 10.1469 11.7367 10.5589 12.1161 11.1294C12.7484 10.2736 13.1278 9.22775 13.1278 8.08676C13.1278 5.266 10.8514 2.98403 8.06909 2.98403H8.00586Z" fill="url(#paint0_prospect)"/></g><defs><linearGradient id="paint0_prospect" x1="10.0001" y1="0.599609" x2="10.0001" y2="19.5996" gradientUnits="userSpaceOnUse"><stop stop-color="#FFC40C"/><stop offset="1" stop-color="#D398F6"/></linearGradient><clipPath id="clip0_prospect"><rect width="20" height="20" fill="white"/></clipPath></defs></svg>`
    },
    Cancellation: {
        background: 'linear-gradient(180deg, #FFFFFF -54.17%, #FEE1DC 61.46%, #FEDED8 100%)',
        borderColor: '#FDDDE3',
        iconSvg: `<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><g clip-path="url(#clip0_cancellation)"><path fill-rule="evenodd" clip-rule="evenodd" d="M14.7002 13.2527L10.651 9.23961L10.3617 8.95038L6.78252 5.37116L5.19175 3.78039L3.45636 2.04501C3.20328 1.75578 2.80559 1.71963 2.58867 1.93655L1.82944 2.69578C1.64867 2.87655 1.64867 3.16578 1.79328 3.41886L16.4356 18.0973L16.4717 18.1334C16.7248 18.3865 17.1225 18.4227 17.3394 18.2419L18.0987 17.4827C18.3156 17.2657 18.2794 16.868 17.9902 16.615L16.291 14.9157L14.7002 13.2527ZM9.60253 4.57589C11.0487 4.57589 12.4225 5.15435 13.4348 6.16666C13.6156 6.31127 13.7602 6.49204 13.8687 6.67281C13.9771 6.96204 13.7241 7.10665 13.3987 7.10665H10.7594L12.9287 9.27588H17.4841C17.7371 9.27588 17.9541 9.05896 17.9541 8.80588V2.2259C17.8818 1.93667 17.6287 1.68359 17.3394 1.68359H16.2548C15.9656 1.68359 15.7125 1.93667 15.7125 2.2259V4.75666C15.7125 5.08204 15.5318 5.22666 15.2787 5.00974C15.1702 4.86512 15.0618 4.75666 14.9171 4.6482C13.1094 2.84051 10.5787 2.08128 7.9756 2.58744C7.5056 2.6959 7.07176 2.80436 6.63791 3.02128L8.37329 4.75666C8.73483 4.61205 9.16868 4.57589 9.60253 4.57589ZM10.3256 15.5666C8.87949 15.5666 7.50565 14.9881 6.49334 13.9758C6.31257 13.8312 6.16796 13.6504 6.05949 13.4697C5.95103 13.1804 6.20411 13.0358 6.52949 13.0358H9.06026C9.09642 13.0358 9.13257 13.0358 9.20488 12.9997L7.0718 10.8666H2.48026C2.22719 10.8666 2.01026 11.0835 2.01026 11.3366V17.9166C2.04642 18.2058 2.29949 18.4589 2.58872 18.4589H3.67334C3.96257 18.4589 4.21565 18.2058 4.21565 17.9166V15.3858C4.21565 15.0604 4.39642 14.9158 4.64949 15.1327C4.75796 15.2774 4.86642 15.3858 5.01103 15.4943C6.81872 17.302 9.34949 18.0612 11.9526 17.555C12.4226 17.4466 12.8564 17.3381 13.2903 17.1212L11.5549 15.3858C11.1572 15.4943 10.7595 15.5666 10.3256 15.5666Z" fill="url(#paint0_cancellation)"/></g><defs><linearGradient id="paint0_cancellation" x1="9.96354" y1="1.68359" x2="9.96354" y2="18.459" gradientUnits="userSpaceOnUse"><stop stop-color="#FF826B"/><stop offset="1" stop-color="#FFB18C"/></linearGradient><clipPath id="clip0_cancellation"><rect width="20" height="20" fill="white"/></clipPath></defs></svg>`
    },
    Renewal: {
        background: 'linear-gradient(180deg, #FFFFFF -61.46%, #FFEBEF 59.64%, #FDDDE3 100%)',
        borderColor: '#FDDDE3',
        iconSvg: `<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M17.9773 1.40039H16.81C16.4987 1.40039 16.2263 1.67341 16.2263 1.98542V4.71558C16.2263 5.0666 16.0318 5.22261 15.7594 4.9886C15.6427 4.83259 15.5259 4.71558 15.3703 4.59858C13.4247 2.64846 10.701 1.82942 7.89937 2.37545C6.9266 2.57046 5.99273 2.96048 5.1756 3.50651C2.80203 5.0666 1.44014 7.60175 1.40123 10.3319C1.36232 12.438 2.17945 14.5442 3.65807 16.0652C5.21451 17.7033 7.31571 18.6004 9.57255 18.6004C11.557 18.6004 13.4247 17.8984 14.9034 16.6503C15.1757 16.4163 15.1757 16.0262 14.9423 15.7922L14.1251 14.9732C13.9306 14.7782 13.5804 14.7392 13.3469 14.9342C11.9461 16.1042 10.0395 16.5723 8.13284 16.1042C7.62699 15.9872 7.12115 15.7532 6.65422 15.4802C4.43629 14.1151 3.38569 11.541 4.00827 8.96683C4.125 8.4598 4.35847 7.95277 4.63085 7.48474C5.72035 5.57363 7.62699 4.52057 9.65037 4.52057C11.2068 4.52057 12.6854 5.14461 13.7749 6.23667C13.9695 6.39268 14.1251 6.58769 14.2419 6.7827C14.3586 7.09472 14.0862 7.25073 13.736 7.25073H11.0123C10.701 7.25073 10.4286 7.52375 10.4286 7.83577V9.04484C10.4286 9.35685 10.6621 9.59087 10.9733 9.59087H18.0941C18.3664 9.59087 18.5999 9.35685 18.5999 9.08384V1.98542C18.561 1.67341 18.2886 1.40039 17.9773 1.40039Z" fill="url(#paint0_renewal)"/><defs><linearGradient id="paint0_renewal" x1="9.9999" y1="1.40039" x2="9.9999" y2="18.6004" gradientUnits="userSpaceOnUse"><stop stop-color="#FF7E99"/><stop offset="1" stop-color="#FFC95C"/></linearGradient></defs></svg>`
    },
    Goal_Setting: {
        background: 'linear-gradient(180deg, #FFFFFF -158.33%, #EEF4FF 30.32%, #D8E6FE 100%)',
        borderColor: '#D8E6FE',
        iconSvg: `<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M1.25 0C0.541667 0 0 0.541667 0 1.25V18.75C0 19.4167 0.541667 20 1.25 20C1.91667 20 2.5 19.4583 2.5 18.75V1.25C2.5 0.541667 1.95833 0 1.25 0ZM19.5 1.875C14.0833 4.70833 9.79167 -0.166667 4.66667 1.70833C4.41667 1.79167 4.16667 2.04167 4.16667 2.33333V11.6667C4.16667 12.125 4.66667 12.4583 5.125 12.3333C10.0417 10.875 14.2917 15.5 19.625 12.5833C19.8333 12.4583 20 12.25 20 12V2.16667C20 1.91667 19.7083 1.75 19.5 1.875ZM18.3333 11.3333L18.125 11.4167C17.7083 11.625 17.0417 11.6667 15.9167 11.6667H15.8333V9.58333C15.2083 9.58333 14.0833 9.45833 13.3333 9.29167V11.5L11.4167 11.125L10.8333 10.9583V8.66667C10.125 8.45833 9.04167 8.25 8.33333 8.08333V10.4583C7.83333 10.375 7.70833 10.3333 7.16667 10.3333L5.83333 10.4167V8C6.25 7.91667 6.75 7.91667 7.29167 7.91667C7.83333 7.91667 7.875 7.95833 8.33333 8.04167V5.54167C7.875 5.45833 6.25 5.45833 5.83333 5.58333V3L6.20833 2.95833C6.625 2.91667 7.875 3 8.33333 3.125V5.54167L10.6667 6.08333L10.8333 6.125V3.70833C11.5833 3.91667 12.4583 4.16667 13.3333 4.29167V6.66667C14.0417 6.79167 15.1667 6.875 15.8333 6.875V4.58333H15.9167C16.5833 4.58333 17.0417 4.41667 17.875 4.29167L18.375 4.125V6.625C17.625 6.83333 16.8333 6.91667 16.0417 6.91667H15.875V9.58333H15.9583C16.75 9.58333 17.625 9.29167 18.375 8.95833V11.3333H18.3333Z" fill="url(#paint0_goalsetting)"/><path d="M10.8333 6.125V8.625L11.3333 8.79167C11.9583 8.95833 12.625 9.16667 13.3333 9.29167V6.70833L10.8333 6.125Z" fill="url(#paint1_goalsetting)"/><defs><linearGradient id="paint0_goalsetting" x1="10" y1="0" x2="10" y2="20" gradientUnits="userSpaceOnUse"><stop offset="0.206731" stop-color="#869AFF"/><stop offset="1" stop-color="#FF7F67"/></linearGradient><linearGradient id="paint1_goalsetting" x1="10" y1="0" x2="10" y2="20" gradientUnits="userSpaceOnUse"><stop offset="0.206731" stop-color="#869AFF"/><stop offset="1" stop-color="#FF7F67"/></linearGradient></defs></svg>`
    }
};

export default class Ri_pipelineInfoBanner extends LightningElement {
    @api pipelineType = '';

    _cmtConfig;
    _iconRendered = false;

    @wire(getActiveBannerConfigs)
    wiredConfigs({ data, error }) {
        if (data) {
            this._cmtConfig = data.find(
                (c) => c.DeveloperName.toLowerCase() === this.pipelineType.toLowerCase()
            );
        }
        if (error) {
            console.error('Error loading pipeline banner config:', error);
        }
    }

    get design() {
        const key = Object.keys(PIPELINE_DESIGN).find(
            (k) => k.toLowerCase() === this.pipelineType.toLowerCase()
        );
        return PIPELINE_DESIGN[key] || {};
    }

    get title() {
        return this._cmtConfig?.Title__c || '';
    }

    get description() {
        return this._cmtConfig?.Description__c || '';
    }

    get learnMoreUrl() {
        return this._cmtConfig?.Learn_More_URL__c || '';
    }

    get hasLearnMore() {
        return !!this.learnMoreUrl;
    }

    get isVisible() {
        return !!this._cmtConfig;
    }

    get bannerStyle() {
        return `background: ${this.design.background || '#fff'}; border-color: ${this.design.borderColor || '#fddde3'};`;
    }

    renderedCallback() {
        if (this._iconRendered) return;
        const container = this.template.querySelector('.banner-icon');
        if (container && this.design.iconSvg) {
            container.innerHTML = this.design.iconSvg;
            this._iconRendered = true;
        }
    }
}
