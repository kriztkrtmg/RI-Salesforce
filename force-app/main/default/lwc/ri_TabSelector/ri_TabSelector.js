import { LightningElement, api, track } from 'lwc';

export default class RI_TabSelector extends LightningElement {
  @api selectedTab;
  @api classname;
  @api tabs = [];

  @track _selectedTab;

  connectedCallback() {
    this._selectedTab = this.selectedTab;
  }


  get containerClass() {
    return this.classname ? `tab-container ${this.classname}` : 'tab-container';
  }

  get customTabs() {
    return this.tabs.map(tab => ({
      label: tab.label,
      value: tab.value,
      customClass: tab.value === this._selectedTab ? 'tab-button active' : 'tab-button'
    }));
  }

  onTabSelected(event) {
    this._selectedTab = event.currentTarget.dataset.id;
    this.dispatchEvent(new CustomEvent('tabselected', { detail: this._selectedTab }));
  }
}