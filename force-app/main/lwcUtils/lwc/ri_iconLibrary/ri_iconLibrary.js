import { LightningElement, api } from 'lwc';

/**
 * Branded SVG icon catalog. Single source of truth — extend by adding a getter
 * here and the matching template branch in ri_iconLibrary.html. Each SVG
 * declares a viewBox; rendered pixel size is driven by the `size` prop
 * (defaults to 24×24) so consumers control sizing without editing the SVGs.
 */
export default class Ri_iconLibrary extends LightningElement {
    @api name = '';
    @api size = 24;

    get hostStyle() {
        return `width: ${this.size}px; height: ${this.size}px;`;
    }

    get isHome() { return this.name === 'home'; }
    get isAuto() { return this.name === 'auto'; }
    get isFlood() { return this.name === 'flood'; }
    get isDocument() { return this.name === 'document'; }
    get isBolt() { return this.name === 'bolt'; }
    get isTag() { return this.name === 'tag'; }
    get isClipboard() { return this.name === 'clipboard'; }
    get isGlobe() { return this.name === 'globe'; }
    get isPeopleGroup() { return this.name === 'people-group'; }
}
